class_name FreightShip
extends Node3D
## La nave de fletes (2026-12-31, pedido del grupo): cuando cae el Gronk Gigante, Yole Sajor viene a buscarlos.
## Se oye el motor, crece la sombra en el piso, entra volando desde un costado, frena, gira los motores para
## abajo y aterriza de un porrazo. Los jugadores suben a la caja y se van volando a Birig Bamba.
## La misma nave, quieta y vacía, es la que espera en Birig Bamba (park()).
##
## Online cada compu mueve la suya: el anfitrión dice dónde aterriza y cuándo suben (stage_run.gd).

signal landed
signal gone
signal used(by: PlayerCharacter)

enum Flight { PARKED, ARRIVING, LANDED, BOARDING, LEAVING, GONE }

const HULL: PackedScene = preload("res://assets/models/props/nave.glb")
const ENGINES: Array[PackedScene] = [preload("res://assets/models/props/nave_motor_a.glb"),
		preload("res://assets/models/props/nave_motor_b.glb")]
const YOLE_SCENE: PackedScene = preload("res://scenes/hub/yole_sajor.tscn")
## Dónde va cada motor y qué radio tiene (para el fuego).
const ENGINE_SPOTS: Array[Vector3] = [Vector3(-2.45, 1.05, -1.45), Vector3(2.4, 1.05, -1.45)]
const ENGINE_SIZES: Array[Vector2] = [Vector2(0.46, 0.95), Vector2(0.38, 0.8)]
const YOLE_SPOT := Vector3(0, 0.56, 0.9)
## Lugares en la caja, uno por jugador.
const SEATS: Array[Vector3] = [Vector3(0.52, 0.78, -0.25), Vector3(-0.52, 0.78, -0.25),
		Vector3(0.52, 0.78, -1.35), Vector3(-0.52, 0.78, -1.35)]
## Lo que ocupa apoyada (medio ancho y medio largo), con lugar para no quedar pegado.
const FOOTPRINT := Vector2(3.2, 3.9)
const FLAME := Color(0.4, 0.75, 1.0)
## Apaga la chapa: con la luz del juego quedaba casi blanca.
const TINT := Color(0.56, 0.6, 0.68)
const DUST := Color(0.72, 0.62, 0.5, 0.4)
## La trompa mira hacia la derecha y un poco hacia la cámara.
const LANDED_YAW := PI * 0.5 - 0.28

const FLY_TIME := 2.3
const DESCENT_TIME := 1.5
const HOVER_HEIGHT := 3.8
const HOP_TIME := 0.5
const HOP_GAP := 0.16
const LEAVE_TIME := 2.6
const TALK_EVERY := 8.0

var state: Flight = Flight.PARKED
var _time: float = 0.0
var _spot: Vector3
var _players: Array[PlayerCharacter] = []
var _hop_from: Array[Vector3] = []
var _body: Node3D
var _pivots: Array[Node3D] = []
var _flames: Array[Node3D] = []
var _power: float = 0.0
var _yole: YoleSajor
var _shadow: MeshInstance3D
var _dust: CPUParticles3D
var _solid: StaticBody3D
var _prompt: HubInteractable
var _talk_timer: float = 0.0


## Quieta en el piso, con los motores apagados y sin nadie al volante (Birig Bamba).
func park() -> void:
	_build(false)
	_aim_engines(1.0)
	_set_solid(true)


## Viene a buscar a los jugadores y aterriza en `spot`.
func arrive(spot: Vector3, players: Array[PlayerCharacter]) -> void:
	_spot = Vector3(spot.x, 0.0, spot.z)
	_players = players
	_build(true)
	_build_shadow()
	_build_dust()
	state = Flight.ARRIVING
	_fly_in(0.0)
	reset_physics_interpolation()
	Sound.play("ship_arrive", 0.0, 0.0)


func total_arrival_time() -> float:
	return FLY_TIME + DESCENT_TIME


## Suben todos y despega. Si todavía no había aterrizado (online, con demora), aterriza de una.
func take_aboard() -> void:
	if state == Flight.ARRIVING:
		_touch_down()
	if state != Flight.LANDED:
		return
	state = Flight.BOARDING
	_time = 0.0
	_prompt.busy = true
	_set_solid(false)
	_hop_from.clear()
	for player: PlayerCharacter in _players:
		if not is_instance_valid(player):
			_hop_from.append(Vector3.ZERO)
			continue
		_hop_from.append(player.global_position)
		player.menu_locked = true
		player.velocity = Vector3.ZERO
		player.set_physics_process(false)
		player.collision_layer = 0
	_say("yole_nave_sube")
	_yole.rotation.y = PI
	_yole.idle()


