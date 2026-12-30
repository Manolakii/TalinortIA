class_name ChestAura
extends Node3D
## Aura dorada alrededor de un cofre que se puede abrir: halo en el piso, velo de luz y chispitas que
## suben (pedido del grupo, 2026-12-30). Es igual en todos los cofres, también en el que muerde: no lo
## delata. Los números están en data/visual/chest_aura.tres.

const STYLE: ChestAuraStyle = preload("res://data/visual/chest_aura.tres")
const SHADER: Shader = preload("res://assets/shaders/fx/chest_aura.gdshader")

var is_on: bool = false
var _materials: Array[ShaderMaterial] = []
var _light: OmniLight3D
var _sparkles: CPUParticles3D
var _fade: Tween


func _ready() -> void:
	var halo := PlaneMesh.new()
	halo.size = Vector2.ONE * STYLE.radius * 2.0
	_add(halo, Vector3.UP * 0.04, STYLE.halo_strength, 0.0)
	var veil := CylinderMesh.new()
	veil.bottom_radius = 0.72
	veil.top_radius = 0.95
	veil.height = STYLE.veil_height
	veil.radial_segments = 24
	veil.rings = 1
	veil.cap_top = false
	veil.cap_bottom = false
	_add(veil, Vector3.UP * STYLE.veil_height * 0.5, STYLE.veil_strength, 1.0)
	_light = OmniLight3D.new()
	_light.light_color = STYLE.color
	_light.light_energy = 0.0
	_light.omni_range = 3.0
	_light.position.y = 0.9
	add_child(_light)
	_sparkles = CPUParticles3D.new()
	_sparkles.emitting = false
	_sparkles.amount = STYLE.sparkles
	_sparkles.lifetime = 1.8
	_sparkles.mesh = Fx.soft_particle_mesh(0.2, 2.2)
	_sparkles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_sparkles.emission_ring_axis = Vector3.UP
	_sparkles.emission_ring_radius = 0.95
	_sparkles.emission_ring_inner_radius = 0.6
	_sparkles.emission_ring_height = 0.1
	_sparkles.direction = Vector3.UP
	_sparkles.spread = 8.0
	_sparkles.gravity = Vector3.ZERO
	_sparkles.initial_velocity_min = 0.5
	_sparkles.initial_velocity_max = 0.95
	_sparkles.scale_amount_min = 0.6
	_sparkles.color = STYLE.color
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 0.0))
	shrink.add_point(Vector2(0.25, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	_sparkles.scale_amount_curve = shrink
	add_child(_sparkles)


func _add(mesh: Mesh, at: Vector3, strength: float, veil: float) -> void:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("aura_color", STYLE.color)
	material.set_shader_parameter("strength", strength)
	material.set_shader_parameter("pulse_speed", STYLE.pulse_speed)
	material.set_shader_parameter("veil", veil)
	_materials.append(material)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.position = at
	add_child(instance)


func set_on(value: bool) -> void:
	if value == is_on:
		return
	is_on = value
	_sparkles.emitting = value
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	var from: float = _materials[0].get_shader_parameter("power") if _materials[0].get_shader_parameter("power") != null else 0.0
	_fade.tween_method(_set_power, from, 1.0 if value else 0.0, STYLE.fade_time)


func _set_power(power: float) -> void:
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter("power", power)
	_light.light_energy = STYLE.light_energy * power
