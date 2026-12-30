class_name RoomProp
extends Node3D
## Cosa de una sala hecha a mano a la que se le puede pegar (2026-12-03).
##   mushroom: hongo violeta que explota al pegarle y daña a todos los de alrededor, jugadores y
##             enemigos (Hongos explosivos).
##   watch_tree: árbol con un ojo. Si ve a un jugador un rato, grita y llama refuerzos. Se rompe
##               con unos golpes (Árboles vigías).
##   giant_eye: árbol vigía gigante (Claro del ojo, 2026-12-09): ve todo el claro, aguanta más
##              golpes y da la alarma hasta dos veces. No te ve si estás en la sombra de otro árbol.
##   shade: sombra de un árbol del claro: los que están adentro no los ven los vigías.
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
## Cuántas veces puede dar la alarma, y cuánto descansa entre una y otra.
@export var alarms: int = 1
@export var alarm_rest: float = 8.0
## Sombra: radio.
@export var shade_radius: float = 3.4

var _hits: int = 0
var _done: bool = false
var _seen: float = 0.0
var _rest: float = 0.0
var _hurtbox: Hurtbox
var _eye: MeshInstance3D
var _eye_material: StandardMaterial3D


## Lo que se le puede pedir desde otra compu (NetRoom).
const NET_METHODS: Array[StringName] = [&"take_blow", &"ring_alarm"]


func _ready() -> void:
	add_to_group(&"room_props")
	if kind == &"shade":
		add_to_group(&"eye_shade")
		_build_shade()
		return
	if kind == &"giant_eye":
		hits_needed = 10
		sight = 14.0
		alarm_time = 1.3
		alarms = 2
		# El tronco gigante choca y los enemigos lo rodean.
		add_to_group(RoomNav.GROUP)
		var body := StaticBody3D.new()
		body.collision_layer = 512
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var trunk := CylinderShape3D.new()
		trunk.radius = 1.3
		trunk.height = 4.0
		shape.shape = trunk
		shape.position.y = 2.0
		body.add_child(shape)
		add_child(body)
	_hurtbox = Hurtbox.new()
	_hurtbox.team = DamageInfo.Team.ENEMIES
	_hurtbox.radius = 0.6 if kind == &"mushroom" else 1.8 if kind == &"giant_eye" else 0.9
	_hurtbox.height = 1.4 if kind == &"mushroom" else 3.0
	_hurtbox.is_prop = true
	add_child(_hurtbox)
	if kind == &"mushroom":
		_build_mushroom()
	else:
		_build_tree()


func is_targetable() -> bool:
	return not _done and kind != &"shade"


## Solo el árbol gigante choca: los enemigos lo rodean (RoomNav).
func avoid_direction(from: Vector3, dir: Vector3, prefer: float) -> Vector3:
	return RoomNav.around_circle(from, dir, global_position, 1.3, prefer)


func is_watcher() -> bool:
	return kind == &"watch_tree" or kind == &"giant_eye"


## ¿Está en la sombra de algún árbol del claro? Ahí los vigías no lo ven.
static func in_shade(tree: SceneTree, point: Vector3) -> bool:
	for node: Node in tree.get_nodes_in_group(&"eye_shade"):
		var shade := node as RoomProp
		var d := Vector2(point.x - shade.global_position.x, point.z - shade.global_position.z)
		if d.length() <= shade.shade_radius:
			return true
	return false


func receive_hit(info: DamageInfo) -> bool:
	if _done:
		return false
	if kind == &"shade":
		return false
	if kind != &"mushroom" and info.attacker_team != DamageInfo.Team.PLAYERS:
		return false
	if Net.room.hit_counts(self, info, &"take_blow"):
		take_blow()
	return true


func take_blow() -> void:
	if _done:
		return
	if kind == &"mushroom":
		_explode()
		return
	_hits += 1
	Fx.ring_burst(get_parent(), global_position, 1.0, Color(0.5, 0.35, 0.2), 0.2)
	if _hits >= hits_needed:
		_done = true
		_hurtbox.queue_free()
		var tween: Tween = create_tween()
		tween.tween_property(self, "rotation:z", 1.4, 0.4).set_ease(Tween.EASE_IN)
		tween.tween_callback(queue_free)
		Events.floating_text_requested.emit(global_position + Vector3.UP * 3.5, "¡Vigía caído!", Color(1, 1, 1))


func _physics_process(delta: float) -> void:
	if not is_watcher() or _done:
		return
	if _rest > 0.0:
		_rest -= delta
		return
	var seeing: bool = false
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerCharacter
		if player != null and player.can_be_targeted_by_enemies() \
				and player.global_position.distance_to(global_position) <= sight \
				and not in_shade(get_tree(), player.global_position):
			seeing = true
	_seen = _seen + delta if seeing else maxf(_seen - delta, 0.0)
	_eye_material.emission_energy_multiplier = 0.5 + 3.0 * clampf(_seen / alarm_time, 0.0, 1.0)
	_eye_material.emission = Color(1.0, 0.3, 0.2) if _seen > 0.0 else EYE_COLOR
	if _seen >= alarm_time:
		Net.room.order(self, &"ring_alarm")


func ring_alarm() -> void:
	if not _done:
		alarms -= 1
		_seen = 0.0
		if alarms <= 0:
			_done = true
		else:
			_rest = alarm_rest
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
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(global_position)
	var cap: MeshInstance3D = Deco.mushroom(self, MUSHROOM_COLOR, rng)
	# Late despacio: está cargado.
	var tween: Tween = create_tween().set_loops()
	tween.tween_property(cap, "scale", Vector3(1.08, 0.92, 1.08), 0.6)
	tween.tween_property(cap, "scale", Vector3.ONE, 0.6)


func _build_shade() -> void:
	# Mancha oscura bien visible: ahí no te ven.
	for ring: Array in [[shade_radius + 0.4, 0.25, 0.025], [shade_radius, 0.4, 0.03]]:
		var dark := StandardMaterial3D.new()
		dark.albedo_color = Color(0.02, 0.04, 0.02, ring[1])
		dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		Deco.cylinder(self, ring[0], ring[0], 0.01, Vector3(0, ring[2], 0), dark, Vector3.ZERO, 28)


func _build_tree() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(global_position)
	var giant: bool = kind == &"giant_eye"
	Deco.tree(self, Vector3(3.0, 5.5, 3.0) if giant else Vector3(1.4, 3.2, 1.4), rng, Color(0.2, 0.3, 0.1))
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
	if giant:
		# El ojo gigante, arriba de la copa y mirando a la cámara.
		_eye.scale = Vector3.ONE * 3.2
		_eye.position = Vector3(0, 8.3, 1.8)
		pupil.scale = Vector3.ONE * 3.2
		pupil.position = Vector3(0, 9.0, 2.3)
