class_name RoomZone
extends Node3D
## Zona del piso de una sala hecha a mano (2026-12-03). Un rectángulo (size, centrado en el nodo)
## o un círculo (radius > 0) con un comportamiento:
##   water: agua honda; no se puede pasar (como una pared baja; las redondas, como las fuentes, también).
##   ford: agua baja; se cruza, pero frena.
##   mud: barro; frena a todos, jugadores y enemigos.
##   void: vacío (un agujero que se oscurece hasta el negro). Los enemigos que caen se pierden.
##         Los jugadores caen, desaparecen y a los 2 s vuelven al borde con menos vida (2026-12-03,
##         pedido del grupo: como en los juegos de Lego). Los puentes (bridges) son franjas seguras.
##   grass: pasto alto; esconde a los enemigos que esperan adentro hasta que te acercás.

const COLORS := {&"water": Color(0.16, 0.42, 0.52, 0.92), &"ford": Color(0.25, 0.52, 0.6, 0.75),
		&"mud": Color(0.33, 0.22, 0.11, 0.95), &"void": Color(0.02, 0.02, 0.02, 1.0)}
const TICK := 0.25
## Al caer al vacío: parte de la vida que se pierde, cuánto tarda en volver y a qué distancia del
## borde reaparece.
const FALL_DAMAGE_RATIO := 0.15
const FALL_TIME := 2.0
const RESPAWN_MARGIN := 1.4
const PIT_SHADER: Shader = preload("res://assets/shaders/pit.gdshader")
## Barro, agua y vado con borde irregular, ondas y charcos (2026-12-09).
const ZONE_SHADER: Shader = preload("res://assets/shaders/room_zone.gdshader")
const ROCK_MATERIAL: Material = preload("res://assets/materials/rock_material.tres")
## Cuánto más grande se dibuja el plano de la zona, para que entre la orilla irregular.
const EDGE_PAD := 1.6
## Un "puente" sobre el vacío así de ancho es una repisa de tierra firme, no un puente de madera.
const LEDGE_MIN := 6.0
## Pasto alto: a esta distancia de un jugador, el escondido se ve.
const GRASS_REVEAL := 4.5

@export var kind: StringName = &"mud"
@export var size: Vector2 = Vector2(6, 4)
@export var radius: float = 0.0
## Puentes sobre el vacío o el agua: rectángulos (x, z, ancho, largo) en coordenadas de la sala.
@export var bridges: Array[Rect2] = []

var _tick: float = 0.0
## Los que están cayendo (para no hacerlos caer de nuevo).
var _falling: Dictionary = {}
## Los jugadores que están cayendo: id -> [jugador, animación].
var _sinking: Dictionary = {}


func _ready() -> void:
	if kind in [&"void", &"water"]:
		add_to_group(RoomNav.GROUP)
	_build()


# --- Para que los enemigos no se metan (RoomNav) ---

## El eje que se cruza: 1 (z) si la franja es más ancha que alta, 0 (x) si no.
func _cross_axis() -> int:
	return 1 if size.y <= size.x else 0


## Puentes que van de un lado al otro de la franja (los que no llegan son repisas).
func _spanning_bridges() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var axis: int = _cross_axis()
	var center := Vector2(global_position.x, global_position.z)
	for bridge: Rect2 in bridges:
		if bridge.position[axis] <= center[axis] - size[axis] * 0.5 + 0.1 \
				and bridge.end[axis] >= center[axis] + size[axis] * 0.5 - 0.1:
			out.append(bridge)
	return out


## Tapado para caminar: adentro (con margen) y fuera de los puentes (lejos de sus bordes).
func _nav_blocked(point: Vector3) -> bool:
	var local := Vector2(point.x - global_position.x, point.z - global_position.z)
	if radius > 0.0:
		if local.length() > radius + RoomNav.MARGIN:
			return false
	elif absf(local.x) > size.x * 0.5 + RoomNav.MARGIN or absf(local.y) > size.y * 0.5 + RoomNav.MARGIN:
		return false
	for bridge: Rect2 in bridges:
		if bridge.grow(-0.35).has_point(Vector2(point.x, point.z)):
			return false
	return true


