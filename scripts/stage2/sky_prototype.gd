class_name SkyPrototype
extends "res://scripts/rooms/test_room.gd"
## Prototipo del Stage 2 (2026-12-30, docs/propuesta_stage2.md): dos plataformas en la ciudad flotante. Al
## limpiar una se va a la otra en nave (izquierda) o por un puente de luz (derecha), sin pantalla de carga.
##
## En la nave, los jugadores se quedan quietos y se mueve el mundo: la plataforma vieja se va para el sur, la
## ciudad corre abajo y la nueva se acerca. Así no hay nada nuevo que sincronizar online. La nueva se arma de a
## pedacitos durante el viaje.
## Se arranca con scenes/visual_tests/stage2_start.tscn.

enum Stage { FIGHT, CHOOSE, BOARDING, FLYING, CROSSING, ENDED }
enum Way { SHIP, BRIDGE }

const NET_METHODS: Array[StringName] = [&"_choose", &"_cleared", &"_boats_in", &"_gust", &"_peer_built",
		&"_approach", &"_let_go"]
const CONFIG: SkyPrototypeConfig = preload("res://data/stage2/prototype.tres")
const JoinScreen := preload("res://scripts/ui/join_screen.gd")
## Cuando la plataforma nueva está a esta distancia, ya puede asomar en pantalla.
const VIEW_AHEAD := 34.0
## Desde acá la vieja no se ve más.
const VIEW_BEHIND := 45.0
const HOP_HEIGHT := 2.2
## Mientras se arma, la plataforma espera escondida acá abajo.
const HIDDEN := Vector3(0, -160, 0)
const RISE_TIME := 1.3

var config: SkyPrototypeConfig = CONFIG
var stage: Stage = Stage.FIGHT
## Cuántas plataformas pasaron.
var index: int = 0
var platform: SkyPlatform
var city: SkyCity
var wind: SkyWind
var void_zone: SkyVoid
## Lo que se midió del último viaje: segundos, peor cuadro (ms) y cuánto se esperó de más.
var last_trip: Dictionary = {}

var _way: Way = Way.SHIP
var _next: SkyPlatform
var _target: Vector3
var _template: RoomTemplate
var _ship: SkyShip
var _bridge: SkyBridge
## Por el puente, la plataforma de antes sigue ahí hasta que cruzan todos.
var _old: SkyPlatform
var _exits: Array[SkyExit] = []
var _elapsed: float = 0.0
## Ya están todos listos: la plataforma nueva se acerca, y falta esto para llegar.
var _approaching: bool = false
var _left: float = INF
var _built_by: Dictionary[int, bool] = {}
var _hop_from: Dictionary[PlayerCharacter, Vector3] = {}
var _wind_left: float = 0.0
var _worst_frame: float = 0.0
var _last_tick: int = 0
var _logs_were_on: bool = true


func _ready() -> void:
	for extra: String in ["Ground", "Walls", "Rocks", "EnemySpawner"]:
		var node: Node = get_node_or_null(extra)
		if node != null:
			remove_child(node)
			node.queue_free()
	vase_spots = PackedVector3Array()
	chest_spots = PackedVector3Array()
	add_to_group(&"room_title")
	JoinScreen.game_scene = JoinScreen.GAME_SCENE
	# Es una prueba: no va al registro de partidas ni da oro.
	_logs_were_on = RunState.run_log.save_enabled
	RunState.run_log.save_enabled = false
	Net.player_gone.connect(_on_player_gone)
	Net.room.enter()
	_set_light()
	super._ready()
	RunState.no_gold = true
	Prewarm.enemies(self)
	var actors := ComicActors.new()
	actors.style = ComicRoomLook.STYLE
	add_child(actors)
	actors.set_active(true)
	($Occlusion as Node).set_process(false)
	city = SkyCity.new()
	add_child(city)
	city.setup(config)
	platform = _make_platform(0)
	platform.build_now()
	platform.position = Vector3.ZERO
	for player: PlayerCharacter in players:
		player.global_position = Vector3(-2.4 + 1.6 * player.slot.index, 0, 8.0)
		player.reset_physics_interpolation()
	_camera.snap_to_targets()
	city.center_on(0.0)
	var keys := SkyKeys.new()
	keys.game = self
	add_child(keys)
	_start_fight()
	Sound.music("birig_bamba")
	Net.room.ready_now()


func _exit_tree() -> void:
	RunState.run_log.save_enabled = _logs_were_on
	RunState.no_gold = false


func room_title() -> String:
	return "Ciudades Flotantes (prueba) · Plataforma %d de %d" % [index + 1, config.trips + 1]


