class_name SoldadoAgucci
extends Enemy
## Soldado Agucci (GDD, Stage 1): se acerca de a poco y hace un corte con dash corto,
## marcado en el piso.

enum Mode { APPROACH, WINDUP, DASH, RECOVER }

const DASH_TIME := 0.18

var mode: Mode = Mode.APPROACH
var _time: float = 0.0
var _dash_direction: Vector3 = Vector3.FORWARD
var _dash_from: Vector3
var _hit: Array[Node] = []
var _chain: bool = false
var _follow_up: bool = false


func _ready() -> void:
	enemy_id = &"soldado_agucci"
	super._ready()


func _think(delta: float) -> void:
	if status.has(StatusEffects.STUN):
		stop(delta)
		return
	if status.has(StatusEffects.FEAR):
		steer(-flat_direction_to(fear_origin), data.move_speed * 1.3, delta)
		return
	_time += delta
	match mode:
		Mode.APPROACH:
			var target: Node3D = nearest_target()
			if target == null or status.has(StatusEffects.BLIND):
				stop(delta)
				return
			if run_tactic(target, delta):
				return
			var direction: Vector3 = flat_direction_to(target.global_position)
			if flat_distance_to(target.global_position) <= data.attack_range:
				if not take_attack_slot(target):
					start_tactic(&"wait", randf_range(0.4, 0.8))
					return
				turn_towards(direction, delta)
				stop(delta)
				if facing.angle_to(direction) < deg_to_rad(20.0):
					act(&"_start_windup")
			else:
				steer(approach_direction(target), data.move_speed * speed_multiplier(), delta)
		Mode.WINDUP:
			stop(delta)
			if _time >= _current_windup():
				act(&"_start_dash")
		Mode.DASH:
			var previous: Vector3 = global_position
			move_with_knockback(_dash_direction * data.dash_distance / DASH_TIME)
			_hit_along(previous, global_position)
			if _time >= DASH_TIME or get_slide_collision_count() > 0:
				_chain = not _follow_up and randf() < data.combo_chance
				_set_mode(Mode.RECOVER)
		Mode.RECOVER:
			stop(delta)
			if _time >= recovery_time() * (0.4 if _chain else 1.0):
				if _chain:
					# Segundo corte: se da vuelta y vuelve a tirarse.
					_chain = false
					_follow_up = true
					var target: Node3D = nearest_target()
					if target != null:
						facing = flat_direction_to(target.global_position)
					act(&"_start_windup")
				else:
					_follow_up = false
					choose_reposition()
					_set_mode(Mode.APPROACH)


func _net_actions() -> Array[StringName]:
	return [&"_start_windup", &"_start_dash"]


func _net_extra() -> Array:
	return [_follow_up]


func _set_net_extra(extra: Array) -> void:
	_follow_up = extra[0]


## La copia (online): el corte lastima a mi personaje por donde lo veo pasar.
func _puppet_tick(delta: float) -> void:
	if mode != Mode.DASH:
		return
	_time += delta
	_hit_along(_dash_from, global_position)
	_dash_from = global_position
	if _time >= DASH_TIME + 0.05:
		_set_mode(Mode.RECOVER)


func _start_windup() -> void:
	_set_mode(Mode.WINDUP)
	_dash_direction = facing
	telegraph.rotation.y = facing_angle()
	telegraph.show_rect(data.dash_distance + 1.0, data.charge_width, _current_windup())


func _start_dash() -> void:
	telegraph.hide_telegraph()
	_hit.clear()
	_dash_from = global_position
	_set_mode(Mode.DASH)


func _hit_along(from: Vector3, to: Vector3) -> void:
	var reach: Vector3 = to + _dash_direction * 1.0
	for hurtbox: Hurtbox in CombatQuery.in_line(get_tree(), attack_team(), from, reach,
			data.charge_width):
		if _hit.has(hurtbox.receiver):
			continue
		_hit.append(hurtbox.receiver)
		var info: DamageInfo = make_attack()
		info.origin = from
		if hurtbox.take_hit(info):
			freeze(Balance.combat.hitstop_light)


func _set_mode(new_mode: Mode) -> void:
	mode = new_mode
	_time = 0.0


func _current_windup() -> float:
	return windup_time() * (0.65 if _follow_up else 1.0)


func _on_interrupted() -> void:
	_chain = false
	if mode == Mode.WINDUP or mode == Mode.DASH:
		telegraph.hide_telegraph()
		_set_mode(Mode.RECOVER)


func _build_extras() -> void:
	var blade := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.06, 0.06, 1.2)
	blade.mesh = mesh
	blade.position = Vector3(data.body_radius + 0.1, data.body_height * 0.55, -0.45)
	blade.material_override = Fx.flat_material(Color(0.7, 0.72, 0.76))
	visual.add_child(blade)
	var mask := MeshInstance3D.new()
	var band := CylinderMesh.new()
	band.top_radius = data.body_radius * 1.05
	band.bottom_radius = data.body_radius * 1.05
	band.height = 0.18
	mask.mesh = band
	mask.position.y = data.body_height * 0.8
	mask.material_override = Fx.flat_material(Color(0.12, 0.1, 0.14))
	visual.add_child(mask)