func avoid_direction(from: Vector3, dir: Vector3, prefer: float) -> Vector3:
	if not RoomNav.path_blocked(from, dir, _nav_blocked):
		return dir
	if radius > 0.0:
		return RoomNav.around_circle(from, dir, global_position, radius, prefer)
	var spot := Vector2(from.x, from.z)
	var center := Vector2(global_position.x, global_position.z)
	var half: Vector2 = size * 0.5
	var axis: int = _cross_axis()
	var other: int = 1 - axis
	# Arriba de un puente o una repisa: seguir por el puente, sin irse por los costados.
	for bridge: Rect2 in bridges:
		if bridge.grow(0.2).has_point(spot):
			var forward: float = signf(dir[axis] if axis == 0 else dir.z)
			if not _spanning_bridges().has(bridge):
				# Repisa: salir por el lado que da a tierra firme.
				forward = 1.0 if bridge.end[axis] > center[axis] + half[axis] else -1.0
			elif forward == 0.0:
				forward = prefer
			var lateral: float = clampf(bridge.get_center()[other] - spot[other], -1.0, 1.0) * 0.8
			var go := Vector2.ZERO
			go[axis] = forward
			go[other] = lateral
			go = go.normalized()
			return Vector3(go.x, 0.0, go.y)
	var crossings: Array[Rect2] = _spanning_bridges()
	if crossings.is_empty():
		var slide: Vector2 = RoomNav.around_box(spot - center, Vector2(dir.x, dir.z), half, prefer)
		return Vector3(slide.x, 0.0, slide.y)
	# Ir hasta la entrada del puente que más convenga y cruzar por ahí.
	var side: float = 1.0 if spot[axis] >= center[axis] else -1.0
	var goal: Vector2 = spot + Vector2(dir.x, dir.z) * 12.0
	var best_entry := Vector2.ZERO
	var best_bridge := Rect2()
	var best_cost: float = INF
	for bridge: Rect2 in crossings:
		var entry := Vector2.ZERO
		entry[other] = bridge.get_center()[other]
		entry[axis] = center[axis] + side * (half[axis] + 1.0)
		var exit := entry
		exit[axis] = center[axis] - side * (half[axis] + 1.0)
		var cost: float = spot.distance_to(entry) + exit.distance_to(goal)
		if cost < best_cost:
			best_cost = cost
			best_entry = entry
			best_bridge = bridge
	var lined_up: bool = absf(spot[other] - best_entry[other]) < best_bridge.size[other] * 0.5 - 0.5
	if lined_up and absf(spot[axis] - center[axis]) <= half[axis] + 1.3:
		var go := Vector2.ZERO
		go[axis] = -side
		go[other] = clampf(best_entry[other] - spot[other], -1.0, 1.0) * 0.8
		go = go.normalized()
		return Vector3(go.x, 0.0, go.y)
	var to_entry: Vector2 = (best_entry - spot).normalized()
	return Vector3(to_entry.x, 0.0, to_entry.y)


## ¿El punto está sobre la zona? (sin contar los puentes; para sacar el pasto).
func covers(point: Vector3) -> bool:
	for bridge: Rect2 in bridges:
		if (kind == &"mud" or _is_ledge(bridge)) and bridge.grow(-0.4).has_point(Vector2(point.x, point.z)):
			return false
	var local := Vector2(point.x - global_position.x, point.z - global_position.z)
	if radius > 0.0:
		return local.length() <= radius + 0.3
	return absf(local.x) <= size.x * 0.5 + 0.3 and absf(local.y) <= size.y * 0.5 + 0.3


func _is_ledge(bridge: Rect2) -> bool:
	return kind == &"void" and minf(bridge.size.x, bridge.size.y) >= LEDGE_MIN


