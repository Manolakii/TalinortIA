class_name CombatDirector
extends Node3D
## Maneja una sala de combate: oleadas, élites, la Recompensa del Croco, y cuándo se gana
## (no quedan enemigos en la última oleada) o se pierde (cayeron todos los jugadores).

signal wave_started(index: int, total: int)
signal room_cleared
signal room_failed

enum Phase { WAITING, FIGHTING, CLEARED, FAILED }

const SPAWN_GAP := 0.12

## Dormidos: el ruido de la pelea a esta distancia los puede despertar (chance por golpe).
const SLEEP_NOISE_RADIUS := 9.0
const SLEEP_WAKE_CHANCE := 0.15
## Árbol vigía: cuántos refuerzos llama.
const ALARM_REINFORCEMENTS := 4

## Lo que se le puede pedir desde otra compu (NetRoom). Online, las oleadas las maneja el anfitrión.
const NET_METHODS: Array[StringName] = [&"_note", &"_wave_over", &"_sync_time", &"_show_wave"]
const NET_REACH := 50.0

var waves: RoomWaves
var state: Phase = Phase.WAITING
var wave_index: int = -1
var rng := RandomNumberGenerator.new()
## Multiplica los enemigos comunes (los escenarios más avanzados traen más).
var count_multiplier: float = 1.0
## Élites extra por oleada.
var extra_elites: int = 0
## Sala de aguante (pedido del grupo): si es > 0, no hay oleadas fijas; llegan tandas sin parar
## durante este tiempo y al terminar, los que quedan se van corriendo.
var survival_time: float = 0.0
var survival_interval: float = 2.2
var survival_max_alive: int = 12
## Multiplica la chance de oro de cada enemigo (en el aguante vienen muchos).
var gold_factor: float = 1.0
## Tiempo que falta en el aguante.
var time_left: float = 0.0

var _sync_timer: float = 0.0
var _timer: float = 0.0
var _pending: Array[Dictionary] = []
var _bounty_given: bool = false
var _survival_started: bool = false
var _group_index: int = 0
var _gap: float = 0.0
## Salas estilo Hades: cuánto falta para que se despierte toda la primera tanda (-1 = nadie se
## despertó todavía).
var _alert_all_left: float = -1.0
## Sala hecha a mano (puestos y entradas de refuerzos), o null.
var template: RoomTemplate
## Tipos de la oleada actual (para los refuerzos que llaman los árboles vigías).
var _wave_types: Array[StringName] = []


func _ready() -> void:
	add_to_group(&"combat_director")
	rng.seed = RunState.room_seed(&"director")
	# La primera tanda ya está en la sala cuando entran (un instante después, para que las paredes
	# recién armadas ya existan para la física y nadie quede adentro de una).
	_timer = 0.1 if waves.first_wave_waits else waves.wave_delay
	Events.hit_landed.connect(_on_noise)
	if template != null:
		for tree: RoomProp in template.watch_trees():
			tree.alarm.connect(_on_alarm)


func _physics_process(delta: float) -> void:
	if state == Phase.CLEARED or state == Phase.FAILED:
		return
	if Net.is_client:
		time_left = maxf(time_left - delta, 0.0)
		return
	if _all_players_down():
		state = Phase.FAILED
		room_failed.emit()
		return
	if survival_time > 0.0:
		_survival_tick(delta)
		return
	if _alert_all_left > 0.0:
		_alert_all_left -= delta
		if _alert_all_left <= 0.0:
			for node: Node in get_tree().get_nodes_in_group(&"enemies"):
				var enemy := node as Enemy
				if enemy != null and enemy.waiting:
					enemy.alert()
	if not _pending.is_empty():
		_timer -= delta
		if _timer <= 0.0:
			_timer = SPAWN_GAP
			_spawn(_pending.pop_front())
		return
	match state:
		Phase.WAITING:
			_timer -= delta
			if _timer <= 0.0:
				_start_wave(wave_index + 1)
		Phase.FIGHTING:
			if alive_enemies() == 0:
				Net.room.order(self, &"_wave_over", [wave_index])
				if wave_index + 1 >= waves.waves.size():
					state = Phase.CLEARED
					room_cleared.emit()
					Events.room_cleared.emit()
				else:
					state = Phase.WAITING
					_timer = waves.wave_delay