func _set_light() -> void:
	var look: Environment = ComicRoomLook.STYLE.environment.duplicate()
	look.background_mode = Environment.BG_COLOR
	look.background_color = config.haze_color
	look.fog_enabled = false
	_environment.environment = look
	var sun: DirectionalLight3D = $Sun
	sun.light_color = ComicRoomLook.STYLE.sun_color
	sun.light_energy = ComicRoomLook.STYLE.sun_energy


# --- Plataformas y pelea ---

func _make_platform(number: int) -> SkyPlatform:
	var made := SkyPlatform.new()
	made.name = "Platform%d" % number
	made.setup(number, config, hash([RunState.seed_value, number]))
	made.position = HIDDEN
	add_child(made)
	return made


func _start_fight() -> void:
	stage = Stage.FIGHT
	RunState.room_index = index
	if _template != null:
		_template.queue_free()
	_template = RoomTemplate.new()
	_template.name = "Template%d" % index
	add_child(_template)
	var spots := Node3D.new()
	spots.name = "Posts"
	_template.add_child(spots)
	for data: Array in platform.posts():
		var post := RoomPost.new()
		post.size = data[1]
		post.kind = data[2]
		spots.add_child(post)
		post.global_position = platform.position + data[0]
	var arrivals := Node3D.new()
	arrivals.name = "Arrivals"
	_template.add_child(arrivals)
	for at: Vector3 in platform.boat_spots():
		var marker := Marker3D.new()
		arrivals.add_child(marker)
		marker.global_position = platform.position + at
	_new_void(_template, _floors_now())
	($Occlusion as OcclusionHelper).set_parts(platform.make_parts())
	($Occlusion as Node).set_process(true)
	if director != null:
		director.queue_free()
	director = CombatDirector.new()
	director.name = "CombatDirector%d" % index
	director.waves = config.waves_for(index)
	director.template = _template
	director.position = platform.position
	director.wave_started.connect(_on_wave_started)
	director.room_cleared.connect(func() -> void: Net.room.order(self, &"_cleared"))
	director.room_failed.connect(_on_everyone_down)
	add_child(director)
	if Net.online:
		# Que en todas las compus ya haya llegado la nave antes de anunciar la oleada.
		director._timer = 0.5
	wind = null
	if platform.kind == 1:
		wind = SkyWind.new()
		# Las banderas se van con la plataforma.
		platform.add_child(wind)
		wind.setup(config)
		_wind_left = config.wind_first_after


func _new_void(parent: Node, floors: Array[Rect2]) -> void:
	if is_instance_valid(void_zone):
		# Afuera del árbol ya mismo: al que estaba cayendo lo devuelve al irse.
		void_zone.get_parent().remove_child(void_zone)
		void_zone.queue_free()
	void_zone = SkyVoid.new()
	void_zone.floors = floors
	void_zone.blocks = platform.world_blocks()
	parent.add_child(void_zone)


func _floors_now() -> Array[Rect2]:
	var floors: Array[Rect2] = platform.world_floors()
	if _ship != null:
		floors.append(_ship.world_deck())
	if _old != null:
		floors.append_array(_old.world_floors())
		floors.append(_bridge.world_floor())
	return floors


## Los refuerzos esperan a que atraquen las lanchas.
func _on_wave_started(wave: int, _total: int) -> void:
	if wave == 0:
		return
	director._timer = config.boat_seconds
	Net.room.order(self, &"_boats_in")


func _boats_in() -> void:
	platform.bring_boats()
	void_zone.floors.append_array(platform.world_boats())


## En la prueba nadie pierde: se levantan solos y la pelea sigue.
func _on_everyone_down() -> void:
	director.state = CombatDirector.Phase.FIGHTING if director.wave_index >= 0 else CombatDirector.Phase.WAITING


func _cleared() -> void:
	if wind != null:
		wind.stop()
	if index >= config.trips:
		stage = Stage.ENDED
		Events.floating_text_requested.emit(_players_middle() + Vector3.UP * 4.0, "¡Hasta acá llega la prueba! (N: de nuevo)", Color.WHITE)
		return
	stage = Stage.CHOOSE
	var ship: SkyShip = platform.ship
	ship.arrive(platform.ship_spot()).tween_callback(func() -> void:
		if stage == Stage.CHOOSE:
			_add_exit(Way.SHIP, SkyPlatform.SHIP_X, RoomKind.Reward.ITEM, "Nave", "Subir"))
	_add_exit(Way.BRIDGE, SkyPlatform.BRIDGE_X, RoomKind.Reward.GOLD, "Puente de luz", "Cruzar")
	Sound.play("door", -4.0)


