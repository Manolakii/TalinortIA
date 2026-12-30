class_name SkyWind
extends Node3D
## Ráfagas de viento (prototipo del Stage 2). Primero avisan, con rayitas blancas y banderas que se dan vuelta;
## después empujan a todos, también a los enemigos. No frenan la esquiva, y detrás de un contenedor no empujan.

enum Phase { CALM, WARNING, BLOWING }

const FLAG_SPOTS: Array[Vector3] = [Vector3(-13.2, 0, -11.2), Vector3(13.2, 0, -11.2), Vector3(-13.2, 0, 11.2), Vector3(13.2, 0, 11.2)]

var phase: Phase = Phase.CALM
var direction: Vector3 = Vector3.RIGHT
var _config: SkyPrototypeConfig
var _left: float = 0.0
var _streaks: CPUParticles3D
var _flags: Array[Node3D] = []
var _time: float = 0.0


func setup(config: SkyPrototypeConfig) -> void:
	_config = config
	_streaks = CPUParticles3D.new()
	_streaks.amount = 70
	_streaks.lifetime = 1.1
	_streaks.emitting = false
	_streaks.local_coords = true
	_streaks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_streaks.emission_box_extents = Vector3(17, 0.1, 12)
	_streaks.gravity = Vector3.ZERO
	_streaks.spread = 0.0
	_streaks.position.y = 0.35
	var streak := BoxMesh.new()
	streak.size = Vector3(1.7, 0.015, 0.045)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	streak.material = paint
	_streaks.mesh = streak
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
	_streaks.color_ramp = fade
	add_child(_streaks)
	for spot: Vector3 in FLAG_SPOTS:
		_flags.append(_make_flag(spot))


func _make_flag(spot: Vector3) -> Node3D:
	var pole := MeshInstance3D.new()
	var stick := BoxMesh.new()
	stick.size = Vector3(0.1, 2.6, 0.1)
	pole.mesh = stick
	pole.material_override = Fx.flat_material(_config.hull_color)
	pole.position = spot + Vector3.UP * 1.3
	add_child(pole)
	var cloth := Node3D.new()
	cloth.position.y = 1.0
	pole.add_child(cloth)
	var mesh := MeshInstance3D.new()
	var sheet := BoxMesh.new()
	sheet.size = Vector3(1.3, 0.55, 0.05)
	mesh.mesh = sheet
	mesh.position.x = 0.68
	mesh.material_override = Fx.flat_material(_config.light_color.darkened(0.1))
	cloth.add_child(mesh)
	return cloth


## Avisa ya mismo y después sopla. `side`: 1 = hacia la derecha, -1 = hacia la izquierda.
func blow(side: int) -> void:
	direction = Vector3.RIGHT * side
	phase = Phase.WARNING
	_left = _config.wind_warning
	_streaks.direction = direction
	_streaks.initial_velocity_min = 5.0
	_streaks.initial_velocity_max = 7.0
	_streaks.emitting = true
	Sound.play("dodge", -6.0, 0.0)


func stop() -> void:
	phase = Phase.CALM
	_streaks.emitting = false


func _process(delta: float) -> void:
	# Las banderas: caídas en calma, giran con el aviso y se estiran con la ráfaga.
	_time += delta
	var droop: float = [1.25, 0.45, 0.05][phase]
	var flutter: float = [0.03, 0.16, 0.24][phase]
	var turn: float = 0.0 if direction.x > 0.0 else PI
	for i: int in _flags.size():
		var wave: float = sin(_time * (4.0 + 9.0 * phase) + i * 1.3) * flutter
		_flags[i].rotation.y = lerp_angle(_flags[i].rotation.y, turn + wave, 1.0 - exp(-7.0 * delta))
		_flags[i].rotation.z = lerpf(_flags[i].rotation.z, -droop + wave, 1.0 - exp(-7.0 * delta))


func _physics_process(delta: float) -> void:
	if phase == Phase.CALM:
		return
	_left -= delta
	if _left <= 0.0:
		if phase == Phase.BLOWING:
			stop()
			return
		phase = Phase.BLOWING
		_left = _config.wind_seconds
		_streaks.initial_velocity_min = 13.0
		_streaks.initial_velocity_max = 18.0
		Sound.play("swing_heavy", -5.0, 0.0)
	if phase == Phase.BLOWING:
		_push(delta)


func _push(delta: float) -> void:
	# Arranca y termina de a poco.
	var strength: float = minf(minf(_config.wind_seconds - _left, _left) / 0.4, 1.0)
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerCharacter
		if player != null and can_push(player):
			player.move_and_collide(direction * _config.wind_push * strength * delta)
			player.stay_on_ground()
	if Net.is_client:
		return
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		# Los que todavía esperan en su puesto no se mueven: sería un regalo.
		if enemy != null and not enemy.health.is_dead and not enemy.waiting and not enemy.is_controlled \
				and not is_covered(enemy.global_position):
			enemy.move_and_collide(direction * _config.wind_push_enemies * strength * delta)
			enemy.stay_on_ground()


## Online, a cada personaje lo empuja su compu.
func can_push(player: PlayerCharacter) -> bool:
	return not player.is_remote() and not player.health.is_dead and not player.is_dodging() and not player.menu_locked \
			and not is_covered(player.global_position)


## ¿Hay un contenedor cerca del lado de donde viene el viento?
func is_covered(at: Vector3) -> bool:
	var from: Vector3 = at + Vector3.UP
	var query := PhysicsRayQueryParameters3D.create(from, from - direction * _config.wind_cover_distance, SkyBuild.WALL_LAYER)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and (hit["collider"] as Node).is_in_group(&"wind_cover")