## Rectángulo en coordenadas de la zona, como lo piden los shaders: centro x, z, medio ancho y fondo.
func _local_rect(rect: Rect2) -> Vector4:
	var c: Vector2 = rect.get_center()
	return Vector4(c.x - global_position.x, c.y - global_position.z, rect.size.x * 0.5, rect.size.y * 0.5)


## Vacío o agua honda a menos de `margin`: ahí no se puede dejar nada. Arriba de un puente, sí, si no queda
## colgando del borde.
func is_hazard_near(point: Vector3, margin: float) -> bool:
	if not kind in [&"void", &"water"]:
		return false
	var at := Vector2(point.x, point.z)
	var local := at - Vector2(global_position.x, global_position.z)
	if radius > 0.0:
		if local.length() > radius + margin:
			return false
	elif absf(local.x) > size.x * 0.5 + margin or absf(local.y) > size.y * 0.5 + margin:
		return false
	for bridge: Rect2 in bridges:
		if bridge.grow(-margin).has_point(at):
			return false
	return true


func contains(point: Vector3) -> bool:
	var local := Vector2(point.x - global_position.x, point.z - global_position.z)
	var inside: bool
	if radius > 0.0:
		inside = local.length() <= radius
	else:
		inside = absf(local.x) <= size.x * 0.5 and absf(local.y) <= size.y * 0.5
	if not inside:
		return false
	for bridge: Rect2 in bridges:
		if bridge.has_point(Vector2(point.x, point.z)):
			return false
	return true


func _physics_process(delta: float) -> void:
	match kind:
		&"void":
			_void_tick()
		&"grass":
			_grass_tick()
		&"mud", &"ford":
			_tick -= delta
			if _tick <= 0.0:
				_tick = TICK
				_slow_inside()


func _slow_inside() -> void:
	for group: StringName in [&"players", &"enemies"]:
		for node: Node in get_tree().get_nodes_in_group(group):
			var body := node as Combatant
			if body != null and contains(body.global_position):
				body.status.apply(StatusEffects.SLOW, TICK + 0.2)


func _void_tick() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerCharacter
		if player == null or player.health.is_dead or _falling.has(player.get_instance_id()):
			continue
		if contains(player.global_position) and not player.is_dodging():
			_fall_player(player)
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy != null and not Net.is_client and not enemy.health.is_dead and not enemy.is_controlled \
				and not _falling.has(enemy.get_instance_id()) \
				and not enemy.is_in_group(&"boss") and contains(enemy.global_position):
			_fall_enemy(enemy)


