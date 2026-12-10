class_name RoomVariants
## Variantes de las salas de pelea hechas a mano (2026-12-09, pedido del grupo: que la misma sala se
## sienta distinta). Las piezas de las salas se arman solas al entrar al árbol (_ready), así que las
## variantes de forma se aplican a la plantilla recién instanciada, antes de agregarla:
##   mirror: dada vuelta de izquierda a derecha.
##   troop: los grupos cambian de puesto (qué enemigos prefiere cada uno) y uno duerme.
##   broken_bridge: falta uno de los puentes sobre el agua o el barranco.
##   rain: el barro, los vados y los charcos crecen (la luz y la lluvia las pone la sala).
##   event: se cae un árbol o cruza una manada de Gronks a mitad de la pelea.
## La noche no cambia la forma: la arma NightVeil cuando la sala ya está.

## Qué variantes le tocan a esta sala. `first_room`: la primera de la partida sale normal.
static func roll(config: StageRoomsConfig, template: RoomTemplate, rng: RandomNumberGenerator,
		first_room: bool) -> Dictionary:
	var out: Dictionary = {"mirror": false, "weather": &"", "troop": false, "broken_bridge": false, "event": &""}
	if first_room:
		return out
	out["mirror"] = rng.randf() < config.variant_mirror_chance
	var weather: float = rng.randf()
	if weather < config.variant_night_chance:
		out["weather"] = &"night"
	elif weather < config.variant_night_chance + config.variant_rain_chance:
		out["weather"] = &"rain"
	out["troop"] = template.posts().size() >= 2 and rng.randf() < config.variant_troop_chance
	out["broken_bridge"] = not _bridged_zones(template).is_empty() \
			and rng.randf() < config.variant_broken_bridge_chance
	# Lo del medio, solo si la sala no tiene ya su propio evento (la torre, los troncos...).
	if template.find_children("*", "RoomEventFeature", true, false).is_empty() \
			and rng.randf() < config.variant_event_chance:
		out["event"] = &"tree" if rng.randf() < 0.5 else &"herd"
	return out


## Aplica las variantes de forma. Llamar antes de agregar la plantilla al árbol.
static func apply(template: RoomTemplate, variants: Dictionary, config: StageRoomsConfig,
		rng: RandomNumberGenerator) -> void:
	if variants.get("broken_bridge", false):
		_break_bridge(template, rng)
	if variants.get("weather", &"") == &"rain":
		_flood(template, config.rain_zone_growth)
	if variants.get("troop", false):
		_shuffle_troop(template, rng)
	if variants.get("event", &"") != &"":
		_add_event(template, variants["event"], config, rng)
	if variants.get("mirror", false):
		mirror(template)


## Nombre corto para el cartel de la sala ("" si salió normal).
static func label(variants: Dictionary) -> String:
	var parts: PackedStringArray = []
	match variants.get("weather", &""):
		&"night":
			parts.append("De noche")
		&"rain":
			parts.append("Con lluvia")
	if variants.get("broken_bridge", false):
		parts.append("Puente roto")
	if variants.get("troop", false):
		parts.append("Otra tropa")
	return " · ".join(parts)


## Lo que se explica en el cartel de arriba al entrar ("" si no hay nada que explicar).
static func hint(variants: Dictionary) -> String:
	match variants.get("weather", &""):
		&"night":
			return "De noche: los enemigos solo se ven cerca de las antorchas o cuando te acercás."
		&"rain":
			return "Con lluvia: el barro y los charcos crecieron."
	if variants.get("broken_bridge", false):
		return "Se cayó un puente: hay que cruzar por el otro."
	return ""


# --- Espejada ---

