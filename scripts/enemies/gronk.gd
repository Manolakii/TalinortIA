class_name Gronk
extends Enemy
## Gronk (GDD, Stage 1): carga en línea recta con aviso. Si choca contra una pared queda
## aturdido 2 s. Atropella también a otros enemigos.
## 2026-12-03, pedido del grupo: si lo tenés encima, pega de cerca alternando un garrotazo en
## abanico y un pisotón alrededor (antes se le podía dar vueltas pegándole sin que hiciera nada).

enum Mode { APPROACH, WINDUP, CHARGE, RECOVER, MELEE }

var mode: Mode = Mode.APPROACH
var _time: float = 0.0
var _charge_direction: Vector3 = Vector3.FORWARD
var _charge_length: float = 0.0
var _traveled: float = 0.0
var _hit: Array[Node] = []
var _melee_cooldown: float = 0.0
## El próximo golpe de cerca: garrotazo (false) o pisotón (true). Se van alternando.
var _stomp_next: bool = false


func _ready() -> void:
	enemy_id = &"gronk"
	super._ready()


func _think(delta: float) -> void:
	if status.has(StatusEffects.STUN):
		stop(delta)
		return
	if status.has(StatusEffects.FEAR):
		steer(-flat_direction_to(fear_origin), data.move_speed * 1.2, delta)
		return
	_time += delta
	_melee_cooldown -= delta
	match mode:
		Mode.APPROACH:
			var target: Node3D = nearest_target()
			if target == null or status.has(StatusEffects.BLIND):
				stop(delta)
				return
			if run_tactic(target, delta):
				return
			var direction: Vector3 = flat_direction_to(target.global_position)
			var distance: float = flat_distance_to(target.global_position)
			# De cerca: garrotazo o pisotón en vez de cargar.
			if data.melee_range > 0.0 and distance <= data.melee_range and _melee_cooldown <= 0.0:
				act(&"_start_melee", [direction])
				return
			if distance <= data.attack_range and _time > 0.8 and not _line_is_clear(target):
				# Hay una roca en el medio (pedido del grupo: te escondías atrás y se chocaba
				# siempre): en vez de cargar, la rodea buscando un camino libre.
				start_tactic(&"strafe", 1.0)
				return
			if distance <= data.attack_range and _time > 0.8:
				turn_towards(direction, delta)
				stop(delta)
				if facing.angle_to(direction) < deg_to_rad(12.0):
					act(&"_start_windup")
			else:
				steer(direction, data.move_speed * speed_multiplier(), delta)
		Mode.WINDUP:
			stop(delta)
			if _time >= windup_time():
				act(&"_start_charge")
		Mode.CHARGE:
			var previous: Vector3 = global_position
			move_with_knockback(_charge_direction * data.charge_speed * speed_multiplier())
			_traveled += previous.distance_to(global_position)
			_trample(previous, global_position)
			if get_slide_collision_count() > 0 and _hit_wall():
				act(&"_crash")
			elif _traveled >= _charge_length or _time > _charge_length / data.charge_speed + 0.4:
				act(&"_set_mode", [Mode.RECOVER])
		Mode.RECOVER:
			stop(delta)
			if _time >= recovery_time():
				_set_mode(Mode.APPROACH)
		Mode.MELEE:
			stop(delta)
			if _time >= data.melee_windup * Scaling.current_windup():
				act(&"_melee_hit")
				_melee_cooldown = data.melee_cooldown
				_set_mode(Mode.RECOVER)


func _net_actions() -> Array[StringName]:
	return [&"_start_melee", &"_melee_hit", &"_start_windup", &"_start_charge", &"_crash", &"_set_mode"]


func _net_extra() -> Array:
	return [_stomp_next]


func _set_net_extra(extra: Array) -> void:
	_stomp_next = extra[0]


## La copia (online): atropella a mi personaje por donde la veo pasar.
func _puppet_tick(_delta: float) -> void:
	if mode == Mode.CHARGE:
		_trample(_charge_from, global_position)
		_charge_from = global_position


var _charge_from: Vector3


func _start_charge() -> void:
	telegraph.hide_telegraph()
	_hit.clear()
	_traveled = 0.0
	_charge_from = global_position
	_set_mode(Mode.CHARGE)


func _start_melee(direction: Vector3) -> void:
	facing = direction
	_set_mode(Mode.MELEE)
	var duration: float = data.melee_windup * Scaling.current_windup()
	if _stomp_next:
		telegraph.show_circle(data.stomp_radius, duration)
	else:
		telegraph.rotation.y = facing_angle()
		telegraph.show_sector(data.swipe_radius, data.swipe_angle_deg, duration)