## Cae: se hunde y desaparece; a los 2 s vuelve al borde más cercano con menos vida.
func _fall_player(player: PlayerCharacter) -> void:
	var id: int = player.get_instance_id()
	_falling[id] = true
	# Online, al de otra compu solo se lo ve caer: dónde vuelve y con cuánta vida lo dice la suya.
	if not player.is_remote():
		player.velocity = Vector3.ZERO
		player.knockback_velocity = Vector3.ZERO
		player.start_action(FALL_TIME + 0.1, 0.0)
		player.health.make_invulnerable(FALL_TIME + 0.8)
	Sound.play("dodge", -4.0)
	Events.floating_text_requested.emit(player.global_position + Vector3.UP * 2.6, "¡Aaaah!", Color(0.85, 0.85, 0.9))
	var visual: Node3D = player.visual
	var sink: Tween = player.create_tween()
	_sinking[id] = [player, sink]
	sink.tween_property(visual, "position:y", -3.0, 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	sink.parallel().tween_property(visual, "scale", Vector3.ONE * 0.3, 0.6)
	sink.tween_callback(func() -> void: visual.visible = false)
	sink.tween_interval(FALL_TIME - 0.6)
	sink.tween_callback(func() -> void:
		_falling.erase(id)
		_sinking.erase(id)
		if not is_instance_valid(player):
			return
		if player.is_remote():
			visual.position.y = 0.0
			visual.scale = Vector3.ONE
			visual.visible = true
			return
		var back: Vector3 = respawn_point(player.global_position)
		player.global_position = back
		player.reset_physics_interpolation()
		player.velocity = Vector3.ZERO
		visual.position.y = 0.0
		visual.scale = Vector3.ONE
		visual.visible = true
		player.health.make_invulnerable(0.8)
		Fx.ring_burst(get_parent(), back, 1.2, Color(0.85, 0.85, 0.9), 0.3)
		var info := DamageInfo.new()
		info.amount = player.health.max_health * FALL_DAMAGE_RATIO
		info.attacker_team = DamageInfo.Team.ENEMIES
		info.source = &"vacio"
		info.min_health_left = _fall_health_floor(player.health)
		player.health.apply_damage(info)
		Events.floating_text_requested.emit(back + Vector3.UP * 2.6, "¡Volví!", Color(0.85, 0.85, 0.9)))


## Si la sala se va con alguien cayendo (otro cruzó la puerta), nadie lo iba a devolver y quedaba
## invisible para siempre (encontrado el 2026-12-30). Entra a la sala nueva entero y sin perder vida.
func _exit_tree() -> void:
	for id: int in _sinking:
		_falling.erase(id)
		(_sinking[id][1] as Tween).kill()
		var player: Variant = _sinking[id][0]
		if is_instance_valid(player):
			player.visual.position.y = 0.0
			player.visual.scale = Vector3.ONE
			player.visual.visible = true
	_sinking.clear()


## La caída no mata: como mucho te deja con 1 de vida. Salvo que ya estés en 1 (pedido del grupo,
## 2026-12-30). Se mira lo que dice la barra, que redondea.
func _fall_health_floor(health: HealthComponent) -> float:
	return 1.0 if roundi(health.current) > 1 else 0.0


## El borde más cercano, del lado de afuera del agujero.
func respawn_point(from: Vector3) -> Vector3:
	var local := Vector3(from.x - global_position.x, 0.0, from.z - global_position.z)
	if radius > 0.0:
		var dir: Vector3 = local.normalized() if local.length_squared() > 0.01 else Vector3.BACK
		return global_position + dir * (radius + RESPAWN_MARGIN)
	var half: Vector2 = size * 0.5
	var to_x: float = half.x - absf(local.x)
	var to_z: float = half.y - absf(local.z)
	var out := local
	if to_z <= to_x or half.x > 20.0:
		out.z = signf(local.z if absf(local.z) > 0.01 else 1.0) * (half.y + RESPAWN_MARGIN)
	else:
		out.x = signf(local.x if absf(local.x) > 0.01 else 1.0) * (half.x + RESPAWN_MARGIN)
	return Vector3(global_position.x + out.x, 0.0, global_position.z + out.z)


## Enemigo: se hunde y se pierde.
func _fall_enemy(enemy: Enemy) -> void:
	_falling[enemy.get_instance_id()] = true
	enemy.set_controlled(true)
	Events.floating_text_requested.emit(enemy.global_position + Vector3.UP * 2.4, "¡Al vacío!", Color(1, 1, 1))
	var sink: Tween = enemy.create_tween()
	sink.tween_property(enemy.visual, "position:y", -3.0, 0.5).set_ease(Tween.EASE_IN)
	sink.parallel().tween_property(enemy.visual, "scale", Vector3.ONE * 0.3, 0.5)
	sink.tween_callback(func() -> void:
		if not is_instance_valid(enemy) or enemy.health.is_dead:
			return
		var info := DamageInfo.new()
		info.amount = enemy.health.current + enemy.health.shield + 1.0
		info.attacker_team = DamageInfo.Team.PLAYERS
		info.tags.append(&"fall")
		info.source = &"vacio"
		enemy.health.apply_damage(info))


func _grass_tick() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy == null or not contains(enemy.global_position):
			continue
		var hidden: bool = enemy.waiting and not _player_near(enemy.global_position)
		enemy.visual.visible = not hidden


func _player_near(point: Vector3) -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if (node as Node3D).global_position.distance_to(point) <= GRASS_REVEAL:
			return true
	return false


# --- Cómo se ve ---

func _build() -> void:
	if kind == &"grass":
		_build_grass()
		return
	var mesh := MeshInstance3D.new()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kind == &"void":
		var pit := ShaderMaterial.new()
		pit.shader = PIT_SHADER
		pit.set_shader_parameter("size_m", Vector2(radius * 2.0, radius * 2.0) if radius > 0.0 else size)
		pit.set_shader_parameter("round_shape", radius > 0.0)
		var ledges: Array[Vector4] = []
		for bridge: Rect2 in bridges:
			if _is_ledge(bridge):
				ledges.append(_local_rect(bridge))
		pit.set_shader_parameter("ledges", ledges)
		pit.set_shader_parameter("ledge_count", ledges.size())
		var plane := PlaneMesh.new()
		plane.size = Vector2(radius * 2.0, radius * 2.0) if radius > 0.0 else size
		mesh.mesh = plane
		mesh.material_override = pit
		mesh.position.y = 0.04
		add_child(mesh)
		_build_void_edge()
		for bridge: Rect2 in bridges:
			if _is_ledge(bridge):
				_build_ledge_edge(bridge)
			else:
				_build_bridge(bridge, true)
		return
	# Barro, agua y vado: un plano con el shader de zonas, un poco más grande que la zona para que
	# la orilla quede irregular.
	var shape_size: Vector2 = Vector2(radius * 2.0, radius * 2.0) if radius > 0.0 else size
	var plane := PlaneMesh.new()
	plane.size = shape_size + Vector2.ONE * EDGE_PAD
	mesh.mesh = plane
	var material := ShaderMaterial.new()
	material.shader = ZONE_SHADER
	material.set_shader_parameter("mode", {&"mud": 0, &"water": 1, &"ford": 2}.get(kind, 0))
	material.set_shader_parameter("zone_m", shape_size)
	material.set_shader_parameter("plane_m", plane.size)
	material.set_shader_parameter("round_shape", radius > 0.0)
	# El agua corre a lo largo de la franja.
	material.set_shader_parameter("flow", Vector2(1, 0) if size.x >= size.y else Vector2(0, 1))
	var islands: Array[Vector4] = []
	if kind == &"mud":
		for bridge: Rect2 in bridges:
			islands.append(_local_rect(bridge))
	material.set_shader_parameter("islands", islands)
	material.set_shader_parameter("island_count", mini(islands.size(), 6))
	mesh.material_override = material
	mesh.position.y = 0.035 if kind == &"mud" else 0.05
	add_child(mesh)
	if kind == &"water":
		# No se puede pasar: una pared baja invisible (salvo en los puentes, que se arman aparte).
		_build_water_walls()
	if kind in [&"water", &"ford"]:
		_build_banks()
	if kind == &"mud":
		_build_mud_details()
	for bridge: Rect2 in bridges:
		if kind == &"mud":
			_build_island_edge(bridge)
		else:
			_build_bridge(bridge, false)


## Una piedra redondeada (orillas, bordes del vacío, islas).
func _stone(at: Vector3, size_m: float, rng: RandomNumberGenerator, flat: float = 1.3) -> void:
	var stone := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = size_m
	sphere.height = size_m * flat
	sphere.radial_segments = 10
	sphere.rings = 5
	sphere.material = ROCK_MATERIAL
	stone.mesh = sphere
	stone.position = at
	stone.rotation.y = rng.randf() * TAU
	stone.scale = Vector3(rng.randf_range(0.8, 1.25), 1.0, rng.randf_range(0.8, 1.25))
	stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stone)