func _physics_process(delta: float) -> void:
	if state == Flight.PARKED or state == Flight.GONE:
		return
	_time += delta
	match state:
		Flight.ARRIVING:
			_fly_in(_time)
			_make_room(delta)
			if _time >= total_arrival_time():
				_touch_down()
		Flight.LANDED:
			# Tose un poco mientras espera.
			_power = move_toward(_power, 0.12 + 0.06 * sin(_time * 9.0), delta * 2.0)
			_body.position.y = _bounce(_time)
			_body.rotation.z = 0.006 * sin(_time * 23.0)
			_talk_timer -= delta
			if _talk_timer <= 0.0:
				_talk_timer = TALK_EVERY
				_yole.talk()
				_say("yole_nave_espera")
		Flight.BOARDING:
			_power = move_toward(_power, 0.75, delta * 0.7)
			_body.rotation.z = 0.012 * sin(_time * 31.0) * _power
			if _hop_aboard(_time):
				state = Flight.LEAVING
				_time = 0.0
				_dust.emitting = true
				Sound.play("ship_leave", 0.0, 0.0)
		Flight.LEAVING:
			_fly_out(_time)
			_hop_aboard(INF)
			if _time >= LEAVE_TIME:
				state = Flight.GONE
				gone.emit()
	_update_engines()


# --- Volar ---

func _fly_in(time: float) -> void:
	var t: float = clampf(time / FLY_TIME, 0.0, 1.0)
	var eased: float = 1.0 - pow(1.0 - t, 2.2)
	var from: Vector3 = _spot + Vector3(-30.0, 7.0, -3.0)
	var bend: Vector3 = _spot + Vector3(-10.0, 5.5, 3.5)
	var hover: Vector3 = _spot + Vector3.UP * HOVER_HEIGHT
	var at: Vector3 = from.lerp(bend, eased).lerp(bend.lerp(hover, eased), eased)
	var down: float = clampf((time - FLY_TIME) / DESCENT_TIME, 0.0, 1.0)
	# Baja a los tumbos y se deja caer al final.
	at.y = lerpf(at.y, 0.0, down * down * (2.4 - 1.4 * down)) if down > 0.0 else at.y
	var unsteady: float = eased * (1.0 - down)
	at += Vector3(sin(time * 5.1) * 0.22, sin(time * 7.3) * 0.16, cos(time * 4.3) * 0.14) * unsteady
	global_position = at
	var heading: float = lerp_angle(LANDED_YAW + 0.55, LANDED_YAW, smoothstep(0.35, 1.0, eased))
	rotation = Vector3(0.0, heading, 0.0)
	# Se inclina en la curva y levanta la trompa para frenar.
	_body.rotation.x = -0.34 * sin(clampf((t - 0.45) / 0.55, 0.0, 1.0) * PI) - 0.05 * unsteady * sin(time * 6.0)
	_body.rotation.z = 0.38 * (1.0 - eased) + 0.07 * unsteady * sin(time * 4.4)
	_aim_engines(smoothstep(0.55, 1.0, t))
	_power = lerpf(1.0, 0.8, down)
	_place_shadow(clampf(eased * 0.55 + down * 0.45, 0.0, 1.0))
	_dust.emitting = down > 0.2 and down < 1.0


func _touch_down() -> void:
	state = Flight.LANDED
	_time = 0.0
	global_position = _spot
	rotation = Vector3(0.0, LANDED_YAW, 0.0)
	_body.rotation = Vector3.ZERO
	_aim_engines(1.0)
	_place_shadow(1.0)
	_dust.emitting = false
	_make_room(INF)
	_set_solid(true)
	_prompt.busy = false
	Sound.play("ship_land", 0.0, 0.0)
	Events.camera_shake_requested.emit(0.5)
	Fx.ring_burst(get_parent(), _spot, 5.0, Color(DUST, 1.0), 0.5)
	# Yole se da vuelta para hablarles.
	_yole.create_tween().tween_property(_yole, "rotation:y", PI - LANDED_YAW, 0.35)
	_yole.talk()
	_talk_timer = TALK_EVERY
	_say("yole_nave_llega")
	landed.emit()


