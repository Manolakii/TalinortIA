class_name GlowTrail
extends MeshInstance3D
## Estela que sigue a un punto y se afina hacia atrás: proyectiles, arrojadizos y dashes.
## Queda suelta en el mundo: cuando deja de seguir, lo que falta se apaga solo.

const SHADER: Shader = preload("res://assets/shaders/fx/glow_trail.gdshader")
const MAX_SAMPLES := 24
## Un salto más largo que esto entre dos cuadros es un teletransporte: la estela arranca de nuevo.
const JUMP := 4.0

var _target: Node3D
var _offset: Vector3 = Vector3.ZERO
var _left: float = 0.0
var _width: float = 0.3
var _lifetime: float = 0.16
var _points := PackedVector3Array()
var _ages := PackedFloat32Array()
var _mesh := ImmediateMesh.new()
var _material := ShaderMaterial.new()


func _init() -> void:
	top_level = true
	mesh = _mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_material.shader = SHADER
	material_override = _material


func _ready() -> void:
	set_process(false)


## Sigue a `target` durante `seconds` (o hasta stop()).
func follow(target: Node3D, offset: Vector3, width: float, lifetime: float, seconds: float = INF) -> void:
	_target = target
	_offset = offset
	_width = width
	_lifetime = maxf(lifetime, 0.01)
	_left = seconds
	_points.clear()
	_ages.clear()
	_mesh.clear_surfaces()
	global_transform = Transform3D.IDENTITY
	set_process(true)


func paint(core: Color, edge: Color, core_glow: float, opacity: float = 0.85) -> void:
	_material.set_shader_parameter("core_color", core)
	_material.set_shader_parameter("edge_color", edge)
	_material.set_shader_parameter("core_glow", core_glow)
	_material.set_shader_parameter("opacity", opacity)


## Un pedacito quieto que se borra solo, para dibujarlo una vez durante la carga.
func draw_sample(at: Vector3) -> void:
	follow(null, Vector3.ZERO, 0.3, 0.2, 0.0)
	_points = [at, at + Vector3.RIGHT]
	_ages = [0.0, 0.0]


func stop() -> void:
	_left = 0.0


func is_busy() -> bool:
	return is_processing()


func _process(delta: float) -> void:
	for i: int in _ages.size():
		_ages[i] += delta
	while not _ages.is_empty() and (_ages[0] > _lifetime or _ages.size() > MAX_SAMPLES):
		_ages.remove_at(0)
		_points.remove_at(0)
	if _left > 0.0 and is_instance_valid(_target) and _target.is_inside_tree():
		_left -= delta
		var at: Vector3 = _target.get_global_transform_interpolated().origin + _offset
		if not _points.is_empty() and _points[-1].distance_to(at) > JUMP:
			_points.clear()
			_ages.clear()
		if _points.is_empty() or _points[-1].distance_to(at) > 0.02:
			_points.append(at)
			_ages.append(0.0)
	elif _points.is_empty():
		_mesh.clear_surfaces()
		_target = null
		set_process(false)
		return
	_rebuild()


func _rebuild() -> void:
	_mesh.clear_surfaces()
	var camera: Camera3D = get_viewport().get_camera_3d()
	if _points.size() < 2 or camera == null:
		return
	var view: Vector3 = camera.global_basis.z
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in _points.size():
		var along: Vector3 = _points[mini(i + 1, _points.size() - 1)] - _points[maxi(i - 1, 0)]
		var fresh: float = 1.0 - _ages[i] / _lifetime
		var across: Vector3 = along.cross(view).normalized() * _width * 0.5 * lerpf(0.25, 1.0, fresh)
		_mesh.surface_set_uv(Vector2(fresh, 0.0))
		_mesh.surface_add_vertex(_points[i] - across)
		_mesh.surface_set_uv(Vector2(fresh, 1.0))
		_mesh.surface_add_vertex(_points[i] + across)
	_mesh.surface_end()
