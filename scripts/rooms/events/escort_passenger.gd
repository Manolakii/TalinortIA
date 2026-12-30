class_name EscortPassenger
extends Node3D
## Un Talinorteano de los que van en la carreta (2026-12-30). Es el mismo modelo que los cegados (KayKit),
## pero despierto: sin armas, con sus colores y sentado. Salta cuando habla, festeja al llegar y sale
## corriendo si rompen la carreta.

const MODEL: PackedScene = preload("res://assets/models/kaykit/characters/Barbarian.glb")
const HEIGHT_SCALE := 0.62
const HIDDEN: Array[String] = ["1H_Axe_Offhand", "Barbarian_Round_Shield", "1H_Axe", "2H_Axe", "Barbarian_Cape"]

## Cada asiento: dónde apoya los pies, hacia dónde mira, qué más se le saca y de qué tono va.
const SEATS: Array[Dictionary] = [
	{"at": Vector3(0.0, 0.8, 1.02), "turn": 0.0, "without": ["Mug"], "tint": Color(1.0, 0.94, 0.86)},
	{"at": Vector3(-0.4, 0.8, 0.0), "turn": 0.35, "without": ["Barbarian_Hat"], "tint": Color(0.92, 0.98, 0.84)},
	{"at": Vector3(0.4, 0.8, 0.0), "turn": -0.3, "without": ["Mug"], "tint": Color(0.98, 0.86, 0.8)},
]

var _anim: AnimationPlayer
var _hop: Tween
var _seat_y: float


## Lo sienta y devuelve sus materiales.
func sit(seat: int) -> Array[StandardMaterial3D]:
	var data: Dictionary = SEATS[seat]
	position = data["at"]
	rotation.y = data["turn"]
	_seat_y = position.y
	scale = Vector3.ONE * HEIGHT_SCALE
	var model: Node3D = MODEL.instantiate()
	add_child(model)
	_anim = model.find_children("*", "AnimationPlayer", true, false)[0]
	for loop: String in ["Sit_Chair_Idle", "Cheer", "Running_A"]:
		_anim.get_animation(loop).loop_mode = Animation.LOOP_LINEAR
	_anim.play("Sit_Chair_Idle")
	# Cada uno a su ritmo.
	_anim.seek(seat * 0.6, true)
	return EnemyModel.paint(model, data["tint"], PackedStringArray(HIDDEN + Array(data["without"], TYPE_STRING, &"", null)))


func talk() -> void:
	if _hop != null:
		_hop.kill()
	position.y = _seat_y
	_hop = create_tween()
	for i: int in 2:
		_hop.tween_property(self, "position:y", _seat_y + 0.14, 0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		_hop.tween_property(self, "position:y", _seat_y, 0.12).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


## Llegaron: se paran arriba de la carreta a festejar.
func celebrate() -> void:
	if _hop != null:
		_hop.kill()
	position.y = _seat_y - 0.05
	_anim.play("Cheer", 0.2)


## Rompieron la carreta: salta al piso y se va corriendo. `side`: -1 izquierda, 1 derecha.
func run_away(cart: Node3D, side: float, delay: float) -> void:
	if _hop != null:
		_hop.kill()
	reparent(cart)
	var out := Vector3(side, 0.0, 0.45).normalized()
	rotation = Vector3(0.0, atan2(out.x, out.z), 0.0)
	var land: Vector3 = Vector3(position.x, 0.0, position.z) + out * 1.6
	_anim.play("Running_A", 0.1, 1.3)
	var escape: Tween = create_tween()
	escape.tween_interval(delay)
	escape.tween_property(self, "position", land, 0.3)
	escape.tween_property(self, "position", land + out * 16.0, 3.0)
	escape.tween_callback(queue_free)
