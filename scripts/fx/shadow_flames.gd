class_name ShadowFlames
extends MultiMeshInstance3D
## Un grupo de llamas de sombra repartidas en un círculo (el fuego del Chamán y los cegados que acelera).
## Prenden de golpe y se apagan achicándose. Todas en una sola malla.

const SHADER: Shader = preload("res://assets/shaders/fx/shadow_flame.gdshader")
const LIGHT_TIME := 0.25

static var _quad: QuadMesh

var _material: ShaderMaterial


## `height`: alto de las llamas del medio (las del borde son más bajas).
static func make(radius: float, count: int, height: float) -> ShadowFlames:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2.ONE
		_quad.center_offset = Vector3(0, 0.5, 0)
	var flames := ShadowFlames.new()
	flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flames._material = ShaderMaterial.new()
	flames._material.shader = SHADER
	flames._material.set_shader_parameter("life", 0.0)
	flames.material_override = flames._material
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = _quad
	many.instance_count = count
	for i: int in count:
		# En espiral: quedan parejas sin amontonarse.
		var far: float = sqrt((i + 0.5) / count)
		var angle: float = i * 2.39996 + randf_range(-0.25, 0.25)
		var tall: float = height * lerpf(1.0, 0.55, far) * randf_range(0.85, 1.15)
		var basis := Basis.from_scale(Vector3(tall * 0.8, tall, 1.0))
		many.set_instance_transform(i, Transform3D(basis, Vector3(cos(angle), 0.0, sin(angle)) * far * radius))
		many.set_instance_custom_data(i, Color(randf(), randf(), 0, 0))
	flames.multimesh = many
	flames.custom_aabb = AABB(Vector3(-radius - 1, 0, -radius - 2), Vector3(radius * 2 + 2, height * 2, radius * 2 + 3))
	return flames


func _ready() -> void:
	create_tween().tween_property(_material, "shader_parameter/life", 1.0, LIGHT_TIME) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Se apagan en `time` segundos y se borran.
func put_out(time: float = 0.5) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_material, "shader_parameter/life", 0.0, time).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)