func _add_exit(way: Way, x: float, reward: int, title: String, prompt: String) -> void:
	var sign := SkyExit.new()
	sign.position = platform.position + Vector3(x, 0, platform.north() + 1.0)
	add_child(sign)
	sign.setup(way, reward, title, prompt)
	sign.chosen.connect(func(which: int) -> void: Net.room.do(self, &"_choose", [which]))
	_exits.append(sign)


# --- El viaje ---

## Alguien eligió: van todos. Devuelve false si ya no se puede (NetRoom no lo avisa).
func _choose(way: int) -> bool:
	if stage != Stage.CHOOSE:
		return false
	_way = way as Way
	for exit: SkyExit in _exits:
		exit.queue_free()
	_exits.clear()
	_elapsed = 0.0
	_approaching = false
	_left = INF
	_built_by.clear()
	_worst_frame = 0.0
	_last_tick = 0
	($Occlusion as OcclusionHelper).set_parts([] as Array[OccluderPart])
	($Occlusion as Node).set_process(false)
	_drop_behind()
	_next = _make_platform(index + 1)
	if _way == Way.SHIP:
		_board()
	else:
		_start_bridge()
	Sound.play("door", 0.0, 0.0)
	return true


func _board() -> void:
	stage = Stage.BOARDING
	_ship = platform.ship
	_ship.reparent(self)
	_ship.position = platform.position + platform.ship_spot()
	_target = _ship.position + Vector3(-SkyPlatform.SHIP_X, 0, -SkyShip.DECK.y * 0.5 - _next.south())
	_new_void(self, [_ship.world_deck()])
	void_zone.set_physics_process(false)
	_hop_from.clear()
	for player: PlayerCharacter in players:
		_hop_from[player] = player.global_position
		if not player.is_remote():
			player.end_action()
			player.menu_locked = true


## El saltito a la cubierta, desde donde estén.
func _hop(delta: float) -> void:
	_elapsed += delta
	var part: float = clampf(_elapsed / config.boarding_seconds, 0.0, 1.0)
	for player: Variant in _hop_from:
		if not is_instance_valid(player):
			continue
		var body := player as PlayerCharacter
		body.visual.position.y = 4.0 * HOP_HEIGHT * part * (1.0 - part)
		if not body.is_remote():
			var at: Vector3 = _hop_from[body].lerp(_ship.spot(body.slot.index), part)
			body.global_position = Vector3(at.x, body.global_position.y, at.z)
			body.menu_locked = part < 1.0
	if part >= 1.0:
		_hop_from.clear()
		_elapsed = 0.0
		stage = Stage.FLYING
		void_zone.set_physics_process(true)


func _start_bridge() -> void:
	stage = Stage.CROSSING
	_bridge = platform.bridge
	_bridge.reparent(self)
	_bridge.position = platform.position + Vector3(SkyPlatform.BRIDGE_X, 0, platform.north())
	_bridge.visible = true
	platform.open_gate(SkyPlatform.BRIDGE_X, -1)
	platform.ship.leave()
	_target = platform.position + Vector3(0, 0, platform.north() - _bridge.length - _next.south())


func _process(delta: float) -> void:
	if stage != Stage.FLYING and stage != Stage.CROSSING:
		return
	# El peor cuadro, con el reloj de verdad.
	var now: int = Time.get_ticks_usec()
	if _last_tick > 0:
		_worst_frame = maxf(_worst_frame, (now - _last_tick) / 1000.0)
	_last_tick = now
	_elapsed += delta
	_build_a_bit()
	if _approaching:
		_left = maxf(_left - delta, 0.0)
	if stage == Stage.FLYING:
		_fly(delta)
	else:
		_grow_bridge()


## Arma la plataforma que viene, sin pasarse de unas milésimas por cuadro.
func _build_a_bit() -> void:
	if _next.is_built():
		return
	var limit: int = Time.get_ticks_usec() + int(config.build_budget_ms * 1000.0)
	while Time.get_ticks_usec() < limit:
		if _next.build_step():
			_peer_built(Net.my_index if Net.online else 0)
			Net.room.share(self, &"_peer_built", [Net.my_index])
			return


func _peer_built(who: int) -> void:
	_built_by[who] = true


func _everyone_built() -> bool:
	if not Net.online:
		return _next.is_built()
	for member: int in Net.members:
		if not _built_by.has(member):
			return false
	return true


## El que creó la partida da la orden de acercarse, cuando todos la tienen armada.
func _check_ready(earliest: float, left: float) -> void:
	if _approaching or Net.is_client or _elapsed < earliest:
		return
	if _everyone_built() or _elapsed > earliest + config.max_extra_wait:
		Net.room.order(self, &"_approach", [left])


func _approach(left: float) -> void:
	if _next == null or _approaching:
		return
	_next.build_now()
	_approaching = true
	_left = left
	_next.position = _next_position()