## Juncos: matitas de hojas finitas y verde oscuro (MultiMesh: muchas hojas, un solo nodo).
func _reeds(spots: Array[Vector3], rng: RandomNumberGenerator) -> void:
	if spots.is_empty():
		return
	var blade := PrismMesh.new()
	blade.size = Vector3(0.07, 1.0, 0.04)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.24, 0.36, 0.14)
	material.roughness = 0.9
	blade.material = material
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = blade
	var per_tuft: int = 7
	multi.instance_count = spots.size() * per_tuft
	var index: int = 0
	for spot: Vector3 in spots:
		for i: int in per_tuft:
			var height: float = rng.randf_range(0.5, 1.1)
			var basis := Basis(Vector3.UP, rng.randf() * TAU) \
					* Basis(Vector3.RIGHT, rng.randf_range(-0.35, 0.35)) \
					* Basis.from_scale(Vector3(1.0, height, 1.0))
			var offset := Vector3(rng.randf_range(-0.3, 0.3), height * 0.5, rng.randf_range(-0.3, 0.3))
			multi.set_instance_transform(index, Transform3D(basis, spot + offset))
			index += 1
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


## Orillas del agua y del vado: piedras y juncos salteados (no en los puentes).
func _build_banks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(global_position) + 17
	var reeds: Array[Vector3] = []
	var spots: Array[Vector3] = []
	if radius > 0.0:
		var count: int = maxi(int(TAU * radius / 1.4), 8)
		for i: int in count:
			var angle: float = TAU * i / count + rng.randf_range(-0.15, 0.15)
			spots.append(Vector3(cos(angle), 0.0, sin(angle)) * (radius + rng.randf_range(0.1, 0.5)))
	else:
		var along_x: bool = size.x >= size.y
		var length: float = size.x if along_x else size.y
		var half_width: float = (size.y if along_x else size.x) * 0.5
		var count: int = maxi(int(length / 1.6), 4)
		for side: float in [-1.0, 1.0]:
			for i: int in count:
				var a: float = -length * 0.5 + (i + rng.randf_range(0.2, 0.8)) * length / count
				var b: float = side * (half_width + rng.randf_range(0.1, 0.55))
				spots.append(Vector3(a, 0.0, b) if along_x else Vector3(b, 0.0, a))
	for spot: Vector3 in spots:
		if _on_any_bridge(spot, 0.8):
			continue
		var roll: float = rng.randf()
		if roll < 0.45:
			reeds.append(spot)
		elif roll < 0.8:
			_stone(spot + Vector3(0, 0.05, 0), rng.randf_range(0.22, 0.42), rng, 0.9)
	_reeds(reeds, rng)


