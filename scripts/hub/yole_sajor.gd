class_name YoleSajor
extends Node3D
## Yole Sajor, el mapache del mercado negro de Birig Bamba (modelo de prueba del 2026-12-06, a partir del
## diseño aprobado del grupo; se arma con tools/modelos/yole_*.py). NPC quieto: no pelea ni camina.
##
## Animaciones (del brief): Idle y Talk en loop; Offer, Deal y React de una vez, y después vuelve a la
## que estaba en loop. Los yuyos van enganchados a la mano izquierda (BoneAttachment3D de la escena) y
## se ven solo mientras ofrece.
##
## La lógica de la tienda no está acá: el hub le pide talk(), offer(), deal() o react() cuando corresponde.

const OUTLINE_SHADER: Shader = preload("res://assets/shaders/outline.gdshader")
const BLEND := 0.15
const LOOPS: Array[String] = ["Idle", "Talk"]

## Cuánto se queda con la mano estirada al terminar de ofrecer, antes de volver al loop (segundos).
@export var offer_hold: float = 1.5

var _anim: AnimationPlayer
var _yuyos: BoneAttachment3D
## La animación en loop a la que vuelve después de una de una vez (Idle o Talk).
var _loop: String = "Idle"
var _hold_left: float = 0.0


func _ready() -> void:
	_anim = find_child("AnimationPlayer", true, false) as AnimationPlayer
	_yuyos = find_child("Yuyos", true, false) as BoneAttachment3D
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		_add_outline(mesh)
	_place_yuyos()
	if _anim != null:
		for loop: String in LOOPS:
			if _anim.has_animation(loop):
				_anim.get_animation(loop).loop_mode = Animation.LOOP_LINEAR
		_anim.animation_finished.connect(_on_animation_finished)
		_anim.play("Idle")
	_update_yuyos()


func _process(delta: float) -> void:
	if _hold_left > 0.0:
		_hold_left -= delta
		if _hold_left <= 0.0:
			_anim.play(_loop, BLEND)
	_update_yuyos()


## Quieto vigilando (loop).
func idle() -> void:
	_set_loop("Idle")


## Chamuyo mientras habla (loop, hasta que se le pida otra cosa).
func talk() -> void:
	_set_loop("Talk")


## Estira la mano con los yuyos; se queda así `offer_hold` segundos y vuelve al loop.
func offer() -> void:
	_play_once("Offer")


## Cierra el trato con una palmada al bolsón.
func deal() -> void:
	_play_once("Deal")


## Se sorprende o se ofende (por ejemplo, si no te alcanza la plata).
func react() -> void:
	_play_once("React")


## Animación que está mostrando ahora ("" si no tiene).
func current_animation() -> String:
	return _anim.current_animation if _anim != null else ""


func is_showing_yuyos() -> bool:
	return _yuyos != null and _yuyos.visible


func _set_loop(animation: String) -> void:
	_loop = animation
	_hold_left = 0.0
	if _anim != null and _anim.has_animation(animation):
		_anim.play(animation, BLEND)


func _play_once(animation: String) -> void:
	if _anim == null or not _anim.has_animation(animation):
		return
	_hold_left = 0.0
	_anim.play(animation, BLEND)
	_anim.seek(0.0, true)
	_update_yuyos()


func _on_animation_finished(animation: StringName) -> void:
	if animation == &"Offer":
		# Se queda con la mano estirada un rato (la animación termina quieta) y después vuelve.
		_hold_left = maxf(offer_hold, 0.01)
		_anim.play("Offer")
		_anim.seek(_anim.current_animation_length, true)
		_anim.pause()
		return
	if not LOOPS.has(String(animation)):
		_anim.play(_loop, BLEND)


## Los yuyos se ven solo mientras ofrece (incluido el rato que se queda con la mano estirada).
func _update_yuyos() -> void:
	if _yuyos != null:
		_yuyos.visible = _anim != null and _anim.assigned_animation == "Offer" and (_anim.is_playing() or _hold_left > 0.0)


## Los yuyos vienen modelados en la mano en la pose de armado: se corren para que, colgados del hueso
## de la mano, queden en el mismo lugar.
func _place_yuyos() -> void:
	if _yuyos == null:
		return
	var skeleton: Skeleton3D = _yuyos.get_parent() as Skeleton3D
	var model: Node3D = get_node_or_null("Model") as Node3D
	var mesh_root: Node3D = _yuyos.get_child(0) as Node3D if _yuyos.get_child_count() > 0 else null
	if skeleton == null or model == null or mesh_root == null:
		return
	var bone: int = skeleton.find_bone(_yuyos.bone_name)
	if bone < 0:
		return
	# Del espacio del modelo al del esqueleto (el nodo del esqueleto puede tener su propia transformación).
	var skeleton_in_model: Transform3D = Transform3D.IDENTITY
	var node: Node = skeleton
	while node != model and node != null:
		skeleton_in_model = (node as Node3D).transform * skeleton_in_model
		node = node.get_parent()
	mesh_root.transform = (skeleton_in_model * skeleton.get_bone_global_rest(bone)).affine_inverse()


## Contorno de los personajes (como PlayerModel): copia del material con el casco invertido detrás.
func _add_outline(mesh: MeshInstance3D) -> void:
	if mesh.mesh == null:
		return
	for i: int in mesh.mesh.get_surface_count():
		var original := mesh.get_active_material(i) as StandardMaterial3D
		var copy: StandardMaterial3D = original.duplicate() if original != null else StandardMaterial3D.new()
		var outline := ShaderMaterial.new()
		outline.shader = OUTLINE_SHADER
		copy.next_pass = outline
		mesh.set_surface_override_material(i, copy)