## Dónde va la plataforma nueva según lo que falta.
func _next_position() -> Vector3:
	if _way == Way.SHIP:
		return _target + Vector3(0, 0, -config.remaining(_left))
	var part: float = 1.0 - clampf(_left / RISE_TIME, 0.0, 1.0)
	return _target + Vector3(0, -30.0 * pow(1.0 - part, 3.0), 0)


func _fly(delta: float) -> void:
	var cover: float = config.seconds_to_cover(VIEW_AHEAD)
	_check_ready(config.trip_seconds - cover, cover)
	var step: float = config.speed_at(_elapsed, _left) * delta
	city.fly(step)
	if is_instance_valid(platform):
		platform.position.z += step
		_carry_leftovers(step)
		if platform.position.z + platform.north() - _ship.position.z > VIEW_BEHIND:
			platform.queue_free()
	if _approaching:
		_next.position = _next_position()
		if _left <= 0.0:
			_land()


## Torretas y señuelos que quedaron en la plataforma vieja se van con ella. Stewie viaja con el grupo.
func _carry_leftovers(step: float) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemy_targets"):
		var body := node as Node3D
		if body == null or body is PlayerCharacter or _ship.world_deck().has_point(Vector2(body.global_position.x, body.global_position.z)):
			continue
		if body is SpiritTurtle:
			body.global_position = _ship.position + Vector3(0, 0, 2.0)
			body.reset_physics_interpolation()
			continue
		body.global_position.z += step
		if body.global_position.z - _ship.position.z > VIEW_BEHIND:
			body.queue_free()


func _land() -> void:
	if is_instance_valid(platform):
		platform.queue_free()
	_ship.open(-1)
	_next.open_gate(SkyPlatform.SHIP_X, 1)
	_finish_trip()


func _grow_bridge() -> void:
	_check_ready(config.bridge_seconds * 0.35, RISE_TIME)
	if _approaching:
		_next.position = _next_position()
	# Las últimas tablas, recién cuando la plataforma está en su lugar.
	var part: float = minf(_elapsed / config.bridge_seconds, 1.0 if _approaching and _left <= 0.0 else 0.7)
	if _bridge.show_part(part):
		void_zone.floors = platform.world_floors()
		void_zone.floors.append(_bridge.world_floor())
	if part >= 1.0:
		_bridge.open_end()
		_next.open_gate(SkyPlatform.BRIDGE_X, 1)
		_old = platform
		_finish_trip()


## Llegaron: desde acá, la plataforma nueva es la de la pelea.
func _finish_trip() -> void:
	last_trip = {"way": "nave" if _way == Way.SHIP else "puente", "seconds": _elapsed, "worst_ms": _worst_frame}
	platform = _next
	_next = null
	index += 1
	Sound.play("door", -4.0)
	_start_fight()


## Ya están todos en la plataforma nueva: lo de atrás se va.
func _let_go() -> void:
	if stage != Stage.FIGHT or (_ship == null and _old == null):
		return
	platform.close_gate(SkyPlatform.SHIP_X if _ship != null else SkyPlatform.BRIDGE_X, 1)
	_drop_behind()
	city.center_on(platform.position.z)
	void_zone.floors = platform.world_floors()


func _drop_behind() -> void:
	if _ship != null:
		_ship.leave()
		_ship = null
	if _old != null:
		_old.queue_free()
		_old = null
		_bridge.fade_out()
		_bridge = null


# --- Cada cuadro de física ---

## Acá no va la red de seguridad de las salas (paredes): afuera está el vacío.
func _physics_process(delta: float) -> void:
	if stage == Stage.BOARDING:
		_hop(delta)
		return
	if Net.is_client:
		return
	if stage == Stage.FIGHT and (_ship != null or _old != null) and _everyone_past(platform.position.z + platform.south() - 1.2):
		Net.room.order(self, &"_let_go")
	if stage == Stage.FIGHT and wind != null:
		_wind_left -= delta
		if _wind_left <= 0.0:
			gust()


func gust() -> void:
	if wind == null:
		return
	_wind_left = config.wind_pause + config.wind_warning + config.wind_seconds
	Net.room.order(self, &"_gust", [1 if randf() < 0.5 else -1])


func _gust(side: int) -> void:
	if wind != null and stage == Stage.FIGHT:
		wind.blow(side)


func _everyone_past(z: float) -> bool:
	for player: Variant in players:
		if is_instance_valid(player) and not (player as PlayerCharacter).health.is_dead and (player as PlayerCharacter).global_position.z > z:
			return false
	return true


func _players_middle() -> Vector3:
	var sum := Vector3.ZERO
	for player: PlayerCharacter in players:
		sum += player.global_position
	return sum / maxf(players.size(), 1.0)
