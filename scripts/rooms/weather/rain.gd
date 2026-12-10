class_name RoomRain
extends Node3D
## Variante "con lluvia" de las salas (2026-12-09, pedido del grupo): gotas que caen en toda la
## sala y salpicaduras en el piso. El barro y los charcos que crecen los pone RoomVariants y la luz
## la sala (rain_light en los datos). Menos gotas con la calidad baja.

const HALF := Vector3(25.0, 0.5, 18.0)
const DROPS := 1400
const SPLASHES := 260


func _ready() -> void:
	var amount_scale: float = 1.0
	if GameSettings.current_preset != null:
		amount_scale = clampf(GameSettings.current_preset.decor_density, 0.35, 1.0)
	add_child(_drops(int(DROPS * amount_scale)))
	add_child(_splashes(int(SPLASHES * amount_scale)))


func _drops(amount: int) -> GPUParticles3D:
	var rain := GPUParticles3D.new()
	rain.amount = amount
	rain.lifetime = 0.75
	rain.preprocess = 1.0
	rain.position = Vector3(0, 14.0, 0)
	rain.visibility_aabb = AABB(Vector3(-30, -20, -24), Vector3(60, 30, 48))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = HALF
	process.direction = Vector3(0.12, -1.0, 0.0)
	process.spread = 2.0
	process.initial_velocity_min = 17.0
	process.initial_velocity_max = 21.0
	process.gravity = Vector3(0, -6.0, 0)
	rain.process_material = process
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.035, 0.85)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	material.albedo_color = Color(0.82, 0.88, 1.0, 0.32)
	mesh.material = material
	rain.draw_pass_1 = mesh
	return rain


func _splashes(amount: int) -> GPUParticles3D:
	var splash := GPUParticles3D.new()
	splash.amount = amount
	splash.lifetime = 0.4
	splash.position = Vector3(0, 0.06, 0)
	splash.visibility_aabb = AABB(Vector3(-30, -2, -24), Vector3(60, 4, 48))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(HALF.x, 0.0, HALF.z)
	process.gravity = Vector3.ZERO
	process.initial_velocity_min = 0.0
	process.initial_velocity_max = 0.0
	var grow := CurveTexture.new()
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.2))
	curve.add_point(Vector2(1.0, 1.0))
	grow.curve = curve
	process.scale_curve = grow
	var fade := GradientTexture1D.new()
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 0.5))
	gradient.set_color(1, Color(1, 1, 1, 0.0))
	fade.gradient = gradient
	process.color_ramp = fade
	splash.process_material = process
	# Aro chato en el piso.
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.12
	mesh.outer_radius = 0.16
	mesh.rings = 12
	mesh.ring_segments = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color(0.85, 0.9, 1.0, 1.0)
	mesh.material = material
	splash.draw_pass_1 = mesh
	return splash
