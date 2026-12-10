class_name BladeTrail
extends MeshInstance3D
## Estela del filo de un arma al cortar (2026-12-09): una cinta que sigue la base y la punta de
## la hoja durante el corte y se desvanece enseguida. Va suelta en el mundo (top_level) para que
## quede atrás cuando la hoja avanza.

## Cuánto dura cada tramo de la estela antes de desaparecer.
var lifetime: float = 0.13

var base: Node3D
var tip: Node3D
var color := Color(1, 1, 1, 0.8)
## Opacidad del borde de la base respecto de la punta (0 = la base no se ve).
var base_alpha: float = 0.0
var _left: float = 0.0
## Muestras: [base, punta, edad].
var _samples: Array[Array] = []
var _mesh := ImmediateMesh.new()


func _ready() -> void:
	top_level = true
	mesh = _mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	material_override = material


## Deja estela durante `seconds` (lo que dura el corte).
func swing(seconds: float) -> void:
	_left = maxf(_left, seconds)


## Deja de dejar estela (lo que ya está se desvanece solo).
func stop() -> void:
	_left = 0.0


func _process(delta: float) -> void:
	global_transform = Transform3D.IDENTITY
	for sample: Array in _samples:
		sample[2] += delta
	while not _samples.is_empty() and _samples[0][2] > lifetime:
		_samples.pop_front()
	if _left > 0.0:
		_left -= delta
		if base != null and tip != null and base.is_visible_in_tree():
			_samples.append([base.global_position, tip.global_position, 0.0])
	_rebuild()


func _rebuild() -> void:
	_mesh.clear_surfaces()
	if _samples.size() < 2:
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for sample: Array in _samples:
		var fade: float = 1.0 - sample[2] / lifetime
		# Más fuerte en la punta que en la base.
		_mesh.surface_set_color(Color(color, color.a * fade * base_alpha))
		_mesh.surface_add_vertex(sample[0])
		_mesh.surface_set_color(Color(color, color.a * fade))
		_mesh.surface_add_vertex(sample[1])
	_mesh.surface_end()