func _survival_tick(delta: float) -> void:
	if not _survival_started:
		_survival_started = true
		time_left = survival_time
		state = Phase.FIGHTING
		_timer = 0.3
		_announce("¡Aguanten %d segundos!" % roundi(survival_time), Color.WHITE)
	time_left -= delta
	_sync_timer -= delta
	if _sync_timer <= 0.0:
		_sync_timer = 1.0
		Net.room.order(self, &"_sync_time", [time_left])
	if time_left <= 0.0:
		time_left = 0.0
		stop_and_scatter()
		room_cleared.emit()
		return
	if not _pending.is_empty():
		_gap -= delta
		if _gap <= 0.0:
			_gap = SPAWN_GAP
			_spawn(_pending.pop_front())
	_timer -= delta
	if _timer > 0.0 or alive_enemies() + _pending.size() >= max_alive():
		return
	# Hacia el final llegan más seguido.
	var progress: float = 1.0 - time_left / survival_time
	_timer = survival_interval * lerpf(1.0, 0.6, progress)
	var players: int = Scaling.players_for_scaling()
	for entry: RoomWaves.Entry in RoomWaves.parse_wave(waves.waves[_group_index % waves.waves.size()]):
		var count: int = Scaling.enemy_count(Balance.difficulty, RunState.difficulty, players,
				roundi(entry.count * count_multiplier))
		for i: int in count:
			_pending.append({"id": entry.enemy_id, "elite": false})
	_group_index += 1


## Pasa a modo aguante a mitad de la sala (defensa de los presos): `burst` llega de golpe
## (una tanda en formato de oleada) y después siguen las tandas durante `time` segundos.
func start_defense(time: float, burst: String, interval: float, max_alive_base: int) -> void:
	survival_time = time
	survival_interval = interval
	survival_max_alive = max_alive_base
	_survival_started = false
	state = Phase.FIGHTING
	var players: int = Scaling.players_for_scaling()
	for entry: RoomWaves.Entry in RoomWaves.parse_wave(burst):
		var count: int = Scaling.enemy_count(Balance.difficulty, RunState.difficulty, players,
				roundi((entry.count - entry.elites) * count_multiplier))
		for i: int in count:
			_pending.append({"id": entry.enemy_id, "elite": false})
		for i: int in entry.elites:
			_pending.append({"id": entry.enemy_id, "elite": true, "extra": true})
	_gap = 0.0


## Máximo de enemigos vivos a la vez en el aguante.
func max_alive() -> int:
	return roundi(survival_max_alive * (1.0 + 0.25 * (Scaling.players_for_scaling() - 1)))


func alive_enemies() -> int:
	return get_tree().get_nodes_in_group(&"enemies").size()


func total_waves() -> int:
	return waves.waves.size()


func _start_wave(index: int) -> void:
	wave_index = index
	state = Phase.FIGHTING
	var players: int = Scaling.players_for_scaling()
	var config: DifficultyConfig = Balance.difficulty
	for entry: RoomWaves.Entry in RoomWaves.parse_wave(waves.waves[index]):
		var commons: int = roundi((entry.count - entry.elites) * count_multiplier)
		var scaled: int = Scaling.enemy_count(config, RunState.difficulty, players, commons)
		for i: int in scaled:
			_pending.append({"id": entry.enemy_id, "elite": false})
		for i: int in entry.elites:
			_pending.append({"id": entry.enemy_id, "elite": true})
	# Élites extra según la dificultad (de los tipos de esta oleada, menos el Chamán).
	var entries: Array[RoomWaves.Entry] = RoomWaves.parse_wave(waves.waves[index])
	var fighters: Array[StringName] = []
	for entry: RoomWaves.Entry in entries:
		if entry.enemy_id != &"chaman_sombra":
			fighters.append(entry.enemy_id)
	for i: int in config.extra_elites_per_wave[RunState.difficulty] + extra_elites:
		if not fighters.is_empty():
			_pending.append({"id": fighters[rng.randi_range(0, fighters.size() - 1)], "elite": true,
					"extra": true})
	# KingSlayer (reliquia): siempre hay un élite en la sala (paga como un común).
	if index == 0 and _kingslayer_in_team() and not _pending.any(func(p: Dictionary) -> bool: return p["elite"]):
		if not _pending.is_empty():
			_pending[0]["elite"] = true
			_pending[0]["extra"] = true
	_pending.shuffle()
	_timer = 0.0
	_wave_types.clear()
	for spec: Dictionary in _pending:
		if not _wave_types.has(spec["id"]):
			_wave_types.append(spec["id"])
	if index == 0 and waves.first_wave_waits and template != null and not template.posts().is_empty():
		_place_on_posts()
	elif index == 0 and waves.first_wave_waits:
		_place_camps()
	elif waves.first_wave_waits:
		for spec: Dictionary in _pending:
			spec["edge"] = true
		_announce("¡Refuerzos!", Color(1.0, 0.6, 0.35))
	wave_started.emit(index, waves.waves.size())
	Net.room.share(self, &"_show_wave", [index])
	_announce("Oleada %d de %d" % [index + 1, waves.waves.size()], Color.WHITE)