func _on_any_bridge(local_spot: Vector3, margin: float) -> bool:
	var world := Vector2(global_position.x + local_spot.x, global_position.z + local_spot.z)
	for bridge: Rect2 in bridges:
		if bridge.grow(margin).has_point(world):
			return true
	return false


## Barro: algunos juncos y piedras en la orilla, para que se lea como un pantano y no un piso marrón.
func _build_mud_details() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(global_position) + 31
	var reeds: Array[Vector3] = []
	var half: Vector2 = (Vector2(radius, radius) if radius > 0.0 else size * 0.5)
	var count: int = int((half.x + half.y) * 0.6)
	for i: int in count:
		# Sobre el borde, en un lado al azar.
		var t_along: float = rng.randf_range(-1.0, 1.0)
		var spot: Vector3
		match rng.randi() % 4:
			0: spot = Vector3(t_along * half.x, 0, -half.y - 0.2)
			1: spot = Vector3(t_along * half.x, 0, half.y + 0.2)
			2: spot = Vector3(-half.x - 0.2, 0, t_along * half.y)
			_: spot = Vector3(half.x + 0.2, 0, t_along * half.y)
		if _on_any_bridge(spot, 0.3):
			continue
		if rng.randf() < 0.6:
			reeds.append(spot)
		else:
			_stone(spot + Vector3(0, 0.05, 0), rng.randf_range(0.2, 0.35), rng, 0.8)
	_reeds(reeds, rng)


