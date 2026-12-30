class_name GlowBeam
extends MeshInstance3D
## Cinta recta que brilla: rayos (Tiro por Contrato, Riel, tajos de sombra) y la cola de los tiros.
## Es un solo cuadrado que el shader gira hacia la cámara: no arma mallas por cuadro.

const SHADER: Shader = preload("res://assets/shaders/fx/glow_ribbon.gdshader")

static var _quad: QuadMesh

var material: ShaderMaterial


func _init(shared: ShaderMaterial = null) -> void:
	if _quad == null:
		_quad = QuadMesh.new()
		# De X = -1 (cola) a X = 0 (punta).
		_quad.center_offset = Vector3(-0.5, 0.0, 0.0)
	mesh = _quad
	top_level = true
	visible = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 2.0
	material = shared if shared != null else make_material(0.0)
	material_override = material


static func make_material(comet: float) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = SHADER
	made.set_shader_parameter("comet", comet)
	return made


## `head` es la punta; la cinta va `length` metros para atrás de `direction`.
func place(head: Vector3, direction: Vector3, length: float, width: float) -> void:
	var along: Vector3 = direction.normalized()
	var other: Vector3 = Vector3.RIGHT if absf(along.y) > 0.9 else Vector3.UP
	var across: Vector3 = along.cross(other).normalized()
	global_transform = Transform3D(Basis(along * maxf(length, 0.01), across * width, along.cross(across) * width), head)


## Rayo que sale de `from`.
func place_from(from: Vector3, direction: Vector3, length: float, width: float) -> void:
	place(from + direction.normalized() * length, direction, length, width)


func paint(style: EffectStyle, color: Color, brightness: float) -> void:
	paint_material(material, style, color, brightness)


static func paint_material(target: ShaderMaterial, style: EffectStyle, color: Color, brightness: float) -> void:
	var edge: Color = AttackEffects.LIMITS.safe_color(color)
	target.set_shader_parameter("edge_color", Color(edge, 1.0))
	target.set_shader_parameter("core_color", style.core_color.lerp(edge, 0.12))
	target.set_shader_parameter("core_glow", style.core_glow * brightness)
