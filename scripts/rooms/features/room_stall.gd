class_name RoomStall
extends StaticBody3D
## Puesto del Mercado abandonado (2026-12-09): mostrador con toldo que choca como una pared. Con
## unos golpes se rompe y quedan tiradas vasijas que siempre traen oro.

const CLOTHS: Array[Color] = [Color(0.55, 0.42, 0.3), Color(0.38, 0.45, 0.35), Color(0.5, 0.36, 0.4)]

@export var hits_needed: int = 3
@export var vases: int = 2
@export var size: Vector3 = Vector3(3.0, 1.1, 1.6)

var _hits: int = 0
var _broken: bool = false
var _visual: Node3D
var _hurtbox: Hurtbox


## Lo que se le puede pedir desde otra compu (NetRoom).
const NET_METHODS: Array[StringName] = [&"take_blow"]


func _ready() -> void:
	add_to_group(RoomNav.GROUP)
	add_to_group(&"breakables")
	collision_layer = 512
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, 1.6, size.z)
	shape.shape = box
	shape.position.y = 0.8
	add_child(shape)
	_hurtbox = Hurtbox.new()
	_hurtbox.team = DamageInfo.Team.ENEMIES
	_hurtbox.radius = size.x * 0.5
	_hurtbox.height = 1.6
	_hurtbox.is_prop = true
	add_child(_hurtbox)
	_visual = Node3D.new()
	add_child(_visual)
	_build()


func _build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(global_position)
	var wood := Deco.material(Color(0.5, 0.34, 0.19), 0.9, 0.2, 2.0)
	var dark := Deco.material(Color(0.32, 0.21, 0.11), 0.9, 0.2, 2.0)
	var cloth_color: Color = CLOTHS[rng.randi_range(0, CLOTHS.size() - 1)]
	var cloth := Deco.material(cloth_color, 1.0, 0.12, 0.8)
	var stripe := Deco.material(cloth_color.lightened(0.35), 1.0, 0.12, 0.8)
	# Mostrador.
	Deco.box(_visual, Vector3(size.x, size.y, size.z * 0.7), Vector3(0, size.y * 0.5, 0), wood)
	Deco.box(_visual, Vector3(size.x + 0.2, 0.1, size.z * 0.8), Vector3(0, size.y + 0.05, 0), dark)
	# Postes y toldo a rayas, caído de un lado.
	for sx: float in [-1.0, 1.0]:
		Deco.box(_visual, Vector3(0.14, 2.4, 0.14), Vector3(sx * size.x * 0.48, 1.2, -size.z * 0.4), dark)
	var awning := Node3D.new()
	awning.position = Vector3(0, 2.35, -size.z * 0.35)
	awning.rotation = Vector3(0.45, 0, rng.randf_range(-0.15, 0.15))
	_visual.add_child(awning)
	var stripes: int = 5
	for i: int in stripes:
		var w: float = size.x / stripes
		Deco.box(awning, Vector3(w, 0.05, size.z * 1.1), Vector3(-size.x * 0.5 + (i + 0.5) * w, 0, size.z * 0.5),
				cloth if i % 2 == 0 else stripe)
	# Mercadería: vasijas y bolsas arriba del mostrador.
	var clay := Deco.material(Vase.CLAY, 0.85, 0.15, 1.5)
	for i: int in 3:
		var x: float = rng.randf_range(-size.x * 0.4, size.x * 0.4)
		Deco.blob(_visual, 0.2, 1.1, Vector3(x, size.y + 0.25, rng.randf_range(-0.2, 0.2)), clay)


func is_targetable() -> bool:
	return not _broken


func receive_hit(info: DamageInfo) -> bool:
	if _broken or info.attacker_team != DamageInfo.Team.PLAYERS:
		return false
	if Net.room.hit_counts(self, info, &"take_blow"):
		take_blow()
	return true


func take_blow() -> void:
	if _broken:
		return
	_hits += 1
	Sound.play("hit_2", -6.0)
	Fx.ring_burst(get_parent(), global_position + Vector3.UP * 0.6, 1.2, Color(0.6, 0.45, 0.3), 0.2)
	var shake: Tween = create_tween()
	_visual.position = Vector3(0.08, 0, 0)
	shake.tween_property(_visual, "position", Vector3.ZERO, 0.12)
	if _hits >= hits_needed:
		smash()


func smash() -> void:
	if _broken:
		return
	_broken = true
	collision_layer = 0
	remove_from_group(RoomNav.GROUP)
	_hurtbox.queue_free()
	Sound.play("vase")
	Events.camera_shake_requested.emit(0.15)
	for i: int in vases:
		var vase := Vase.new()
		vase.rich = true
		vase.position = RoomGround.nearest(self, position + Vector3((i - (vases - 1) * 0.5) * 1.3, 0, size.z * 0.5 + 0.8))
		get_parent().add_child.call_deferred(vase)
	# Quedan tablas tiradas.
	var wood := Deco.material(Color(0.5, 0.34, 0.19), 0.9, 0.2, 2.0)
	_visual.queue_free()
	_visual = Node3D.new()
	add_child(_visual)
	for i: int in 5:
		Deco.box(_visual, Vector3(randf_range(0.8, 1.6), 0.08, 0.25), Vector3(randf_range(-1.2, 1.2), 0.05, randf_range(-0.5, 0.5)),
				wood, Vector3(0, randf() * TAU, randf_range(-0.1, 0.1)))


## Para que los enemigos lo rodeen (RoomNav).
func avoid_direction(from: Vector3, dir: Vector3, prefer: float) -> Vector3:
	if _broken:
		return dir
	return RoomNav.avoid_box(self, Vector2(size.x, size.z) * 0.5, from, dir, prefer)