func _melee_hit() -> void:
	telegraph.hide_telegraph()
	var stomp: bool = _stomp_next
	_stomp_next = not _stomp_next
	var info: DamageInfo = make_attack(data.stomp_damage_ratio if stomp else data.swipe_damage_ratio)
	info.hitstop = Balance.combat.hitstop_heavy
	info.shake = Balance.combat.shake_heavy * 0.3
	var targets: Array[Hurtbox]
	if stomp:
		info.stun = data.stomp_stun
		targets = CombatQuery.in_circle(get_tree(), DamageInfo.Team.PLAYERS, global_position, data.stomp_radius)
		Fx.ring_burst(get_parent(), global_position, data.stomp_radius, Color(0.75, 0.6, 0.4), 0.3)
		Events.floating_text_requested.emit(global_position + Vector3.UP * 3.0, "¡PISOTÓN!", Color(1, 1, 1))
	else:
		targets = CombatQuery.in_sector(get_tree(), DamageInfo.Team.PLAYERS, global_position, facing,
				data.swipe_radius, data.swipe_angle_deg)
		Fx.slash(get_parent(), global_position, facing, data.swipe_radius, data.swipe_angle_deg, Color(0.75, 0.6, 0.4))
	Sound.play("hit_heavy", -4.0)
	Combat.deliver(info, targets)


func _start_windup() -> void:
	_set_mode(Mode.WINDUP)
	_charge_direction = facing
	_charge_length = _distance_to_wall(data.charge_max_distance)
	telegraph.rotation.y = facing_angle()
	telegraph.show_rect(_charge_length + data.body_radius, data.charge_width, windup_time())


## Hasta dónde puede cargar antes de una pared (para que el aviso sea honesto).
func _distance_to_wall(max_distance: float) -> float:
	var from: Vector3 = global_position + Vector3.UP
	var query := PhysicsRayQueryParameters3D.create(from, from + _charge_direction * max_distance, 1 | 512)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return max_distance
	return maxf(from.distance_to(hit["position"]) - data.body_radius * 0.5, 1.0)


## ¿Puede cargar derecho hasta el objetivo sin chocar una roca o pared? Mira el centro y los
## dos costados del cuerpo (es ancho: antes una roca le rozaba el costado y se estrellaba).
func _line_is_clear(target: Node3D) -> bool:
	var to_target: Vector3 = target.global_position - global_position
	to_target.y = 0.0
	var side := Vector3(-to_target.z, 0.0, to_target.x).normalized() * data.body_radius * 0.9
	for offset: Vector3 in [Vector3.ZERO, side, -side]:
		var from: Vector3 = global_position + Vector3.UP + offset
		var query := PhysicsRayQueryParameters3D.create(from, from + to_target, 1 | 512)
		query.exclude = [get_rid()]
		if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			return false
	return true


## Chocó una pared o una roca: se aturde (pedido del grupo). Igual, antes de cargar intenta
## no apuntar a una roca (ver _line_is_clear).
func _hit_wall() -> bool:
	for i: int in get_slide_collision_count():
		if get_slide_collision(i).get_collider() is StaticBody3D:
			return true
	return false


func _crash() -> void:
	status.apply(StatusEffects.STUN, data.wall_stun)
	Events.camera_shake_requested.emit(Balance.combat.shake_heavy * 0.5)
	Events.floating_text_requested.emit(global_position + Vector3.UP * 3.0, "¡PUM!",
			Color(1.0, 1.0, 1.0))
	_set_mode(Mode.RECOVER)


## Atropella a jugadores y también a otros enemigos.
func _trample(from: Vector3, to: Vector3) -> void:
	var reach: Vector3 = to + _charge_direction * data.body_radius
	var victims: Array[Hurtbox] = CombatQuery.in_line(get_tree(), DamageInfo.Team.PLAYERS,
			from, reach, data.charge_width)
	victims.append_array(CombatQuery.in_line(get_tree(), DamageInfo.Team.ENEMIES, from, reach,
			data.charge_width))
	for hurtbox: Hurtbox in victims:
		if hurtbox.receiver == self or _hit.has(hurtbox.receiver):
			continue
		_hit.append(hurtbox.receiver)
		var info: DamageInfo = make_attack()
		# Empuja hacia el costado de la carga.
		var closest: Vector3 = Geometry3D.get_closest_point_to_segment(hurtbox.global_position, from, reach)
		info.origin = closest - (hurtbox.global_position - closest).normalized() * 0.1
		info.hitstop = Balance.combat.hitstop_heavy
		if hurtbox.receiver is PlayerCharacter or hurtbox.receiver is SpiritTurtle:
			info.shake = Balance.combat.shake_heavy * 0.4
		else:
			# A los enemigos los atropella "de verdad": el golpe cuenta como de los jugadores.
			info.attacker_team = DamageInfo.Team.PLAYERS
			info.attacker = null
		hurtbox.take_hit(info)


func _set_mode(new_mode: Mode) -> void:
	mode = new_mode
	_time = 0.0


func _on_interrupted() -> void:
	if mode == Mode.WINDUP or mode == Mode.CHARGE or mode == Mode.MELEE:
		telegraph.hide_telegraph()
		_set_mode(Mode.RECOVER)


func _build_extras() -> void:
	if has_model():
		return
	# El cuerpo base es una cápsula parada; el Gronk se ve como una bestia en cuatro patas.
	var body := visual.get_child(0) as MeshInstance3D
	body.rotation.x = PI * 0.5
	body.position.y = data.body_radius * 1.05
	for side: float in [-1.0, 1.0]:
		var horn := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.18
		cone.height = 0.8
		horn.mesh = cone
		horn.position = Vector3(side * 0.5, data.body_radius * 1.6, -data.body_height * 0.5)
		horn.rotation.x = -0.9
		horn.material_override = Fx.flat_material(Color(0.92, 0.88, 0.8))
		visual.add_child(horn)