func _announce(text: String, color: Color) -> void:
	Net.room.order(self, &"_note", [text, color, _players_center() + Vector3.UP * 4.0])


func _note(text: String, color: Color, at: Vector3) -> void:
	Events.floating_text_requested.emit(at, text, color)


func _wave_over(index: int) -> void:
	Events.wave_cleared.emit(index)
	if Net.is_client and index + 1 >= waves.waves.size():
		state = Phase.CLEARED


## Para el cartel de arriba de las otras compus.
func _show_wave(index: int) -> void:
	if Net.is_client:
		wave_index = index


func _sync_time(left: float) -> void:
	if Net.is_client:
		time_left = left


func _spawn(spec: Dictionary) -> void:
	var enemy: Enemy = load("res://scenes/enemies/%s.tscn" % spec["id"]).instantiate()
	enemy.waiting = spec.get("waiting", false)
	enemy.arrives_walking = spec.get("edge", false)
	enemy.alert_radius = waves.alert_radius
	enemy.group_alert_radius = waves.group_alert_radius
	if enemy.waiting:
		enemy.alerted.connect(_on_first_alert)
	if spec.get("sleep", false):
		enemy.asleep = true
	if spec["elite"]:
		enemy.make_elite(Balance.difficulty.elite_affixes[RunState.difficulty], rng)
		if not _bounty_given and _croco_in_team():
			_bounty_given = true
			enemy.has_bounty = true
	if spec.has("position"):
		enemy.position = spec["position"]
		enemy.facing = spec.get("facing", Vector3.BACK)
	elif spec.get("edge", false):
		enemy.position = RoomGround.nearest(self, _edge_position(), 0.8)
	else:
		enemy.position = _pick_position()
	# Más enemigos que la base (más jugadores, más dificultad o escenario avanzado) = cada uno
	# suelta oro con menos chance: el oro por jugador queda como en el GDD.
	enemy.gold_chance = Balance.economy.common_drop_chance * gold_factor 			/ maxf(count_multiplier * Scaling.current_count_multiplier(), 1.0)
	# Los élites extra (dificultad o Desafío) pagan como un común: si no, se llenaba de oro.
	enemy.elite_gold = not spec.get("extra", false)
	get_parent().add_child(enemy)
	if not enemy.waiting:
		Fx.ring_burst(get_parent(), enemy.position, 1.2, Color(0.6, 0.55, 0.65), 0.3)


func _kingslayer_in_team() -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerCharacter
		if player != null and player.slot != null and RunState.has_special(player.slot.index, &"kingslayer"):
			return true
	return false


# --- Salas estilo Hades ---

## Reparte la primera tanda en puestos (grupos de a 3, separados) y los pone ya, esperando.
func _place_camps() -> void:
	var count: int = _pending.size()
	var camps: int = clampi(ceili(count / float(maxi(waves.per_camp, 1))), 1, 5)
	var centers: Array[Vector3] = []
	for c: int in camps:
		var best := Vector3.ZERO
		var best_score: float = -1.0
		for attempt: int in 24:
			var candidate: Vector3 = _pick_position()
			var nearest: float = INF
			for other: Vector3 in centers:
				nearest = minf(nearest, candidate.distance_to(other))
			var in_view: bool = _players_center().distance_to(candidate) <= waves.camp_max_distance
			if nearest >= waves.camp_spacing and in_view:
				best = candidate
				break
			if in_view and nearest > best_score:
				best_score = nearest
				best = candidate
		centers.append(best)
	for i: int in count:
		var spec: Dictionary = _pending[i]
		var center: Vector3 = centers[i % camps]
		var angle: float = rng.randf() * TAU
		var spot: Vector3 = center + Vector3(cos(angle), 0.0, sin(angle)) * rng.randf_range(1.2, 2.4)
		if not _is_free(spot):
			spot = _free_spot_near(center, 1.8)
		spec["position"] = spot
		spec["waiting"] = true
		# Mirando hacia el centro del puesto (acampando) o hacia la entrada (de guardia).
		var to_center := Vector3(center.x - spot.x, 0.0, center.z - spot.z)
		spec["facing"] = to_center.normalized() if i % 2 == 0 and to_center.length_squared() > 0.01 else Vector3.BACK
	for spec: Dictionary in _pending:
		_spawn(spec)
	_pending.clear()


