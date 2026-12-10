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
## En la mano, el cañón sigue al brazo (para abajo en reposo): al levantar el brazo para
## disparar, apunta para adelante.
const SMG_HAND := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.392, 0.86, 0.03))
const SMG_HIP := Transform3D(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0),
		Vector3(0.0, -1.0, 0.0), Vector3(-0.205, 0.97, 0.02))

# Efectos (2026-12-09), en el espacio de cada arma o del modelo, como las posiciones de arriba.
## Base y punta del filo de la katana (la hoja va de 0,16 a 0,9 sobre su +Y).
const BLADE_BASE := Vector3(0.0, 0.3, 0.0)
const BLADE_TIP := Vector3(0.0, 0.89, 0.0)
## Boca del cañón y ventana de los casquillos del subfusil (el cañón apunta a +Z).
const MUZZLE := Vector3(0.0, 0.07, 0.24)
const EJECT := Vector3(0.03, 0.08, 0.04)
## Cuánto se ve el fogonazo de cada disparo.
const FLASH_TIME := 0.05
const FLASH_COLOR := Color(1.0, 0.95, 0.75)
const CASING_COLOR := Color(0.72, 0.6, 0.4)
## Sombra consumida: ojos (sobre el hueso de la cabeza) y garras (humo violeta).
const EYES := [Vector3(0.034, 1.69, 0.097), Vector3(-0.034, 1.69, 0.097)]
const EYE_COLOR := Color(1.0, 0.23, 0.23)
const CLAWS := {"hand.L": Vector3(0.39, 0.88, 0.015), "hand.R": Vector3(-0.39, 0.88, 0.015)}
const SMOKE_COLOR := Color(0.42, 0.2, 0.62, 0.55)

## Por cada modelo: las piezas que se prenden y apagan.
var _sets: Array[Dictionary] = []
var _katana_left: float = 0.0
var _smg_left: float = 0.0
var _flash_left: float = 0.0
var _casings_left: float = 0.0
## Color de la estela (el del jugador, aclarado).
var trail_color := Color(0.85, 0.9, 1.0, 0.8)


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
	# Estela del filo: dos marcas en la hoja y la cinta suelta en el mundo.
	var katana: Node3D = parts["katana_hand"]
	var trail := BladeTrail.new()
	trail.base = _marker(katana, BLADE_BASE)
	trail.tip = _marker(katana, BLADE_TIP)
	trail.color = trail_color
	model.add_child(trail)
	parts["trail"] = trail
	# Fogonazo y casquillos del subfusil.
	var smg: Node3D = parts["smg_hand"]
	var flash := MeshInstance3D.new()
	var flash_mesh := SphereMesh.new()
	flash_mesh.radius = 0.07
	flash_mesh.height = 0.2
	flash.mesh = flash_mesh
	flash.rotation.x = PI / 2.0
	flash.position = MUZZLE + Vector3(0.0, 0.0, 0.08)
	flash.material_override = _glow_material(FLASH_COLOR, 6.0)
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash.visible = false
	smg.add_child(flash)
	parts["flash"] = flash
	var casings := _casings()
	casings.position = EJECT
	smg.add_child(casings)
	parts["casings"] = casings
	# Las armas también llevan el contorno y destellan al recibir daño.
	for attachment: Node in skeleton.find_children("Arma_*", "BoneAttachment3D", false, false):
		for mesh: MeshInstance3D in attachment.find_children("*", "MeshInstance3D", true, false):
			added.append_array(model.prepare_extra(mesh))
	_sets.append(parts)
	_refresh()
	return added


func _hang(skeleton: Skeleton3D, bone: String, path: String, placed: Transform3D) -> Node3D:
	var scene := load(path) as PackedScene
	var weapon: Node3D = scene.instantiate() if scene != null else Node3D.new()
	return _hang_node(skeleton, bone, weapon, placed, "Arma_%s_%s" % [bone, path.get_file().get_basename()])


## Cuelga un nodo de un hueso, en una posición dada en el espacio del modelo (pose de reposo).
func _hang_node(skeleton: Skeleton3D, bone: String, node: Node3D, placed: Transform3D, label: String) -> Node3D:
	var attachment := BoneAttachment3D.new()
	attachment.name = label
	attachment.bone_name = bone
	skeleton.add_child(attachment)
	var bone_index: int = skeleton.find_bone(bone)
	var rest := skeleton.get_bone_global_rest(bone_index) if bone_index >= 0 else Transform3D.IDENTITY
	node.transform = rest.affine_inverse() * placed
	attachment.add_child(node)
	return node


