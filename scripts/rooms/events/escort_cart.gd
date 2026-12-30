class_name EscortCart
extends Combatant
## La carreta de Talinorteanos del evento "Escoltá la carreta" (idea del grupo). Avanza despacio
## hacia la salida solo si hay un jugador cerca empujando; los enemigos la atacan.
## Del lado de los jugadores: los enemigos la eligen como objetivo (y les gusta bastante).

signal arrived
signal destroyed

## Modelo propio (tools/modelos/carreta.py).
const BODY: PackedScene = preload("res://assets/models/props/carreta.glb")
const WHEEL: PackedScene = preload("res://assets/models/props/carreta_rueda.glb")
const WHEEL_RADIUS := 0.48
## Apaga la madera: con los colores vivos del cómic tiraba al naranja de los avisos.
const WOOD_TINT := Color(0.72, 0.74, 0.82)
## Dónde va cada rueda, en el modelo.
const WHEEL_SPOTS: Array[Vector3] = [Vector3(-0.98, 0.48, 0.8), Vector3(0.98, 0.48, 0.8),
		Vector3(-0.98, 0.48, -0.8), Vector3(0.98, 0.48, -0.8)]

var path_from: Vector3
var path_to: Vector3
## Camino con curvas (pedido del grupo: el recto era corto). Si está vacío, va de from a to.
var path: PackedVector3Array = PackedVector3Array()
var _length: float = 0.0
var speed: float = 0.45
var push_radius: float = 6.0
## Menos de 1: los enemigos la prefieren antes que a los jugadores a la misma distancia.
var priority: float = 1.0

## Lo que se le puede pedir desde otra compu (NetRoom).
const NET_METHODS: Array[StringName] = [&"net_vitals", &"_arrive"]
const NET_REACH := 50.0

var _tell_timer: float = 0.4
var _progress: float = 0.0
var _talk_timer: float = 2.0
var _stopped_time: float = 0.0
var _complained: bool = false
var _hit_talk_cooldown: float = 0.0
var _done: bool = false
var _speech: Label3D
var _bar_fill: MeshInstance3D
var _visual: Node3D
## Para el estilo cómico (ComicActors), como en los personajes.
var visual: Node3D:
	get:
		return _visual
var _wheels: Array[Node3D] = []
## Lo que se mece al andar (la caja y los pasajeros; las ruedas no).
var _body: Node3D
var _passengers: Array[EscortPassenger] = []
var _rolled: float = 0.0
var _next_talker: int = 0


func setup(from: Vector3, to: Vector3, max_health: float, move_speed: float,
		waypoints: PackedVector3Array = PackedVector3Array()) -> void:
	path = waypoints if waypoints.size() >= 2 else PackedVector3Array([from, to])
	path_from = path[0]
	path_to = path[path.size() - 1]
	_length = 0.0
	for i: int in path.size() - 1:
		_length += path[i].distance_to(path[i + 1])
	speed = move_speed
	position = path_from
	_build()
	setup_combatant(DamageInfo.Team.PLAYERS, max_health, 1.3, 1.8, _visual)
	add_to_group(&"enemy_targets")
	add_to_group(&"escort_carts")
	health.died.connect(func(_info: DamageInfo) -> void: _break())
	health.changed.connect(func(_current: float, _maximum: float) -> void: _update_bar())
	health.damaged.connect(func(_info: DamageInfo) -> void: _tell_vitals())


func _tell_vitals() -> void:
	Net.room.order(self, &"net_vitals", [health.current, _progress])


## Online: la vida que dice el anfitrión.
func net_vitals(current: float, progress_done: float) -> void:
	if not Net.is_client or health.is_dead:
		return
	_progress = maxf(_progress, minf(progress_done, 0.995))
	if current <= 0.0:
		var info := DamageInfo.new()
		info.amount = 999999.0
		health.apply_damage(info)
	elif not is_equal_approx(current, health.current):
		if current < health.current:
			flash()
		health.current = current
		health.changed.emit(current, health.max_health)


func can_be_targeted_by_enemies() -> bool:
	return is_targetable() and not _done


func target_priority() -> float:
	return priority


## No la empujan ni la aturden: es una carreta.
func _modify_incoming(info: DamageInfo) -> void:
	info.knockback = 0.0
	info.stun = 0.0


func _after_hit(_info: DamageInfo) -> void:
	_update_bar()
	if _hit_talk_cooldown <= 0.0:
		_hit_talk_cooldown = 4.0
		_say(Dialogue.line("carreta_golpe"), 1.8)


func _physics_process(delta: float) -> void:
	if _done or health.is_dead:
		return
	_hit_talk_cooldown -= delta
	_talk_timer -= delta
	_tell_timer -= delta
	if _tell_timer <= 0.0:
		_tell_timer = 0.4
		_tell_vitals()
	var pushing: bool = _someone_near()
	if pushing:
		_stopped_time = 0.0
		_complained = false
		_progress = minf(_progress + speed * delta / maxf(_length, 0.1), 1.0)
		var before: Vector3 = global_position
		global_position = point_at(_progress)
		var moved: Vector3 = global_position - before
		if moved.length_squared() > 0.000001:
			_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(-moved.x, -moved.z), minf(delta * 4.0, 1.0))
		_roll(moved.length())
		if Net.is_client:
			_progress = minf(_progress, 0.995)  # la llegada la avisa el anfitrión
		if _progress >= 1.0:
			Net.room.order(self, &"_arrive")
			return
	else:
		_stopped_time += delta
		if _stopped_time > 2.0 and not _complained:
			_complained = true
			_say(Dialogue.line("carreta_quieta"), 2.5)
	if _talk_timer <= 0.0:
		_talk_timer = randf_range(5.0, 8.0)
		_say(Dialogue.line("carreta"), 2.6)


