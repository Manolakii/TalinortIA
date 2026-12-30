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
## Abrir el chaleco (2026-12-30, la tienda en pantalla completa). Son las animaciones de siempre con el
## brazo izquierdo cambiado: van en una biblioteca aparte, armada por código la primera vez.
const COAT := "coat"
## Brazo, antebrazo y mano: hacia dónde apuntan (en el esqueleto: +X su izquierda, +Y arriba, +Z adelante).
const COAT_GRAB: Array[Vector3] = [Vector3(0.6, -0.75, 0.3), Vector3(-0.75, 0.2, 0.65), Vector3(-0.8, 0.3, 0.4)]
const COAT_SWING: Array[Vector3] = [Vector3(0.95, 0.25, 0.4), Vector3(0.8, 0.6, 0.3), Vector3(0.7, 0.7, 0.1)]
const COAT_HOLD: Array[Vector3] = [Vector3(0.8, 0.42, 0.2), Vector3(0.4, 0.92, 0.1), Vector3(0.25, 0.96, 0.05)]
const COAT_BONES: Array[String] = ["upper_arm.L", "forearm.L", "hand.L"]
## Cuándo pega el tirón, desde que empieza (segundos).
const COAT_PULL := 0.42

## Cuánto se queda con la mano estirada al terminar de ofrecer, antes de volver al loop (segundos).
@export var offer_hold: float = 1.5

var _anim: AnimationPlayer
var _yuyos: BoneAttachment3D
## La animación en loop a la que vuelve después de una de una vez (Idle o Talk).
var _loop: String = "Idle"
var _hold_left: float = 0.0
var _coat_open: bool = false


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
	_play_once(COAT + "/Deal" if _coat_open else "Deal")


## Se sorprende o se ofende (por ejemplo, si no te alcanza la plata).
func react() -> void:
	_play_once(COAT + "/React" if _coat_open else "React")


## Se agarra el borde del chaleco y lo abre de un tirón. Queda abierto hasta idle() o talk().
func open_coat() -> void:
	_build_coat()
	if _anim == null or not _anim.has_animation_library(COAT):
		return
	_coat_open = true
	_loop = COAT + "/Opened"
	_play_once(COAT + "/Open")


## Animación que está mostrando ahora ("" si no tiene).
func current_animation() -> String:
	return _anim.current_animation if _anim != null else ""


func is_showing_yuyos() -> bool:
	return _yuyos != null and _yuyos.visible


func _set_loop(animation: String) -> void:
	_loop = animation
	_coat_open = false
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


# --- El chaleco abierto ---

func _build_coat() -> void:
	var skeleton := find_child("Skeleton3D", true, false) as Skeleton3D
	if _anim == null or skeleton == null or _anim.has_animation_library(COAT):
		return
	var idle: Animation = _anim.get_animation("Idle")
	var library := AnimationLibrary.new()
	var open: Animation = _with_arm(skeleton, idle, {0.0: [], 0.26: COAT_GRAB, COAT_PULL - 0.08: COAT_GRAB,
			COAT_PULL + 0.12: COAT_SWING, 0.85: COAT_HOLD}, 0.85)
	open.loop_mode = Animation.LOOP_NONE
	library.add_animation(&"Open", open)
	var opened: Animation = _with_arm(skeleton, idle, {}, idle.length)
	opened.loop_mode = Animation.LOOP_LINEAR
	library.add_animation(&"Opened", opened)
	for source: String in ["Deal", "React"]:
		var animation: Animation = _anim.get_animation(source)
		library.add_animation(source, _with_arm(skeleton, animation, {}, animation.length))
	_anim.add_animation_library(COAT, library)


## Copia de `source` con el brazo izquierdo en otras poses. `keys`: segundo -> direcciones ([] = como en la
## original). Sin `keys`, sostiene el chaleco todo el tiempo.
func _with_arm(skeleton: Skeleton3D, source: Animation, keys: Dictionary, length: float) -> Animation:
	if keys.is_empty():
		for i: int in roundi(length * 12.0) + 1:
			keys[minf(i / 12.0, length)] = COAT_HOLD
	var copy: Animation = source.duplicate(true)
	copy.length = length
	var tracks: Array[int] = []
	for bone: String in COAT_BONES:
		for i: int in copy.get_track_count():
			if copy.track_get_type(i) == Animation.TYPE_ROTATION_3D \
					and String(copy.track_get_path(i).get_concatenated_subnames()) == bone:
				while copy.track_get_key_count(i) > 0:
					copy.track_remove_key(i, 0)
				tracks.append(i)
	if tracks.size() != COAT_BONES.size():
		return copy
	for time: float in keys:
		_pose_from(skeleton, source, time)
		var aims: Array = keys[time]
		for i: int in COAT_BONES.size():
			var bone: int = skeleton.find_bone(COAT_BONES[i])
			if not aims.is_empty():
				skeleton.set_bone_pose_rotation(bone, _aim(skeleton, bone, aims[i]))
			copy.rotation_track_insert_key(tracks[i], time, skeleton.get_bone_pose_rotation(bone))
	return copy


func _pose_from(skeleton: Skeleton3D, source: Animation, time: float) -> void:
	for i: int in source.get_track_count():
		var bone: int = skeleton.find_bone(String(source.track_get_path(i).get_concatenated_subnames()))
		if bone < 0:
			continue
		if source.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			skeleton.set_bone_pose_rotation(bone, source.rotation_track_interpolate(i, time))
		elif source.track_get_type(i) == Animation.TYPE_POSITION_3D:
			skeleton.set_bone_pose_position(bone, source.position_track_interpolate(i, time))


## Giro para que el hueso (que crece por su +Y) apunte hacia `direction`, en el espacio del esqueleto.
func _aim(skeleton: Skeleton3D, bone: int, direction: Vector3) -> Quaternion:
	var above: Basis = skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone)).basis.orthonormalized()
	var rest: Basis = skeleton.get_bone_rest(bone).basis.orthonormalized()
	var local: Vector3 = ((above * rest).inverse() * direction.normalized()).normalized()
	return (rest * Basis(Quaternion(Vector3.UP, local))).get_rotation_quaternion()