func _say(key: String) -> void:
	Dialogue.say(key, _yole.global_position + Vector3.UP * 2.3, ShopPanel.GOLD)


## Rebote de los patines al tocar el piso.
func _bounce(time: float) -> float:
	return absf(sin(time * 11.0)) * 0.3 * exp(-time * 5.5)


func _fly_out(time: float) -> void:
	var t: float = clampf(time / LEAVE_TIME, 0.0, 1.0)
	var up: float = smoothstep(0.0, 0.5, t)
	var away: float = pow(clampf((t - 0.28) / 0.72, 0.0, 1.0), 2.3)
	global_position = _spot + Vector3(34.0 * away, 3.2 * up + 3.5 * away, -1.5 * away)
	rotation.y = LANDED_YAW + 0.3 * smoothstep(0.25, 0.8, t)
	_body.position.y = 0.0
	_body.rotation.x = 0.16 * sin(clampf((t - 0.25) / 0.5, 0.0, 1.0) * PI) - 0.25 * away
	_body.rotation.z = -0.22 * sin(t * PI) + 0.03 * sin(time * 9.0)
	_aim_engines(1.0 - smoothstep(0.25, 0.6, t))
	_power = 1.0
	_place_shadow(1.0 - up)
	_dust.emitting = t < 0.3


# --- Los jugadores ---

## Saltan a la caja, de a uno. Devuelve true cuando están todos arriba.
func _hop_aboard(time: float) -> bool:
	var ready: bool = true
	for i: int in _players.size():
		var player: PlayerCharacter = _players[i]
		if not is_instance_valid(player) or not player.is_inside_tree():
			continue
		var t: float = clampf((time - i * HOP_GAP) / HOP_TIME, 0.0, 1.0)
		if t < 1.0:
			ready = false
		var seat: Vector3 = _body.to_global(SEATS[i % SEATS.size()])
		var at: Vector3 = _hop_from[i].lerp(seat, smoothstep(0.0, 1.0, t))
		at.y += sin(t * PI) * 1.7
		player.global_position = at
		var look: Vector3 = _body.global_basis.z
		if t < 1.0 and Vector2(seat.x - at.x, seat.z - at.z).length() > 0.3:
			look = seat - at
		player.aim_direction = Vector3(look.x, 0.0, look.z).normalized()
		player.visual.rotation.y = lerp_angle(player.visual.rotation.y, atan2(-look.x, -look.z), 0.3)
	return ready


## Mientras baja, corre a los que están justo abajo: que nadie quede adentro de la nave.
func _make_room(delta: float) -> void:
	if delta < INF and _time < FLY_TIME:
		return
	for player: PlayerCharacter in _players:
		if not is_instance_valid(player) or player.is_remote():
			continue
		var offset: Vector3 = (player.global_position - _spot).rotated(Vector3.UP, -LANDED_YAW)
		var room := Vector2(FOOTPRINT.x - absf(offset.x), FOOTPRINT.y - absf(offset.z))
		if room.x <= 0.0 or room.y <= 0.0:
			continue
		var push := Vector3.ZERO
		if room.x < room.y:
			push.x = room.x * (1.0 if offset.x >= 0.0 else -1.0)
		else:
			push.z = room.y * (1.0 if offset.z >= 0.0 else -1.0)
		push = push.rotated(Vector3.UP, LANDED_YAW)
		player.global_position += push if delta == INF else push.limit_length(7.0 * delta)


# --- Armado ---

func _build(with_yole: bool) -> void:
	_body = Node3D.new()
	add_child(_body)
	_body.add_child(HULL.instantiate())
	for i: int in ENGINES.size():
		var pivot := Node3D.new()
		pivot.position = ENGINE_SPOTS[i]
		_body.add_child(pivot)
		pivot.add_child(ENGINES[i].instantiate())
		_pivots.append(pivot)
	EnemyModel.paint(_body, TINT)
	_solid = StaticBody3D.new()
	_solid.collision_layer = 512
	_solid.collision_mask = 0
	add_child(_solid)
	_add_shape(Vector3(2.7, 2.2, 6.5), Vector3(0, 1.1, 0.35))
	_add_shape(Vector3(5.6, 1.6, 1.9), Vector3(0, 0.8, -1.45))
	_set_solid(false)
	if not with_yole:
		return
	for i: int in _pivots.size():
		_flames.append(_build_flame(_pivots[i], ENGINE_SIZES[i]))
	_yole = YOLE_SCENE.instantiate()
	_yole.position = YOLE_SPOT
	_yole.rotation.y = PI
	_body.add_child(_yole)
	_prompt = HubInteractable.new()
	add_child(_prompt)
	_prompt.setup("Subir a la nave (E / X)", 5.0, 3.4)
	# El cartel va del lado de la cámara: arriba lo pisaba lo que dice Yole.
	_prompt.place_label(Vector3(0, 0.7, 3.6).rotated(Vector3.UP, -LANDED_YAW))
	_prompt.busy = true
	_prompt.used.connect(func(by: PlayerCharacter) -> void: used.emit(by))