## Da vuelta la sala de izquierda a derecha: cada pieza de cada grupo (rocas, paredes, puestos,
## marcas) va al otro lado, y lo que tiene dirección (puentes, hacia dónde miran, hacia dónde cae)
## también se da vuelta.
static func mirror(template: RoomTemplate) -> void:
	var flip := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1))
	for group: Node in template.get_children():
		# Las marcas sueltas (ChestSpot, RiddleSpot) son piezas en sí; los grupos, no.
		var pieces: Array[Node] = [group] if group is Marker3D else group.get_children()
		for piece: Node in pieces:
			var node := piece as Node3D
			if node == null:
				continue
			var t: Transform3D = node.transform
			t.origin.x = -t.origin.x
			t.basis = flip * t.basis * flip
			node.transform = t
			if node is RoomZone:
				var zone := node as RoomZone
				var flipped: Array[Rect2] = []
				for rect: Rect2 in zone.bridges:
					flipped.append(_mirror_rect(rect))
				zone.bridges = flipped
			elif node is RoomPost:
				(node as RoomPost).facing_deg = -(node as RoomPost).facing_deg
			elif node is RoomEventFeature:
				var feature := node as RoomEventFeature
				feature.fall_dir.x = -feature.fall_dir.x
				feature.river = _mirror_rect(feature.river)


static func _mirror_rect(rect: Rect2) -> Rect2:
	return Rect2(-rect.position.x - rect.size.x, rect.position.y, rect.size.x, rect.size.y)


# --- Puente roto ---

static func _bridged_zones(template: RoomTemplate) -> Array[RoomZone]:
	var out: Array[RoomZone] = []
	for node: Node in template.find_children("*", "RoomZone", true, false):
		var zone := node as RoomZone
		if zone.kind in [&"water", &"void"] and zone.bridges.size() >= 2:
			out.append(zone)
	return out


static func _break_bridge(template: RoomTemplate, rng: RandomNumberGenerator) -> void:
	var zones: Array[RoomZone] = _bridged_zones(template)
	if zones.is_empty():
		return
	var zone: RoomZone = zones[rng.randi_range(0, zones.size() - 1)]
	var kept: Array[Rect2] = zone.bridges.duplicate()
	kept.remove_at(rng.randi_range(0, kept.size() - 1))
	zone.bridges = kept


# --- Lluvia ---

static func _flood(template: RoomTemplate, growth: float) -> void:
	for node: Node in template.find_children("*", "RoomZone", true, false):
		var zone := node as RoomZone
		# El agua con puentes no crece (los puentes tienen que seguir llegando a la otra orilla).
		if zone.kind in [&"mud", &"ford"] or (zone.kind == &"water" and zone.bridges.is_empty()):
			if zone.radius > 0.0:
				zone.radius += growth
			else:
				zone.size += Vector2(growth, growth) * 2.0


# --- Otra tropa ---

## Mezcla qué enemigos prefiere cada puesto y pone a dormir a un grupo que acampaba o hacía guardia.
static func _shuffle_troop(template: RoomTemplate, rng: RandomNumberGenerator) -> void:
	var posts: Array[RoomPost] = []
	for post: RoomPost in template.posts():
		if post.kind != &"fight":
			posts.append(post)
	var prefers: Array[StringName] = []
	for post: RoomPost in posts:
		prefers.append(post.prefer)
	_shuffle(prefers, rng)
	for i: int in posts.size():
		posts[i].prefer = prefers[i]
	var awake: Array[RoomPost] = posts.filter(func(p: RoomPost) -> bool: return p.kind in [&"camp", &"guard"])
	if not awake.is_empty() and posts.filter(func(p: RoomPost) -> bool: return p.kind == &"sleep").is_empty():
		awake[rng.randi_range(0, awake.size() - 1)].kind = &"sleep"


static func _shuffle(values: Array, rng: RandomNumberGenerator) -> void:
	for i: int in range(values.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var temp: Variant = values[i]
		values[i] = values[j]
		values[j] = temp


# --- Pasa algo en el medio ---

static func _add_event(template: RoomTemplate, kind: StringName, config: StageRoomsConfig,
		rng: RandomNumberGenerator) -> void:
	var holder: Node = template.get_node_or_null("Features")
	if holder == null:
		holder = Node3D.new()
		holder.name = "Features"
		template.add_child(holder)
	var feature := RoomEventFeature.new()
	feature.kind = kind
	feature.fall_delay = config.variant_event_delay
	if kind == &"tree":
		# Un árbol del borde que se cae hacia el medio y parte la sala.
		var side: float = -1.0 if rng.randf() < 0.5 else 1.0
		feature.position = Vector3(21.5 * side, 0.0, rng.randf_range(-7.0, 3.0))
		feature.fall_dir = Vector3(-side, 0.0, rng.randf_range(-0.25, 0.25)).normalized()
		feature.height = 12.0
	holder.add_child(feature)