## El primero que se despierta pone en marcha el reloj para el resto (y lo que pasa en la sala,
## como la torre que se cae).
func _on_first_alert() -> void:
	if _alert_all_left < 0.0:
		_alert_all_left = waves.alert_all_after if waves.alert_all_after > 0.0 else 0.0
		if template != null:
			for feature: RoomEventFeature in template.room_events():
				Net.room.order(feature, &"on_first_alert")


## Sala hecha a mano: cada grupo va a su puesto. Los de distancia prefieren los puestos altos
## (perch) y los Gronks los de dormir (sleep).
func _place_on_posts() -> void:
	var posts: Array[RoomPost] = template.posts()
	var left: Array = _pending.duplicate()
	_pending.clear()
	var assigned: Array[Array] = []
	for post: RoomPost in posts:
		assigned.append([])
	# Primero los que tienen preferencia.
	for i: int in posts.size():
		var post: RoomPost = posts[i]
		if post.prefer == &"any":
			continue
		for spec: Variant in left.duplicate():
			if assigned[i].size() >= post.size:
				break
			if _matches(spec["id"], post.prefer):
				assigned[i].append(spec)
				left.erase(spec)
	# Después el resto, llenando los puestos en orden (si sobran, vuelven a empezar).
	var round: int = 0
	while not left.is_empty() and round < 6:
		for i: int in posts.size():
			if left.is_empty():
				break
			if assigned[i].size() < posts[i].size + round:
				assigned[i].append(left.pop_front())
		round += 1
	for i: int in posts.size():
		var post: RoomPost = posts[i]
		var group: Array = assigned[i]
		for k: int in group.size():
			var spec: Dictionary = group[k]
			var angle: float = TAU * k / maxf(group.size(), 1.0) + rng.randf_range(-0.3, 0.3)
			var spot: Vector3 = post.global_position + Vector3(cos(angle), 0.0, sin(angle)) \
					* (0.0 if group.size() == 1 else post.spread)
			if not _is_free(spot):
				spot = _free_spot_near(post.global_position, post.spread)
			spec["position"] = spot
			var face: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(-post.facing_deg))
			if post.kind == &"camp":
				var to_center := Vector3(post.global_position.x - spot.x, 0.0, post.global_position.z - spot.z)
				if to_center.length_squared() > 0.01:
					face = to_center.normalized()
			spec["facing"] = face
			if post.kind == &"fight":
				spec["waiting"] = false
			else:
				spec["waiting"] = true
				spec["sleep"] = post.kind == &"sleep"
			_spawn(spec)


static func _matches(id: StringName, prefer: StringName) -> bool:
	match prefer:
		&"ranged":
			return id in [&"hondero_cegado", &"tirador_agucci"]
		&"gronk":
			return id == &"gronk"
		&"support":
			return id == &"chaman_sombra"
		&"melee":
			return not (id in [&"hondero_cegado", &"tirador_agucci", &"gronk", &"chaman_sombra"])
	return true


## El ruido de la pelea despierta a los que duermen cerca (los Gronks del Abrevadero).
## Al irse de la sala deja de escuchar los golpes (el laberinto y otros desafíos vienen después).
func _exit_tree() -> void:
	if Events.hit_landed.is_connected(_on_noise):
		Events.hit_landed.disconnect(_on_noise)


func _on_noise(_info: DamageInfo, target: Node3D) -> void:
	if Net.is_client or not is_inside_tree() or not is_instance_valid(target):
		return
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy != null and enemy.asleep and enemy.global_position.distance_to(target.global_position) <= SLEEP_NOISE_RADIUS \
				and rng.randf() < SLEEP_WAKE_CHANCE:
			enemy.wake_up()
			enemy.alert()


## Árbol vigía: grita y llegan refuerzos por las entradas de la sala.
func _on_alarm() -> void:
	if Net.is_client:
		return
	# En el aguante no hay oleadas de donde sacar los tipos: vienen cegados.
	var types: Array[StringName] = [&"talinorteano_cegado"]
	if not _wave_types.is_empty():
		types = _wave_types
	for i: int in ALARM_REINFORCEMENTS:
		_pending.append({"id": types[rng.randi_range(0, types.size() - 1)], "elite": false, "edge": true, "extra": true})
	_announce("¡Refuerzos!", Color(1.0, 0.6, 0.35))


