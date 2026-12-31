class_name CrocoWeapon
extends Node
## El arma adaptativa del Croco (2026-12-30, dibujos del grupo): un mismo mecanismo en la mano derecha y
## chapas que cambian según el modo. Las chapas de un modo se cierran sobre el mecanismo, saltan unos
## rayitos y se abren las del otro. Es solo dibujo: daño, alcance y tiempos los pone CrocoKit.

enum Form { SHOTGUN, PISTOL, RIFLE, SNIPER, CANNON }

const PATH := "res://assets/models/characters/croco/croco_arma.glb"
const ARC_SHADER: Shader = preload("res://assets/shaders/fx/weapon_arc.gdshader")
const FLASH_SHADER: Shader = preload("res://assets/shaders/fx/star_flash.gdshader")
## Dónde va en la mano, en el espacio del modelo en reposo (lo imprime tools/modelos/croco/rig.py).
const HAND := Transform3D(Vector3(0.9639, -0.2663, 0.0), Vector3(0.1648, 0.5964, 0.7856),
		Vector3(-0.2092, -0.7572, 0.6188), Vector3(-0.5040, 0.9027, 0.0228))
## Eje del caño: altura sobre el mango. El arma apunta a +Z.
const AXLE := 0.132
## Hasta acá se meten las chapas cuando se cierran.
const HINGE := 0.17
const MORPH_TIME := 0.2
## Piezas de cada modo y para dónde se separan.
const PARTS: Dictionary[Form, Dictionary] = {
	Form.PISTOL: {"Revolver_arriba": Vector3.UP, "Revolver_abajo": Vector3.DOWN},
	Form.SHOTGUN: {"Escopeta_arriba": Vector3.UP, "Escopeta_abajo": Vector3.DOWN, "Escopeta_culata": Vector3.BACK},
	Form.RIFLE: {"Rifle_arriba": Vector3.UP, "Rifle_abajo": Vector3.DOWN, "Rifle_culata": Vector3.BACK},
	Form.SNIPER: {"Franco_arriba": Vector3.UP, "Franco_abajo": Vector3.DOWN, "Rifle_culata": Vector3.BACK},
	Form.CANNON: {"Canon_arriba": Vector3.UP, "Canon_abajo": Vector3.DOWN, "Canon_lados": Vector3.ZERO,
			"Canon_culata": Vector3.BACK, "Canon_aros": Vector3.ZERO},
}
## Con qué modo se hace cada animación (para los menús).
const FORM_OF: Dictionary[StringName, Form] = {&"Shotgun": Form.SHOTGUN, &"Pistol": Form.PISTOL,
		&"Rifle": Form.RIFLE, &"Aim": Form.SNIPER, &"Snipe": Form.SNIPER, &"Rail": Form.CANNON}

var form: Form = Form.PISTOL
## Cuánta electricidad se ve además de la de siempre (cargando el Contrato, tirando el Riel).
var charge: float = 0.0
var _root: Node3D
var _nodes: Dictionary[String, Node3D] = {}
var _muzzles: Dictionary[Form, float] = {}
var _drum: Node3D
var _arcs: Array[MeshInstance3D] = []
var _arc_material: ShaderMaterial
var _flash: MeshInstance3D
var _flash_material: ShaderMaterial
var _flash_left: float = 0.0
var _flash_time: float = 0.08
var _shown: Form = Form.PISTOL
var _morph: float = 1.0
var _kick: float = 0.0
var _pulse: float = 0.0
var _drum_angle: float = 0.0
var _drum_goal: float = 0.0
var _ring_angle: float = 0.0


## Cuelga el arma del modelo. Devuelve los materiales nuevos (para el destello al recibir daño).
func attach(model: PlayerModel) -> Array[StandardMaterial3D]:
	var added: Array[StandardMaterial3D] = []
	var skeletons: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	var scene := load(PATH) as PackedScene
	if skeletons.is_empty() or scene == null:
		return added
	var skeleton := skeletons[0] as Skeleton3D
	var attachment := BoneAttachment3D.new()
	attachment.name = "Arma"
	attachment.bone_name = "hand.R"
	skeleton.add_child(attachment)
	_root = scene.instantiate()
	_root.transform = skeleton.get_bone_global_rest(skeleton.find_bone("hand.R")).affine_inverse() * HAND
	attachment.add_child(_root)
	for mesh: MeshInstance3D in _root.find_children("*", "MeshInstance3D", true, false):
		# Todas las piezas comparten el material.
		if added.is_empty():
			added = model.prepare_extra(mesh)
		for i: int in mesh.mesh.get_surface_count():
			mesh.set_surface_override_material(i, added[0])
		_nodes[String(mesh.name)] = mesh
	for one: Form in PARTS:
		for part: String in PARTS[one]:
			if part.ends_with("_arriba") or part.ends_with("_abajo"):
				var box: AABB = (_nodes[part] as MeshInstance3D).mesh.get_aabb()
				_muzzles[one] = maxf(_muzzles.get(one, 0.0), box.end.z)
	_drum = _nodes["Tambor"]
	_build_energy()
	_show_form(form)
	return added


func _build_energy() -> void:
	_arc_material = ShaderMaterial.new()
	_arc_material.shader = ARC_SHADER
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(0.5, 0.0, 0.0)
	for i: int in 2:
		var arc := MeshInstance3D.new()
		arc.mesh = quad
		arc.material_override = _arc_material
		arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(arc)
		_arcs.append(arc)
	_flash_material = ShaderMaterial.new()
	_flash_material.shader = FLASH_SHADER
	_flash_material.set_shader_parameter("core_color", Color(0.95, 0.99, 1.0))
	_flash_material.set_shader_parameter("edge_color", Color(0.25, 0.62, 1.0))
	_flash_material.set_shader_parameter("pull", 0.25)
	_flash = MeshInstance3D.new()
	_flash.mesh = QuadMesh.new()
	_flash.material_override = _flash_material
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flash.visible = false
	_root.add_child(_flash)


