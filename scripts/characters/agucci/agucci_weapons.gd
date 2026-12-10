class_name AgucciWeapons
extends Node
## Las armas de Agucci colgadas de los huesos del modelo (2026-12-09, brief "Armas de Agucci"):
## la vaina cruzada en la espalda (mango sobre el hombro derecho), la katana enfundada o en la
## mano derecha cuando corta, y el subfusil en la cadera derecha o en la mano izquierda cuando
## dispara. Mismo armado en los dos modelos (el normal y la Sombra consumida: mismo esqueleto).
## Las posiciones salen de ubicar las armas sobre el modelo en Blender (tools/modelos/agucci_weapons.py).

const KATANA_PATH := "res://assets/models/characters/agucci/katana_prueba.glb"
const SCABBARD_PATH := "res://assets/models/characters/agucci/vaina_prueba.glb"
const SMG_PATH := "res://assets/models/characters/agucci/subfusil_prueba.glb"
## Después de usar un arma, cuánto tarda en guardarla.
const HOLSTER_AFTER := 1.6

## Dónde va cada arma, en el espacio del modelo (glTF: +Y arriba, el personaje mira a +Z) con
## el esqueleto en pose de reposo. Salen de los objetos Prev_* de art_src/agucci_prueba.blend;
## cada arma se cuelga de su hueso y se compensa la pose de reposo del hueso al colgarla.
const SCABBARD_BACK := Transform3D(Vector3(0.7431, 0.6691, 0.0), Vector3(-0.6691, 0.7431, 0.0),
		Vector3(0.0, 0.0, 1.0), Vector3(0.0, 1.12, -0.3))
const KATANA_BACK := Transform3D(Vector3(-0.7431, -0.6691, 0.0), Vector3(0.6691, -0.7431, 0.0),
		Vector3(0.0, 0.0, 1.0), Vector3(-0.3613, 1.5213, -0.3))
const KATANA_HAND := Transform3D(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0),
		Vector3(0.0, -1.0, 0.0), Vector3(-0.392, 0.885, 0.03))
const SMG_HAND := Transform3D(Basis.IDENTITY, Vector3(0.392, 0.885, 0.03))
const SMG_HIP := Transform3D(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0),
		Vector3(0.0, -1.0, 0.0), Vector3(-0.205, 0.97, 0.02))

## Por cada modelo: las piezas que se prenden y apagan.
var _sets: Array[Dictionary] = []
var _katana_left: float = 0.0
var _smg_left: float = 0.0


## Cuelga las armas de un modelo. Devuelve los materiales nuevos (para el destello al recibir
## daño); vacío si el modelo no tiene esqueleto.
func attach(model: PlayerModel) -> Array[StandardMaterial3D]:
	var added: Array[StandardMaterial3D] = []
	var skeletons: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return added
	var skeleton := skeletons[0] as Skeleton3D
	var parts := {
		"katana_back": _hang(skeleton, "chest", KATANA_PATH, KATANA_BACK),
		"katana_hand": _hang(skeleton, "hand.R", KATANA_PATH, KATANA_HAND),
		"smg_hand": _hang(skeleton, "hand.L", SMG_PATH, SMG_HAND),
		"smg_hip": _hang(skeleton, "hips", SMG_PATH, SMG_HIP),
	}
	_hang(skeleton, "chest", SCABBARD_PATH, SCABBARD_BACK)
	# Las armas también llevan el contorno y destellan al recibir daño.
	for attachment: Node in skeleton.find_children("Arma_*", "BoneAttachment3D", false, false):
		for mesh: MeshInstance3D in attachment.find_children("*", "MeshInstance3D", true, false):
			added.append_array(model.prepare_extra(mesh))
	_sets.append(parts)
	_refresh()
	return added


func _hang(skeleton: Skeleton3D, bone: String, path: String, placed: Transform3D) -> Node3D:
	var attachment := BoneAttachment3D.new()
	attachment.name = "Arma_%s_%s" % [bone, path.get_file().get_basename()]
	attachment.bone_name = bone
	skeleton.add_child(attachment)
	var bone_index: int = skeleton.find_bone(bone)
	var rest := skeleton.get_bone_global_rest(bone_index) if bone_index >= 0 else Transform3D.IDENTITY
	var scene := load(path) as PackedScene
	var weapon: Node3D = scene.instantiate() if scene != null else Node3D.new()
	weapon.transform = rest.affine_inverse() * placed
	attachment.add_child(weapon)
	return weapon


## Saca la katana un rato (los cortes).
func draw_katana(seconds: float = HOLSTER_AFTER) -> void:
	_katana_left = maxf(_katana_left, seconds)
	_refresh()


## Saca el subfusil un rato (la ráfaga).
func draw_smg(seconds: float = HOLSTER_AFTER) -> void:
	_smg_left = maxf(_smg_left, seconds)
	_refresh()


## Guarda todo ya (por ejemplo, al entrar en Posesión: pelea con las garras).
func holster() -> void:
	_katana_left = 0.0
	_smg_left = 0.0
	_refresh()


func _process(delta: float) -> void:
	if _katana_left <= 0.0 and _smg_left <= 0.0:
		return
	var before: bool = _katana_left > 0.0
	var before_smg: bool = _smg_left > 0.0
	_katana_left = maxf(_katana_left - delta, 0.0)
	_smg_left = maxf(_smg_left - delta, 0.0)
	if before != (_katana_left > 0.0) or before_smg != (_smg_left > 0.0):
		_refresh()


func katana_drawn() -> bool:
	return _katana_left > 0.0


func smg_drawn() -> bool:
	return _smg_left > 0.0


func _refresh() -> void:
	for parts: Dictionary in _sets:
		(parts["katana_back"] as Node3D).visible = _katana_left <= 0.0
		(parts["katana_hand"] as Node3D).visible = _katana_left > 0.0
		(parts["smg_hip"] as Node3D).visible = _smg_left <= 0.0
		(parts["smg_hand"] as Node3D).visible = _smg_left > 0.0
