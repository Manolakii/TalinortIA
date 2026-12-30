class_name ThrownGlow
extends Node3D
## Brillo, estela y giro de algo que vuela. Se usa de dos maneras:
##   - Colgado de un proyectil de verdad: ThrownGlow.dress(proyectil, lo_que_gira, estilo, color).
##   - Solo, como dibujo de un golpe que ya pegó (AttackEffects.fly).

const STAR_SHADER: Shader = preload("res://assets/shaders/fx/star_flash.gdshader")

var trail := GlowTrail.new()
var _halo := MeshInstance3D.new()
var _material := ShaderMaterial.new()
var _spinning: Node3D
var _spin: float = 0.0
var _turn: float = 0.0


func _init() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.0
	# El shader lo gira hacia la cámara: la caja tiene que alcanzar para cualquier ángulo.
	_halo.custom_aabb = AABB(Vector3.ONE * -1.5, Vector3.ONE * 3.0)
	_halo.mesh = quad
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material.shader = STAR_SHADER
	_material.set_shader_parameter("pull", 0.25)
	_halo.material_override = _material
	add_child(_halo)
	add_child(trail)


func _ready() -> void:
	set_process(_halo.visible and _spin > 0.0)


## Viste un proyectil. `spinning` es la pieza que da vueltas (null = solo gira el brillo).
static func dress(projectile: Node3D, spinning: Node3D, style: EffectStyle, color: Color,
		brightness: float = 1.0) -> ThrownGlow:
	var glow := ThrownGlow.new()
	projectile.add_child(glow)
	glow.start(style, color, brightness, spinning)
	return glow


func start(style: EffectStyle, color: Color, brightness: float = 1.0, spinning: Node3D = null) -> void:
	var edge: Color = AttackEffects.LIMITS.safe_color(color)
	var core: Color = style.core_color.lerp(edge, 0.12)
	_material.set_shader_parameter("core_color", core)
	_material.set_shader_parameter("edge_color", edge)
	_material.set_shader_parameter("core_glow", style.core_glow * brightness)
	_halo.scale = Vector3.ONE * style.bolt_size * 0.5
	_halo.visible = true
	_spinning = spinning
	_spin = style.bolt_spin * TAU
	_turn = 0.0
	trail.paint(core, edge, style.core_glow * brightness)
	trail.follow(self, Vector3.ZERO, style.trail_width, style.trail_time)
	set_process(true)


## Se apaga el brillo; la estela termina de deshacerse sola.
func stop() -> void:
	_halo.visible = false
	trail.stop()
	set_process(false)


func is_busy() -> bool:
	return _halo.visible or trail.is_busy()


func _process(delta: float) -> void:
	_turn = fmod(_turn + _spin * delta, TAU)
	_material.set_shader_parameter("turn", _turn)
	if is_instance_valid(_spinning):
		_spinning.rotate_object_local(Vector3.UP, _spin * delta)
