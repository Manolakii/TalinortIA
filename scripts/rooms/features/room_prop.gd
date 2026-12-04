class_name RoomProp
extends Node3D
## Cosa de una sala hecha a mano a la que se le puede pegar (2026-12-03).
##   mushroom: hongo violeta que explota al pegarle y daña a todos los de alrededor, jugadores y
##             enemigos (Hongos explosivos).
##   watch_tree: árbol con un ojo. Si ve a un jugador un rato, grita y llama refuerzos. Se rompe
##               con unos golpes (Árboles vigías).
## Es un "objeto": se le puede pegar, pero el apuntado no lo busca.

signal alarm

const MUSHROOM_COLOR := Color(0.71, 0.28, 0.61)
const EYE_COLOR := Color(1.0, 0.95, 0.85)

@export var kind: StringName = &"mushroom"
## Hongo: radio y daño (a los enemigos; a los jugadores, la mitad).
@export var blast_radius: float = 3.5
@export var blast_damage: float = 60.0
## Árbol vigía: golpes para romperlo, qué tan lejos ve y cuánto tarda en dar la alarma.
@export var hits_needed: int = 4
@export var sight: float = 7.5
@export var alarm_time: float = 1.6

var _hits: int = 0
var _done: bool = false
var _seen: float = 0.0
var _hurtbox: Hurtbox
var _eye: MeshInstance3D
var _eye_material: StandardMaterial3D


func _ready() -> void:
	add_to_group(&"room_props")
	_hurtbox = Hurtbox.new()
	_hurtbox.team = DamageInfo.Team.ENEMIES
	_hurtbox.radius = 0.6 if kind == &"mushroom" else 0.9
	_hurtbox.height = 1.4 if kind == &"mushroom" else 3.0
	_hurtbox.is_prop = true
	add_child(_hurtbox)
	if kind == &"mushroom":
		_build_mushroom()
	else:
		_build_tree()


func is_targetable() -> bool:
	return not _done


func receive_hit(info: DamageInfo) -> bool:
	if _done:
		return false
	if kind == &"mushroom":
		_explode()
		return true
	if info.attacker_team != DamageInfo.Team.PLAYERS:
		return false
	_hits += 1
	Fx.ring_burst(get_parent(), global_position, 1.0, Color(0.5, 0.35, 0.2), 0.2)
	if _hits >= hits_needed:
		_done = true
		_hurtbox.queue_free()
		var tween: Tween = create_tween()
		tween.tween_property(self, "rotation:z", 1.4, 0.4).set_ease(Tween.EASE_IN)
		tween.tween_callback(queue_free)
		Events.floating_text_requested.emit(global_position + Vector3.UP * 3.5, "¡Vigía caído!", Color(1, 1, 1))
	return true


func _physics_process(delta: float) -> void:
	if kind != &"watch_tree" or _done:
		return
	var seeing: bool = false
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerCharacter
		if player != null and player.can_be_targeted_by_enemies() \
				and player.global_position.distance_to(global_position) <= sight:
			seeing = true
	_seen = _seen + delta if seeing else maxf(_seen - delta, 0.0)
	_eye_material.emission_energy_multiplier = 0.5 + 3.0 * clampf(_seen / alarm_time, 0.0, 1.0)
	_eye_material.emission = Color(1.0, 0.3, 0.2) if _seen > 0.0 else EYE_COLOR
	if _seen >= alarm_time:
		_done = true
		alarm.emit()
		Sound.play("warning", -4.0)
		Events.floating_text_requested.emit(global_position + Vector3.UP * 3.8, "¡ALARMA!", Color(1.0, 0.55, 0.3))
		_eye_material.emission = Color(1.0, 0.2, 0.15)


func _explode() -> void:
	_done = true
	_hurtbox.queue_free()
	Sound.play("explosion", -4.0)
	Fx.ring_burst(get_parent(), global_position, blast_radius, MUSHROOM_COLOR, 0.4)
	Events.camera_shake_requested.emit(Balance.combat.shake_light)
	for hurtbox: Hurtbox in CombatQuery.in_circle(get_tree(), DamageInfo.Team.ENEMIES, global_position, blast_radius):
		if hurtbox.receiver == self:
			continue
		var info := DamageInfo.new()
		info.amount = blast_damage
		info.attacker_team = DamageInfo.Team.PLAYERS
		info.origin = global_position
		info.knockback = 7.0
		info.source = &"hongo_explosivo"
		info.tags.append(&"proc")
		hurtbox.take_hit(info)
	for hurtbox: Hurtbox in CombatQuery.in_circle(get_tree(), DamageInfo.Team.PLAYERS, global_position, blast_radius):
		var info := DamageInfo.new()
		info.amount = blast_damage * 0.5
		info.attacker_team = DamageInfo.Team.ENEMIES
		info.origin = global_position
		info.knockback = 7.0
		info.source = &"hongo_explosivo"
		hurtbox.take_hit(info)
	# Otros hongos cerca explotan en cadena (se buscan ahora: este hongo se borra enseguida).
	for node: Node in get_tree().get_nodes_in_group(&"room_props"):
		var other := node as RoomProp
		if other != null and other != self and other.kind == &"mushroom" and not other._done \
				and other.global_position.distance_to(global_position) <= blast_radius:
			other._explode_later(0.15)
	queue_free()


func _explode_later(delay: float) -> void:
	get_tree().create_timer(delay, false).timeout.connect(_on_chain)


func _on_chain() -> void:
	if not _done:
		_explode()


func _build_mushroom() -> void:
	var stem := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.18
	cyl.bottom_radius = 0.26
	cyl.height = 0.7
	stem.mesh = cyl
	stem.position.y = 0.35
	stem.material_override = Fx.flat_material(Color(0.9, 0.86, 0.78))
	add_child(stem)
	var cap := MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 0.6
	dome.height = 0.6
	dome.is_hemisphere = true
	cap.mesh = dome
	cap.position.y = 0.7
	cap.material_override = Fx.flat_material(MUSHROOM_COLOR, 1.2)
	add_child(cap)
	var tween: Tween = create_tween().set_loops()
	tween.tween_property(cap, "scale", Vector3(1.08, 0.92, 1.08), 0.6)
	tween.tween_property(cap, "scale", Vector3.ONE, 0.6)


func _build_tree() -> void:
	var trunk := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.45
	cyl.bottom_radius = 0.7
	cyl.height = 3.2
	trunk.mesh = cyl
	trunk.position.y = 1.6
	trunk.material_override = Fx.flat_material(Color(0.3, 0.2, 0.12))
	add_child(trunk)
	var crown := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.6
	sphere.height = 2.6
	crown.mesh = sphere
	crown.position.y = 3.8
	crown.material_override = Fx.flat_material(Color(0.17, 0.3, 0.1))
	add_child(crown)
	# El ojo, mirando al sur (hacia la entrada y la cámara).
	_eye = MeshInstance3D.new()
	var eye := SphereMesh.new()
	eye.radius = 0.32
	eye.height = 0.4
	_eye.mesh = eye
	_eye.position = Vector3(0, 2.1, 0.55)
	_eye_material = Fx.flat_material(EYE_COLOR, 0.5)
	_eye.material_override = _eye_material
	add_child(_eye)
	var pupil := MeshInstance3D.new()
	var dot := SphereMesh.new()
	dot.radius = 0.13
	dot.height = 0.2
	pupil.mesh = dot
	pupil.position = Vector3(0, 2.1, 0.82)
	pupil.material_override = Fx.flat_material(Color(0.05, 0.05, 0.05))
	add_child(pupil)