func _marker(parent: Node3D, at: Vector3) -> Node3D:
	var marker := Node3D.new()
	marker.position = at
	parent.add_child(marker)
	return marker


func _glow_material(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


## Casquillos: salen por el costado del subfusil y caen (quedan sueltos en el mundo).
func _casings() -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.emitting = false
	particles.amount = 8
	particles.lifetime = 0.55
	particles.local_coords = false
	particles.direction = Vector3(1.0, 1.0, -0.3)
	particles.spread = 20.0
	particles.initial_velocity_min = 1.6
	particles.initial_velocity_max = 2.4
	particles.gravity = Vector3(0, -12, 0)
	particles.angular_velocity_min = -720.0
	particles.angular_velocity_max = 720.0
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.017
	mesh.bottom_radius = 0.017
	mesh.height = 0.055
	mesh.radial_segments = 6
	mesh.rings = 0
	var material := StandardMaterial3D.new()
	material.albedo_color = CASING_COLOR
	material.metallic = 0.7
	material.roughness = 0.35
	mesh.material = material
	particles.mesh = mesh
	return particles


## Sombra consumida: ojos rojos encendidos y humo violeta saliendo de las garras. Se cuelgan del
## modelo de la Posesión, así que solo se ven mientras está poseído.
func add_shadow_fx(model: PlayerModel) -> void:
	var skeletons: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return
	var skeleton := skeletons[0] as Skeleton3D
	for i: int in EYES.size():
		var eye := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.016
		sphere.height = 0.022
		sphere.radial_segments = 10
		sphere.rings = 5
		eye.mesh = sphere
		eye.material_override = _glow_material(EYE_COLOR, 5.0)
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hang_node(skeleton, "head", eye, Transform3D(Basis.IDENTITY, EYES[i]), "Fx_ojo_%d" % i)
	for bone: String in CLAWS:
		_hang_node(skeleton, bone, _smoke(), Transform3D(Basis.IDENTITY, CLAWS[bone]), "Fx_humo_%s" % bone)


func _smoke() -> CPUParticles3D:
	var smoke := CPUParticles3D.new()
	smoke.amount = 14
	smoke.lifetime = 0.9
	smoke.local_coords = false
	smoke.direction = Vector3.UP
	smoke.spread = 35.0
	smoke.initial_velocity_min = 0.2
	smoke.initial_velocity_max = 0.5
	smoke.gravity = Vector3(0, 0.8, 0)
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 0.07
	smoke.scale_amount_min = 0.6
	smoke.scale_amount_max = 1.0
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.5))
	grow.add_point(Vector2(1.0, 1.4))
	smoke.scale_amount_curve = grow
	smoke.color = SMOKE_COLOR
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	smoke.color_ramp = fade
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * 0.16
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	# Bocanada redonda y suave (no un cuadrado).
	var puff := GradientTexture2D.new()
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(0.5, 0.0)
	puff.width = 64
	puff.height = 64
	var soft := Gradient.new()
	soft.set_color(0, Color(1, 1, 1, 1))
	soft.set_color(1, Color(1, 1, 1, 0))
	puff.gradient = soft
	material.albedo_texture = puff
	mesh.material = material
	smoke.mesh = mesh
	return smoke


## Saca la katana un rato (los cortes).
func draw_katana(seconds: float = HOLSTER_AFTER) -> void:
	_katana_left = maxf(_katana_left, seconds)
	_refresh()


## Deja la estela del filo durante el corte.
func swing_trail(seconds: float) -> void:
	for parts: Dictionary in _sets:
		(parts["trail"] as BladeTrail).swing(seconds)


## Un disparo: fogonazo en la boca del cañón y un casquillo que sale volando.
func shot_fx() -> void:
	_flash_left = FLASH_TIME
	_casings_left = 0.12
	for parts: Dictionary in _sets:
		(parts["flash"] as Node3D).visible = true
		(parts["casings"] as CPUParticles3D).emitting = true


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
	_update_shot_fx(delta)
	if _katana_left <= 0.0 and _smg_left <= 0.0:
		return
	var before: bool = _katana_left > 0.0
	var before_smg: bool = _smg_left > 0.0
	_katana_left = maxf(_katana_left - delta, 0.0)
	_smg_left = maxf(_smg_left - delta, 0.0)
	if before != (_katana_left > 0.0) or before_smg != (_smg_left > 0.0):
		_refresh()


func _update_shot_fx(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			for parts: Dictionary in _sets:
				(parts["flash"] as Node3D).visible = false
	if _casings_left > 0.0:
		_casings_left -= delta
		if _casings_left <= 0.0:
			for parts: Dictionary in _sets:
				(parts["casings"] as CPUParticles3D).emitting = false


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
