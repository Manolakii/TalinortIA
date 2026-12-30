class_name RoomEventFeature
extends Node3D
## Cosas que pasan durante la pelea en una sala hecha a mano (2026-12-03).
##   tower: una torre inclinada que, un rato después de que empieza la pelea, se cae para el lado
##          `fall_dir` (con aviso naranja). Pega a todos los que quedan abajo y deja escombros que
##          parten la sala en dos.
##   logs: troncos que bajan por el río (de izquierda a derecha o al revés) y empujan a todo el que
##         esté en el agua, enemigos incluidos.
##   refugees: refugiados del General Pipo que los Agucci ya están atacando cuando entrás. Si
##             sobreviven todos, la sala da un objeto de premio extra.
##   tree: como la torre, pero un árbol del borde (variante "pasa algo en el medio", 2026-12-09):
##         se cae hacia el medio y deja el tronco tirado.
##   herd: un rato después de que empieza la pelea cruza una manada de Gronks (dos carriles con
##         aviso) que pisa a todos, enemigos incluidos (variante "pasa algo en el medio").

const WARN_TIME := 1.5

@export var kind: StringName = &"tower"
## Torre: alto, hacia dónde cae (en el piso) y cuánto después de la primera alerta.
@export var height: float = 9.0
@export var fall_dir: Vector3 = Vector3.RIGHT
@export var fall_delay: float = 8.0
@export var fall_damage_players: float = 25.0
@export var fall_damage_enemies: float = 90.0
## Troncos: franja del río (rectángulo en coordenadas de la sala) y cada cuánto baja uno.
@export var river: Rect2 = Rect2(-23, -3, 46, 6)
@export var log_interval: float = 3.2
@export var log_speed: float = 7.0
## Refugiados: cuántos y su vida.
@export var refugees: int = 4
@export var refugee_health: float = 70.0

## Lo que se le puede pedir desde otra compu (NetRoom).
const NET_METHODS: Array[StringName] = [&"on_first_alert", &"_warn_fall", &"_cross_herd", &"_launch_log"]
const NET_REACH := 1.0

var _timer: float = -1.0
## Ya la despertaron: pasa una sola vez por sala.
var _alerted: bool = false
var _fallen: bool = false
var _tower: Node3D
var _logs: Array[Dictionary] = []
var _log_timer: float = 1.0
var _refugees: Array[Combatant] = []


func _ready() -> void:
	add_to_group(&"room_events")
	match kind:
		&"tower", &"tree":
			_build_tower()
		&"refugees":
			_spawn_refugees.call_deferred()


## Lo llama el director cuando se despierta el primer enemigo.
func on_first_alert() -> void:
	if kind in [&"tower", &"tree", &"herd"] and not _alerted:
		_alerted = true
		_timer = fall_delay


## ¿Ganaron el premio extra? (refugiados: todos vivos).
func bonus_earned() -> bool:
	if kind != &"refugees":
		return false
	for refugee: Combatant in _refugees:
		if not is_instance_valid(refugee) or refugee.health.is_dead:
			return false
	return not _refugees.is_empty()


func _physics_process(delta: float) -> void:
	match kind:
		&"tower", &"tree":
			if _timer > 0.0:
				_timer -= delta
				if _timer <= 0.0:
					Net.room.order(self, &"_warn_fall")
		&"herd":
			if _timer > 0.0:
				_timer -= delta
				if _timer <= 0.0:
					Net.room.order(self, &"_cross_herd")
		&"logs":
			_tick_logs(delta)


# --- Torre que se cae ---

func _build_tower() -> void:
	_tower = Node3D.new()
	add_child(_tower)
	var body := StaticBody3D.new()
	body.collision_layer = 512
	body.collision_mask = 0
	_tower.add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.6, height, 2.6)
	shape.shape = box
	shape.position.y = height * 0.5
	body.add_child(shape)
	if kind == &"tree":
		box.size = Vector3(1.6, height, 1.6)
		_build_tree_look()
	else:
		var mesh := MeshInstance3D.new()
		var block := BoxMesh.new()
		block.size = Vector3(2.6, height, 2.6)
		block.material = preload("res://assets/materials/rock_material.tres")
		mesh.mesh = block
		mesh.position.y = height * 0.5
		_tower.add_child(mesh)
	# Inclinada para el lado en que va a caer: se lee que está por venirse abajo.
	var axis: Vector3 = Vector3.UP.cross(fall_dir.normalized()).normalized()
	_tower.basis = Basis(axis, deg_to_rad(8.0))


## Lo que está por caerse, o null si ya cayó.
func standing_piece() -> Node3D:
	return _tower if not _fallen and is_instance_valid(_tower) else null


## Árbol: tronco con raíces y una copa de varias bochas verdes.
func _build_tree_look() -> void:
	var bark := Fx.flat_material(Color(0.36, 0.25, 0.16))
	var trunk := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.45
	cylinder.bottom_radius = 0.8
	cylinder.height = height * 0.75
	cylinder.material = bark
	trunk.mesh = cylinder
	trunk.position.y = height * 0.375
	_tower.add_child(trunk)
	var leaves := Fx.flat_material(Color(0.24, 0.42, 0.18))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(global_position.x * 7.0 + global_position.z * 13.0)) + 1
	for i: int in 6:
		var blob := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		var r: float = rng.randf_range(1.8, 2.6)
		sphere.radius = r
		sphere.height = r * 1.6
		sphere.material = leaves
		blob.mesh = sphere
		var angle: float = TAU * i / 6.0
		blob.position = Vector3(cos(angle) * 1.6, height * 0.78 + rng.randf_range(-0.6, 0.8), sin(angle) * 1.6)
		_tower.add_child(blob)


