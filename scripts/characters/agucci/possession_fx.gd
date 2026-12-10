class_name PossessionFx
extends Node
## Lo que se ve de la Posesión de Agucci (2026-12-09, pedido del grupo: "más notorio y llamativo").
## - Al transformarse: estallido de humo violeta, púas de sombra que brotan del piso en ronda, el
##   modelo crece de golpe (con rebote) y el brillo violeta arranca fuerte.
## - Mientras dura: la Sombra consumida queda un poco más grande, con un borde violeta que late y
##   vetas que le suben por los brazos y las piernas, humo oscuro a los pies y los ojos rojos dejan
##   estela al moverse.
## Los números de este efecto son visuales (no de balance), por eso viven acá.

const RIM_SHADER: Shader = preload("res://assets/shaders/shadow_rim.gdshader")
const SMOKE_COLOR := Color(0.3, 0.12, 0.45, 0.7)
## Cuánto más grande queda la Sombra consumida (el brief lo deja hacer en Godot).
const GROW := 1.12
const SPIKES := 10
const SPIKE_RADIUS := 1.3
const EYES := [Vector3(0.034, 1.69, 0.097), Vector3(-0.034, 1.69, 0.097)]
const EYE_COLOR := Color(1.0, 0.2, 0.2, 0.9)

var _model: PlayerModel
var _base_scale := Vector3.ONE
var _rims: Array[ShaderMaterial] = []
var _eye_trails: Array[BladeTrail] = []
var _feet_smoke: CPUParticles3D
var _tween: Tween


## Prepara todo sobre el modelo de la Posesión y el personaje (para el humo a los pies).
func setup(model: PlayerModel, owner_body: Node3D) -> void:
	_model = model
	_base_scale = model.scale
	var shadow_rim := _rim(1.0, 1.0)
	var cloth_rim := _rim(0.08, 0.45)
	for material: StandardMaterial3D in model.materials:
		var outline := material.next_pass
		var pass_owner: Material = outline if outline != null else material
		pass_owner.next_pass = shadow_rim if material.resource_name.begins_with("A_Sombra") else cloth_rim
	var skeletons: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		var skeleton := skeletons[0] as Skeleton3D
		for i: int in EYES.size():
			var trail := BladeTrail.new()
			trail.base = _on_head(skeleton, EYES[i])
			trail.tip = _on_head(skeleton, EYES[i] + Vector3(0.0, 0.035, -0.01))
			trail.color = EYE_COLOR
			trail.base_alpha = 1.0
			trail.lifetime = 0.28
			model.add_child(trail)
			_eye_trails.append(trail)
	_feet_smoke = _smoke(18, 1.1, 0.35)
	_feet_smoke.position.y = 0.1
	owner_body.add_child(_feet_smoke)


func _rim(veins: float, strength: float) -> ShaderMaterial:
	var rim := ShaderMaterial.new()
	rim.shader = RIM_SHADER
	rim.set_shader_parameter("veins", veins)
	rim.set_shader_parameter("rim_strength", strength)
	rim.set_shader_parameter("intensity", 1.0)
	_rims.append(rim)
	return rim


func _on_head(skeleton: Skeleton3D, at: Vector3) -> Node3D:
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = "head"
	skeleton.add_child(attachment)
	var marker := Node3D.new()
	var index: int = skeleton.find_bone("head")
	var rest := skeleton.get_bone_global_rest(index) if index >= 0 else Transform3D.IDENTITY
	marker.transform = rest.affine_inverse() * Transform3D(Basis.IDENTITY, at)
	attachment.add_child(marker)
	return marker


## La transformación: estallido en `world`, en el lugar del personaje.
func start(world: Node, at: Vector3) -> void:
	if _model == null:
		return
	_kill_tween()
	_tween = create_tween().set_parallel(true)
	# Crece de golpe con rebote y se queda un poco más grande.
	_model.scale = _base_scale * 0.75
	_tween.tween_property(_model, "scale", _base_scale * GROW, 0.45) \
			.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	# El brillo arranca fuerte y baja al latido normal.
	for rim: ShaderMaterial in _rims:
		_tween.tween_method(_set_rim.bind(rim), 4.0, 1.0, 0.8)
	for trail: BladeTrail in _eye_trails:
		trail.swing(INF)
	_feet_smoke.emitting = true
	_burst(world, at)