func _add_shape(size: Vector3, at: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	_solid.add_child(shape)


func _set_solid(value: bool) -> void:
	for shape: Node in _solid.get_children():
		(shape as CollisionShape3D).disabled = not value


## 0 = para volar (escape hacia atrás), 1 = para aterrizar (escape hacia el piso).
func _aim_engines(down: float) -> void:
	for pivot: Node3D in _pivots:
		pivot.rotation.x = -PI * 0.5 * down


## Dos conos, el de adentro blanco. `size`: radio y distancia del eje a la boca.
func _build_flame(pivot: Node3D, size: Vector2) -> Node3D:
	var flame := Node3D.new()
	flame.position.z = -size.y
	flame.rotation.x = -PI * 0.5  # el cono apunta para atrás
	pivot.add_child(flame)
	for layer: Array in [[0.62, 1.0, Color(FLAME, 0.5), 1.4], [0.36, 0.62, Color(0.93, 0.98, 1.0, 0.9), 1.6]]:
		var cone := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = size.x * float(layer[0])
		mesh.top_radius = 0.02
		mesh.height = 1.7 * float(layer[1])
		mesh.radial_segments = 12
		cone.mesh = mesh
		cone.position.y = mesh.height * 0.5
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = layer[2]
		material.emission_enabled = true
		material.emission = Color(layer[2], 1.0)
		material.emission_energy_multiplier = layer[3]
		cone.material_override = material
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.add_child(cone)
	return flame


func _update_engines() -> void:
	for i: int in _flames.size():
		var flicker: float = 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.045 + i * 2.0)
		_flames[i].visible = _power > 0.02
		_flames[i].scale = Vector3(0.55 + 0.45 * _power, maxf(_power, 0.02) * flicker, 0.55 + 0.45 * _power)


## La sombra en el piso, que avisa dónde va a caer.
func _build_shadow() -> void:
	_shadow = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	_shadow.mesh = plane
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = Fx.soft_dot()
	material.albedo_color = Color(0.02, 0.03, 0.06, 0.0)
	_shadow.material_override = material
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.top_level = true
	add_child(_shadow)


func _place_shadow(near: float) -> void:
	_shadow.global_position = _spot + Vector3.UP * 0.07
	_shadow.rotation.y = LANDED_YAW
	_shadow.scale = Vector3(lerpf(3.0, 7.0, near), 1.0, lerpf(4.0, 10.0, near))
	(_shadow.material_override as StandardMaterial3D).albedo_color.a = 0.75 * near


func _build_dust() -> void:
	_dust = CPUParticles3D.new()
	_dust.amount = 46
	_dust.lifetime = 0.9
	_dust.emitting = false
	_dust.local_coords = false
	_dust.top_level = true
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_dust.emission_ring_axis = Vector3.UP
	_dust.emission_ring_radius = 2.6
	_dust.emission_ring_inner_radius = 1.6
	_dust.emission_ring_height = 0.1
	_dust.direction = Vector3.UP
	_dust.spread = 20.0
	_dust.initial_velocity_min = 0.6
	_dust.initial_velocity_max = 1.6
	_dust.radial_accel_min = 9.0
	_dust.radial_accel_max = 15.0
	_dust.gravity = Vector3.ZERO
	_dust.damping_min = 2.0
	_dust.damping_max = 4.0
	_dust.scale_amount_min = 1.8
	_dust.scale_amount_max = 3.4
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(DUST, 0.0), DUST, Color(DUST, 0.0)])
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	_dust.color_ramp = fade
	_dust.mesh = Fx.soft_particle_mesh(1.0)
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust)
	_dust.global_position = _spot + Vector3.UP * 0.35