func _warn_fall() -> void:
	_timer = -1.0
	var warning := Telegraph.new()
	add_child(warning)
	warning.global_position = Vector3(global_position.x, 0.0, global_position.z)
	warning.rotation.y = atan2(-fall_dir.x, -fall_dir.z)
	warning.show_rect(height, 3.4, WARN_TIME)
	Events.floating_text_requested.emit(global_position + Vector3.UP * 4.0,
			"¡Cuidado, el árbol!" if kind == &"tree" else "¡Se viene abajo!", Color(1.0, 0.55, 0.3))
	Sound.play("warning", -4.0)
	var axis: Vector3 = Vector3.UP.cross(fall_dir.normalized()).normalized()
	var tween: Tween = create_tween()
	tween.tween_interval(WARN_TIME * 0.6)
	tween.tween_property(_tower, "basis", Basis(axis, deg_to_rad(88.0)), WARN_TIME * 0.4).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		warning.queue_free()
		_land())


func _land() -> void:
	_fallen = true
	var from := Vector3(global_position.x, 0.0, global_position.z)
	var to: Vector3 = from + fall_dir.normalized() * height
	for team: DamageInfo.Team in [DamageInfo.Team.PLAYERS, DamageInfo.Team.ENEMIES]:
		for hurtbox: Hurtbox in CombatQuery.in_line(get_tree(), team, from, to, 3.4):
			var info := DamageInfo.new()
			info.amount = fall_damage_players if team == DamageInfo.Team.PLAYERS else fall_damage_enemies
			info.attacker_team = DamageInfo.Team.ENEMIES if team == DamageInfo.Team.PLAYERS else DamageInfo.Team.PLAYERS
			var closest: Vector3 = Geometry3D.get_closest_point_to_segment(hurtbox.global_position, from, to)
			info.origin = closest - (hurtbox.global_position - closest).normalized() * 0.1
			info.knockback = 9.0
			info.stun = 0.6
			info.source = &"arbol" if kind == &"tree" else &"torre"
			hurtbox.take_hit(info)
	Events.camera_shake_requested.emit(Balance.combat.shake_heavy)
	Sound.play("explosion", -2.0)
	Fx.ring_burst(get_parent(), to, 3.0, Color(0.6, 0.55, 0.5), 0.5)
	# Escombros (o el tronco tirado): una pared baja a lo largo de donde cayó.
	_tower.queue_free()
	var rubble := RoomWall.new()
	rubble.style = &"log" if kind == &"tree" else &"ruin"
	var length: float = height
	rubble.size = Vector3(length, 1.2, 2.0)
	get_parent().add_child(rubble)
	rubble.global_position = (from + to) * 0.5
	rubble.rotation.y = atan2(-fall_dir.z, fall_dir.x)


# --- Manada que cruza ---

func _cross_herd() -> void:
	_timer = -1.0
	_fallen = true
	var herd := StampedeEvent.new()
	herd.passing_only = true
	add_child(herd)
	herd.setup(Balance.stage_rooms(RunState.stage), RunState.room_rng(&"herd"))
	Events.floating_text_requested.emit(Vector3(0, 3.5, 0), "¡Estampida de Gronks!", Color(1.0, 0.55, 0.3))
	herd.launch_crossing()
	get_tree().create_timer(1.6, false).timeout.connect(herd.launch_crossing)


# --- Troncos en el río ---

func _tick_logs(delta: float) -> void:
	_log_timer -= delta
	if _log_timer <= 0.0:
		_log_timer = log_interval
		Net.room.order(self, &"_launch_log", [1.0 if randf() < 0.5 else -1.0,
				randf_range(river.position.y + 1.0, river.end.y - 1.0)])
	for i: int in range(_logs.size() - 1, -1, -1):
		var entry: Dictionary = _logs[i]
		var node: Node3D = entry["node"]
		var dir: float = entry["dir"]
		node.global_position.x += dir * log_speed * delta
		var hit: Array = entry["hit"]
		for team: DamageInfo.Team in [DamageInfo.Team.PLAYERS, DamageInfo.Team.ENEMIES]:
			for hurtbox: Hurtbox in CombatQuery.in_circle(get_tree(), team, node.global_position, 1.3):
				if hit.has(hurtbox.receiver) or (hurtbox.receiver is RoomProp):
					continue
				hit.append(hurtbox.receiver)
				var info := DamageInfo.new()
				info.amount = 10.0 if team == DamageInfo.Team.PLAYERS else 25.0
				info.attacker_team = DamageInfo.Team.ENEMIES if team == DamageInfo.Team.PLAYERS else DamageInfo.Team.PLAYERS
				info.origin = node.global_position - Vector3(dir, 0, 0)
				info.knockback = 9.0
				info.source = &"tronco"
				hurtbox.take_hit(info)
		if absf(node.global_position.x) > absf(river.position.x) + 6.0:
			node.queue_free()
			_logs.remove_at(i)


func _launch_log(dir: float, z: float) -> void:
	var log := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.45
	cyl.bottom_radius = 0.45
	cyl.height = 3.2
	log.mesh = cyl
	log.material_override = Fx.flat_material(Color(0.38, 0.25, 0.13))
	log.rotation.x = PI * 0.5
	add_child(log)
	log.global_position = Vector3(-dir * (absf(river.position.x) + 4.0), 0.35, z)
	_logs.append({"node": log, "dir": dir, "hit": []})


# --- Refugiados ---

func _spawn_refugees() -> void:
	for i: int in refugees:
		var refugee := Refugee.new()
		get_parent().add_child(refugee)
		var angle: float = TAU * i / refugees
		refugee.global_position = global_position + Vector3(cos(angle), 0, sin(angle)) * 2.2
		refugee.setup(refugee_health)
		_refugees.append(refugee)