func set_form(next: Form, instant: bool = false) -> void:
	if next == form and not instant:
		return
	form = next
	if _root == null:
		return
	if instant:
		_morph = 1.0
		_show_form(form)
	elif _morph >= 1.0:
		_morph = 0.0
	elif _morph >= 0.5:
		# Se estaba abriendo: se vuelve a cerrar desde donde está.
		_morph = 1.0 - _morph


## Un disparo: retroceso de las chapas, fogonazo y una vuelta de tambor. `strength` 1 = un tiro común.
func fire(strength: float = 1.0) -> void:
	if _root == null:
		return
	# Disparar no espera a que termine de armarse.
	if _morph < 1.0:
		_morph = 1.0
		_show_form(form)
	_kick = 1.0
	_pulse = maxf(_pulse, strength)
	_drum_goal += PI / 3.0
	_flash_time = 0.06 + 0.03 * strength
	_flash_left = _flash_time
	_flash.scale = Vector3.ONE * (0.5 + 0.4 * strength)
	_flash.position = Vector3(0.0, AXLE, _muzzles[form] + 0.06)
	_flash_material.set_shader_parameter("turn", randf() * TAU)


## La boca del arma, en el mundo.
func muzzle() -> Vector3:
	return _root.global_transform * Vector3(0.0, AXLE, _muzzles[form]) if _root != null else Vector3.ZERO


func _show_form(shown: Form) -> void:
	_shown = shown
	for one: Form in PARTS:
		for part: String in PARTS[one]:
			_nodes[part].visible = false
	for part: String in PARTS[shown]:
		_nodes[part].visible = true
	var from: float = 0.245
	var length: float = maxf(_muzzles[shown] - from, 0.1)
	var tall: float = 0.1 if shown != Form.CANNON else 0.3
	for i: int in 2:
		_arcs[i].transform = Transform3D(Basis(Vector3.RIGHT if i == 0 else Vector3.UP, 0.0), Vector3.ZERO)
		var across: Vector3 = Vector3.UP if i == 0 else Vector3.RIGHT
		_arcs[i].transform = Transform3D(Basis(Vector3.BACK * length, across * tall, Vector3.BACK.cross(across)),
				Vector3(0.0, AXLE, from))
	_arc_material.set_shader_parameter("aspect", length / tall)
	_place_parts()


func _process(delta: float) -> void:
	if _root == null or not _root.is_visible_in_tree():
		return
	var moving: bool = _morph < 1.0 or _kick > 0.0
	if _morph < 1.0:
		var before: float = _morph
		_morph = minf(_morph + delta / MORPH_TIME, 1.0)
		if before < 0.5 and _morph >= 0.5:
			_show_form(form)
			_pulse = maxf(_pulse, 0.8)
	_kick = maxf(_kick - delta * 9.0, 0.0)
	_pulse = move_toward(_pulse, 0.0, delta * 5.0)
	if moving:
		_place_parts()
	if not is_equal_approx(_drum_angle, _drum_goal):
		_drum_angle = move_toward(_drum_angle, _drum_goal, delta * 9.0)
		_drum.transform = _around_axle(_drum_angle)
	if _shown == Form.CANNON:
		_ring_angle += delta * (1.5 + 16.0 * charge)
		_nodes["Canon_aros"].transform = _around_axle(_ring_angle) * _open("Canon_aros", Vector3.ZERO)
	var closing: float = 1.0 - absf(_morph * 2.0 - 1.0)
	_arc_material.set_shader_parameter("power", 0.75 + charge * 1.3 + _pulse * 1.6 + closing * 1.4)
	if _flash_left > 0.0:
		_flash_left -= delta
		_flash_material.set_shader_parameter("opacity", clampf(_flash_left / _flash_time * 1.6, 0.0, 1.0))
	_flash.visible = _flash_left > 0.0


func _place_parts() -> void:
	for part: String in PARTS[_shown]:
		if part != "Canon_aros":
			_nodes[part].transform = _open(part, PARTS[_shown][part])


## Dónde va una chapa: metida en el mecanismo (cerrada) o en su lugar, con el salto del disparo.
func _open(_part: String, away: Vector3) -> Transform3D:
	var out: float = clampf(absf(_morph * 2.0 - 1.0), 0.0, 1.0)
	out = 1.0 - pow(1.0 - out, 2.0)
	var size := Vector3(lerpf(0.6, 1.0, out), lerpf(0.6, 1.0, out), lerpf(0.12, 1.0, out))
	var pivot := Vector3(0.0, AXLE, HINGE if away != Vector3.BACK else 0.0)
	var shift: Vector3 = Vector3.ZERO
	if away.y != 0.0:
		shift = away * (0.016 * _kick + 0.05 * sin(out * PI) * float(_morph < 1.0)) + Vector3(0.0, 0.0, -0.03 * _kick)
	return Transform3D(Basis.from_scale(size), pivot - pivot * size + shift)


func _around_axle(angle: float) -> Transform3D:
	var pivot := Vector3(0.0, AXLE, 0.0)
	var turn := Basis(Vector3.BACK, angle)
	return Transform3D(turn, pivot - turn * pivot)