## Refuerzos: entran por las entradas de la sala hecha a mano, o por un borde (arriba o los
## costados), lejos de los jugadores.
func _edge_position() -> Vector3:
	if template != null and not template.arrival_spots().is_empty():
		var best_spot := Vector3.ZERO
		var best_far: float = -1.0
		for spot: Vector3 in template.arrival_spots():
			var near: float = INF
			for node: Node in get_tree().get_nodes_in_group(&"players"):
				near = minf(near, spot.distance_to((node as Node3D).global_position))
			# Un poco al azar para que no salgan todos del mismo lugar.
			near += rng.randf_range(0.0, 6.0)
			if near > best_far:
				best_far = near
				best_spot = spot
		return best_spot
	var half: Vector2 = waves.spawn_area * 0.5
	var best := Vector3.ZERO
	var best_distance: float = -1.0
	for attempt: int in 10:
		var side: int = rng.randi_range(0, 2)
		var local := Vector3.ZERO
		match side:
			0: local = Vector3(rng.randf_range(-half.x, half.x) * 0.8, 0.0, -half.y)
			1: local = Vector3(-half.x, 0.0, rng.randf_range(-half.y, half.y * 0.3))
			2: local = Vector3(half.x, 0.0, rng.randf_range(-half.y, half.y * 0.3))
		var candidate: Vector3 = global_position + local
		if _is_blocked(candidate):
			continue
		var nearest: float = INF
		for node: Node in get_tree().get_nodes_in_group(&"players"):
			nearest = minf(nearest, candidate.distance_to((node as Node3D).global_position))
		if nearest > best_distance:
			best_distance = nearest
			best = candidate
	return best if best_distance >= 0.0 else _pick_position()


func _croco_in_team() -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerCharacter
		if player != null and player.kit is CrocoKit:
			return true
	return false


func _all_players_down() -> bool:
	var players: Array[Node] = get_tree().get_nodes_in_group(&"players")
	if players.is_empty():
		return false
	for node: Node in players:
		var player := node as PlayerCharacter
		if player != null and not player.health.is_dead:
			return false
	return true


func _players_center() -> Vector3:
	var sum := Vector3.ZERO
	var players: Array[Node] = get_tree().get_nodes_in_group(&"players")
	for node: Node in players:
		sum += (node as Node3D).global_position
	return sum / maxf(players.size(), 1)


func _pick_position() -> Vector3:
	var best := Vector3.ZERO
	var best_distance: float = -1.0
	for attempt: int in 16:
		var candidate := global_position + Vector3(
				rng.randf_range(-0.5, 0.5) * waves.spawn_area.x, 0.0,
				rng.randf_range(-0.5, 0.5) * waves.spawn_area.y)
		if _is_blocked(candidate):
			continue
		var nearest: float = INF
		for node: Node in get_tree().get_nodes_in_group(&"players"):
			var p := node as Node3D
			nearest = minf(nearest, Vector2(candidate.x - p.global_position.x,
					candidate.z - p.global_position.z).length())
		if nearest >= waves.min_spawn_distance:
			return candidate
		if nearest > best_distance:
			best_distance = nearest
			best = candidate
	return best


## ¿Hay una roca o pared ahí? (para no hacer aparecer enemigos adentro).
## Lugar donde puede pararse un enemigo: sin roca ni pared, y fuera del agua honda y del vacío.
func _is_free(point: Vector3) -> bool:
	if _is_blocked(point):
		return false
	if template != null:
		for zone: RoomZone in template.find_children("*", "RoomZone", true, false):
			if zone.kind in [&"void", &"water"] and zone.contains(point):
				return false
	return true


## El lugar libre más cercano alrededor de `center`, en anillos cada vez más grandes.
func _free_spot_near(center: Vector3, start: float) -> Vector3:
	var radius: float = maxf(start, 1.0)
	for ring: int in 8:
		var offset: float = rng.randf() * TAU
		for k: int in 12:
			var angle: float = offset + TAU * k / 12.0
			var spot: Vector3 = center + Vector3(cos(angle), 0.0, sin(angle)) * radius
			if _is_free(spot):
				return spot
		radius += 1.5
	return _pick_position()


func _is_blocked(point: Vector3) -> bool:
	if not is_inside_tree():
		return false
	var sphere := SphereShape3D.new()
	sphere.radius = 0.9
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, point + Vector3.UP * 0.9)
	query.collision_mask = 1 | 512
	return not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Corta la pelea: no vienen más oleadas y los enemigos que quedan se van corriendo.
## (Eventos que terminan antes, como la Colonia de presos cuando se acaba el tiempo.)
func stop_and_scatter() -> void:
	_pending.clear()
	state = Phase.CLEARED
	set_physics_process(false)
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy != null and enemy.is_targetable():
			enemy.wake_and_flee()
	Events.room_cleared.emit()