## Islas del barro: el pasto se ve por el agujero del shader; alrededor, unas piedritas y juncos
## para que se lea como tierra firme más alta.
func _build_island_edge(rect: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(rect.position)
	var reeds: Array[Vector3] = []
	var perimeter: float = (rect.size.x + rect.size.y) * 2.0
	var count: int = int(perimeter / 1.3)
	for i: int in count:
		var spot2: Vector2 = _perimeter_point(rect, (i + rng.randf_range(0.2, 0.8)) / count)
		var spot := Vector3(spot2.x - global_position.x, 0.0, spot2.y - global_position.z)
		if rng.randf() < 0.55:
			_stone(spot + Vector3(0, 0.04, 0), rng.randf_range(0.18, 0.32), rng, 0.8)
		elif rng.randf() < 0.6:
			reeds.append(spot)
	_reeds(reeds, rng)


## Un punto sobre el borde del rectángulo (0 a 1 da toda la vuelta).
func _perimeter_point(rect: Rect2, k: float) -> Vector2:
	var w: float = rect.size.x
	var h: float = rect.size.y
	var d: float = fposmod(k, 1.0) * (w + h) * 2.0
	if d < w:
		return rect.position + Vector2(d, 0)
	d -= w
	if d < h:
		return rect.position + Vector2(w, d)
	d -= h
	if d < w:
		return rect.end - Vector2(d, 0)
	d -= w
	return rect.end - Vector2(w, d)


## Repisas de tierra en el barranco: piedras en los bordes que dan al vacío.
func _build_ledge_edge(rect: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(rect.position) + 5
	var perimeter: float = (rect.size.x + rect.size.y) * 2.0
	var count: int = int(perimeter / 1.1)
	for i: int in count:
		var spot2: Vector2 = _perimeter_point(rect, (i + 0.5) / count)
		var probe := Vector3(spot2.x, 0.0, spot2.y)
		# Solo donde del otro lado hay vacío (no sobre el borde que da al piso de la sala).
		var out: Vector2 = (spot2 - rect.get_center()).normalized() * 0.6
		if not contains(Vector3(spot2.x + out.x, 0.0, spot2.y + out.y)):
			continue
		_stone(probe - Vector3(global_position.x, 0.0, global_position.z) + Vector3(0, 0.12, 0),
				rng.randf_range(0.35, 0.5), rng)


## Borde de piedras alrededor del vacío, para que se lea dónde termina el piso.
func _build_void_edge() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(global_position)
	var spots: Array[Vector3] = []
	if radius > 0.0:
		var count: int = maxi(int(TAU * radius / 1.1), 8)
		for i: int in count:
			var angle: float = TAU * i / count
			spots.append(Vector3(cos(angle), 0.0, sin(angle)) * (radius + 0.15))
	else:
		# Solo en los bordes largos que dan al piso (los cortos suelen ser las paredes de la sala).
		var half: Vector2 = size * 0.5
		var count: int = maxi(int(size.x / 1.1), 4)
		for side: float in [-1.0, 1.0]:
			for i: int in count:
				var x: float = -half.x + (i + 0.5) * size.x / count
				spots.append(Vector3(x, 0.0, side * (half.y + 0.15)))
	for spot: Vector3 in spots:
		if _on_any_bridge(spot, 0.4):
			continue
		_stone(spot + Vector3(0, 0.12, 0), rng.randf_range(0.35, 0.55), rng)


func _build_water_walls() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 512
	body.collision_mask = 0
	add_child(body)
	# Laguna o fuente redonda: no se entra (antes no tenía pared y el jugador se quedaba adentro
	# pegando, con los enemigos sin poder entrar).
	if radius > 0.0:
		var round_shape := CollisionShape3D.new()
		var cylinder := CylinderShape3D.new()
		cylinder.radius = radius
		cylinder.height = 1.6
		round_shape.shape = cylinder
		round_shape.position.y = 0.8
		body.add_child(round_shape)
		return
	# Partido en tramos para dejar libres los puentes.
	var cuts: Array[float] = [-size.x * 0.5]
	var spans: Array[Vector2] = []
	for bridge: Rect2 in bridges:
		spans.append(Vector2(bridge.position.x - global_position.x, bridge.end.x - global_position.x))
	spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var start: float = -size.x * 0.5
	for span: Vector2 in spans + [Vector2(size.x * 0.5, size.x * 0.5)]:
		var width: float = span.x - start
		if width > 0.2:
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(width, 1.6, size.y)
			shape.shape = box
			shape.position = Vector3(start + width * 0.5, 0.8, 0.0)
			body.add_child(shape)
		start = span.y


## Puente de tablones: tablas cruzadas con su veta y un poco de color distinto cada una, dos vigas
## abajo, postes en las puntas y barandas (de soga sobre el vacío, de madera sobre el agua).
func _build_bridge(bridge: Rect2, rope: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(bridge.position) + 3
	var root := Node3D.new()
	root.top_level = true
	add_child(root)
	root.global_position = Vector3(bridge.get_center().x, 0.0, bridge.get_center().y)
	var along_x: bool = bridge.size.x > bridge.size.y
	var length: float = bridge.size.x if along_x else bridge.size.y
	var width: float = bridge.size.y if along_x else bridge.size.x
	var axis := Vector3.RIGHT if along_x else Vector3.BACK
	var side := Vector3.BACK if along_x else Vector3.RIGHT
	var wood := Color(0.47, 0.31, 0.16)
	# Vigas de abajo.
	for s: float in [-1.0, 1.0]:
		var beam := _box(root, axis * length + side * 0.25 + Vector3.UP * 0.2, wood.darkened(0.35))
		beam.position = side * s * (width * 0.5 - 0.35) + Vector3.UP * 0.0
	# Tablas.
	var plank_w: float = 0.42
	var count: int = int(length / (plank_w + 0.06))
	for i: int in count:
		var a: float = -length * 0.5 + (i + 0.5) * length / count
		var tint: Color = wood.lightened(rng.randf_range(-0.12, 0.12))
		var plank := _box(root, side * (width - rng.randf_range(0.0, 0.25)) + axis * plank_w + Vector3.UP * 0.08, tint)
		plank.position = axis * a + side * rng.randf_range(-0.06, 0.06) + Vector3.UP * 0.1
		plank.rotation = side * 0.0 + Vector3.UP * rng.randf_range(-0.04, 0.04)
	# Postes y barandas.
	var post_color: Color = wood.darkened(0.25)
	for s: float in [-1.0, 1.0]:
		for e: float in [-1.0, 1.0]:
			var post := _box(root, Vector3(0.18, 1.1, 0.18), post_color)
			post.position = side * s * (width * 0.5 - 0.1) + axis * e * (length * 0.5 - 0.1) + Vector3.UP * 0.55
		var rail_color: Color = Color(0.72, 0.62, 0.42) if rope else wood
		var thick: float = 0.06 if rope else 0.12
		var rail := _box(root, axis * length + side * thick + Vector3.UP * thick, rail_color)
		rail.position = side * s * (width * 0.5 - 0.1) + Vector3.UP * (0.85 if rope else 0.9)


func _box(parent: Node3D, box_size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(absf(box_size.x), absf(box_size.y), absf(box_size.z))
	mesh.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	mesh.material_override = material
	parent.add_child(mesh)
	return mesh


## Pasto alto: muchas hojas altas con MultiMesh.
func _build_grass() -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	var blade := PrismMesh.new()
	blade.size = Vector3(0.12, 1.1, 0.04)
	multi.mesh = blade
	var count: int = int(size.x * size.y * 7.0)
	multi.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(global_position)
	for i: int in count:
		var p := Vector3(rng.randf_range(-size.x * 0.5, size.x * 0.5), 0.55,
				rng.randf_range(-size.y * 0.5, size.y * 0.5))
		var basis := Basis(Vector3.UP, rng.randf() * TAU).rotated(Vector3.RIGHT, rng.randf_range(-0.2, 0.2))
		basis = basis.scaled(Vector3.ONE * rng.randf_range(0.8, 1.3))
		multi.set_instance_transform(i, Transform3D(basis, p))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.36, 0.52, 0.16)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	instance.material_override = material
	add_child(instance)