func _arrive() -> void:
	if _done:
		return
	_done = true
	_say(Dialogue.line("carreta_llega"), 3.0)
	for passenger: EscortPassenger in _passengers:
		passenger.celebrate()
	arrived.emit()


## Las ruedas giran lo que avanzó y la caja se mece un poco, como en un camino de tierra.
func _roll(distance: float) -> void:
	_rolled += distance
	for wheel: Node3D in _wheels:
		wheel.rotation.x = fmod(_rolled / WHEEL_RADIUS, TAU)
	_body.rotation.z = sin(_rolled * 2.6) * 0.022
	_body.rotation.x = sin(_rolled * 1.7 + 1.0) * 0.014
	_body.position.y = absf(sin(_rolled * 3.1)) * 0.025


func progress() -> float:
	return _progress


func path_length() -> float:
	return _length


## Punto del camino a esa fracción (0 = salida, 1 = llegada).
func point_at(fraction: float) -> Vector3:
	var remaining: float = clampf(fraction, 0.0, 1.0) * _length
	for i: int in path.size() - 1:
		var segment: float = path[i].distance_to(path[i + 1])
		if remaining <= segment or i == path.size() - 2:
			return path[i].lerp(path[i + 1], clampf(remaining / maxf(segment, 0.001), 0.0, 1.0))
		remaining -= segment
	return path_to


func _someone_near() -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerCharacter
		if player == null or player.health.is_dead:
			continue
		var offset: Vector3 = player.global_position - global_position
		if Vector2(offset.x, offset.z).length() <= push_radius:
			return true
	return false


func _break() -> void:
	_done = true
	_say(Dialogue.line("carreta_rota"), 3.0)
	var tween: Tween = create_tween()
	tween.tween_property(_visual, "rotation:z", 0.5, 0.3)
	tween.tween_property(_visual, "position:y", -0.4, 0.4)
	for i: int in _passengers.size():
		_passengers[i].run_away(self, 1.0 if i % 2 == 0 else -1.0, i * 0.15)
	destroyed.emit()


func _say(text: String, seconds: float) -> void:
	if text == "":
		return
	# Habla uno distinto cada vez: pega un saltito en el asiento.
	if not _passengers.is_empty() and not health.is_dead:
		_passengers[_next_talker].talk()
		_next_talker = (_next_talker + 1) % _passengers.size()
	_speech.text = text
	_speech.modulate.a = 1.0
	var fade: Tween = _speech.create_tween()
	fade.tween_interval(seconds)
	fade.tween_property(_speech, "modulate:a", 0.0, 0.4)


func _update_bar() -> void:
	_bar_fill.scale.x = maxf(health.ratio(), 0.01)
	_bar_fill.position.x = -0.9 * (1.0 - health.ratio())


# --- Carreta de madera con tres Talinorteanos arriba ---

func _build() -> void:
	collision_layer = 512
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 1.2, 2.6)
	shape.shape = box
	shape.position.y = 0.6
	add_child(shape)
	_visual = Node3D.new()
	add_child(_visual)
	# Los modelos de glTF miran a +Z y la carreta avanza hacia -Z.
	var model := Node3D.new()
	model.rotation.y = PI
	_visual.add_child(model)
	_body = Node3D.new()
	model.add_child(_body)
	_body.add_child(BODY.instantiate())
	for spot: Vector3 in WHEEL_SPOTS:
		var wheel := Node3D.new()
		wheel.position = spot
		model.add_child(wheel)
		wheel.add_child(WHEEL.instantiate())
		_wheels.append(wheel)
	var paint: Array[StandardMaterial3D] = EnemyModel.paint(model, WOOD_TINT)
	for seat: int in EscortPassenger.SEATS.size():
		var passenger := EscortPassenger.new()
		_body.add_child(passenger)
		paint.append_array(passenger.sit(seat))
		_passengers.append(passenger)
	for material: StandardMaterial3D in paint:
		register_flash_material(material)
	_speech = Label3D.new()
	_speech.font_size = 48
	_speech.pixel_size = 0.009
	_speech.outline_size = 12
	_speech.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_speech.no_depth_test = true
	_speech.width = 700.0
	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech.position.y = 4.2
	add_child(_speech)
	var bar_bg := _box(Vector3(1.8, 0.14, 0.05), Vector3(0, 3.5, 0), Fx.flat_material(Color(0.1, 0.1, 0.1)))
	add_child(bar_bg)
	_bar_fill = _box(Vector3(1.8, 0.12, 0.06), Vector3(0, 3.5, 0.01), Fx.flat_material(Color(0.95, 0.95, 0.9), 0.6))
	add_child(_bar_fill)


func _box(size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = at
	node.material_override = material
	return node