func _set_rim(value: float, rim: ShaderMaterial) -> void:
	rim.set_shader_parameter("intensity", value)


## Vuelve a la normalidad (el modelo de la Posesión se esconde igual).
func stop() -> void:
	if _model == null:
		return
	_kill_tween()
	_model.scale = _base_scale
	for trail: BladeTrail in _eye_trails:
		trail.stop()
	_feet_smoke.emitting = false


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


## Humo que explota hacia afuera y púas de sombra que brotan del piso en ronda y se hunden.
func _burst(world: Node, at: Vector3) -> void:
	var puff := _smoke(48, 0.9, 1.0)
	puff.one_shot = true
	puff.explosiveness = 0.9
	puff.direction = Vector3.UP
	puff.spread = 80.0
	puff.initial_velocity_min = 2.5
	puff.initial_velocity_max = 5.0
	puff.damping_min = 3.0
	puff.damping_max = 5.0
	puff.emission_sphere_radius = 0.4
	world.add_child(puff)
	puff.global_position = at + Vector3.UP * 0.9
	puff.emitting = true
	puff.finished.connect(puff.queue_free)
	var spike_mesh := CylinderMesh.new()
	spike_mesh.top_radius = 0.0
	spike_mesh.bottom_radius = 0.24
	spike_mesh.height = 1.0
	spike_mesh.radial_segments = 6
	spike_mesh.rings = 1
	var spike_material := StandardMaterial3D.new()
	spike_material.albedo_color = Color(0.06, 0.05, 0.08)
	spike_material.roughness = 0.4
	spike_material.emission_enabled = true
	spike_material.emission = Color(0.45, 0.15, 0.7)
	spike_material.emission_energy_multiplier = 1.2
	spike_mesh.material = spike_material
	var rng := RandomNumberGenerator.new()
	for i: int in SPIKES:
		var angle: float = TAU * i / SPIKES + rng.randf_range(-0.2, 0.2)
		var spike := MeshInstance3D.new()
		spike.mesh = spike_mesh
		spike.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(spike)
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var tall: float = rng.randf_range(1.5, 2.3)
		spike.global_position = at + out * SPIKE_RADIUS * rng.randf_range(0.8, 1.15)
		# Inclinadas hacia afuera, como si salieran de debajo de él.
		spike.basis = Basis(out.cross(Vector3.UP).normalized(), -0.3) * Basis.from_scale(Vector3(1.0, 0.01, 1.0))
		var grow := spike.create_tween()
		var full := Basis(out.cross(Vector3.UP).normalized(), -0.3) * Basis.from_scale(Vector3(1.0, tall, 1.0))
		grow.tween_interval(i * 0.015)
		grow.tween_property(spike, "basis", full, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		grow.tween_interval(0.35)
		grow.tween_property(spike, "basis", Basis(out.cross(Vector3.UP).normalized(), -0.3)
				* Basis.from_scale(Vector3(0.3, 0.01, 0.3)), 0.25).set_ease(Tween.EASE_IN)
		grow.tween_callback(spike.queue_free)


func _smoke(amount: int, lifetime: float, size: float) -> CPUParticles3D:
	var smoke := CPUParticles3D.new()
	smoke.emitting = false
	smoke.amount = amount
	smoke.lifetime = lifetime
	smoke.local_coords = false
	smoke.direction = Vector3.UP
	smoke.spread = 60.0
	smoke.initial_velocity_min = 0.2
	smoke.initial_velocity_max = 0.6
	smoke.gravity = Vector3(0, 0.6, 0)
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 0.35
	smoke.scale_amount_min = 0.7
	smoke.scale_amount_max = 1.2
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.5))
	grow.add_point(Vector2(1.0, 1.5))
	smoke.scale_amount_curve = grow
	smoke.color = SMOKE_COLOR
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	smoke.color_ramp = fade
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * size * 0.5
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	var texture := GradientTexture2D.new()
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = 64
	texture.height = 64
	var soft := Gradient.new()
	soft.set_color(0, Color(1, 1, 1, 1))
	soft.set_color(1, Color(1, 1, 1, 0))
	texture.gradient = soft
	material.albedo_texture = texture
	mesh.material = material
	smoke.mesh = mesh
	return smoke
