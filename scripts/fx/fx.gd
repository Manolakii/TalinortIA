class_name Fx
## Efectos visuales cortos y baratos (placeholders hasta tener partículas y animaciones).

const RING_SHADER: Shader = preload("res://assets/shaders/player_ring.gdshader")
const AREA_SHADER: Shader = preload("res://assets/shaders/telegraph.gdshader")


## Aro que se expande y se desvanece (impactos, aterrizajes, rugidos).
static func ring_burst(parent: Node, position: Vector3, radius: float, color: Color,
		duration: float = 0.35) -> void:
	var ring := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 2.0
	ring.mesh = plane
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = RING_SHADER
	material.set_shader_parameter("ring_color", color)
	material.set_shader_parameter("inner_radius", 0.82)
	material.set_shader_parameter("fill_alpha", 0.18)
	ring.material_override = material
	parent.add_child(ring)
	ring.global_position = position + Vector3.UP * 0.25
	ring.scale = Vector3.ONE * radius * 0.3
	var tween: Tween = ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector3.ONE * radius, duration) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(a: float) -> void:
		material.set_shader_parameter("ring_color", Color(color, a)), 1.0, 0.0, duration)
	tween.chain().tween_callback(ring.queue_free)


## Zona con forma de abanico del color del jugador, que dura un instante (zarpazos).
static func slash(parent: Node, position: Vector3, direction: Vector3, radius: float,
		angle_deg: float, color: Color, duration: float = 0.14) -> void:
	var mesh_instance := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	mesh_instance.mesh = plane
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = AREA_SHADER
	material.set_shader_parameter("shape", 0)
	material.set_shader_parameter("angle_deg", angle_deg)
	material.set_shader_parameter("size_m", plane.size)
	material.set_shader_parameter("progress", 1.0)
	material.set_shader_parameter("border_m", 0.0)
	material.set_shader_parameter("fill_color", Color(color.lightened(0.35), 0.55))
	material.set_shader_parameter("border_color", Color(1, 1, 1, 0))
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)
	mesh_instance.global_position = position + Vector3.UP * 0.3
	mesh_instance.rotation.y = atan2(-direction.x, -direction.z)
	var tween: Tween = mesh_instance.create_tween()
	tween.tween_method(func(a: float) -> void:
		material.set_shader_parameter("fill_color", Color(color.lightened(0.35), a)),
		0.55, 0.0, duration)
	tween.tween_callback(mesh_instance.queue_free)


## Rayo recto que se desvanece (Tiro por Contrato).
static func beam(parent: Node, from: Vector3, direction: Vector3, length: float, width: float,
		color: Color, duration: float = 0.18) -> void:
	var node: MeshInstance3D = make_beam_mesh(color, width)
	parent.add_child(node)
	place_beam(node, from, direction, length)
	var material := node.material_override as StandardMaterial3D
	var tween: Tween = node.create_tween()
	tween.tween_property(material, "albedo_color:a", 0.0, duration)
	tween.tween_callback(node.queue_free)


## Malla de rayo reutilizable: una caja estirada, sin luz y con brillo.
static func make_beam_mesh(color: Color, width: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(width, width * 0.4, 1.0)
	node.mesh = box
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Ubica una malla de rayo entre `from` y `from + direction * length`.
static func place_beam(node: MeshInstance3D, from: Vector3, direction: Vector3, length: float) -> void:
	var flat := Vector3(direction.x, 0.0, direction.z).normalized()
	node.global_position = from + flat * length * 0.5
	node.rotation = Vector3(0.0, atan2(-flat.x, -flat.z), 0.0)
	node.scale = Vector3(1.0, 1.0, length)


## Material simple sin luz, para efectos.
static func flat_material(color: Color, emission: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	return material


static var _soft_dot: GradientTexture2D


## Punto redondo de borde suave, para partículas (una sola textura compartida, hecha por código).
static func soft_dot() -> GradientTexture2D:
	if _soft_dot == null:
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.2, 0.5, 1.0])
		fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.7), Color(1, 1, 1, 0.2), Color(1, 1, 1, 0)])
		_soft_dot = GradientTexture2D.new()
		_soft_dot.fill = GradientTexture2D.FILL_RADIAL
		_soft_dot.fill_from = Vector2(0.5, 0.5)
		_soft_dot.fill_to = Vector2(0.5, 0.0)
		_soft_dot.width = 64
		_soft_dot.height = 64
		_soft_dot.gradient = fade
	return _soft_dot


## Malla para partículas redondas y suaves que miran a la cámara. `glow` mayor que 1 las hace
## brillar (pasan el umbral del glow); `additive` suma luz sobre lo que hay atrás (chispas).
## billboard_keep_scale es obligatorio: sin eso Godot ignora la escala de cada partícula y se
## dibujan todas del tamaño de la malla (era el "cuadrado rosa" de 1 m, 2026-12-29).
static func soft_particle_mesh(size: float, glow: float = 1.0, additive: bool = false) -> QuadMesh:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color(glow, glow, glow, 1.0)
	material.albedo_texture = soft_dot()
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * size
	mesh.material = material
	return mesh


## Espera a que pase el cuadro largo de la carga (como mucho 30 cuadros). Lo que dura un ratito y nace
## antes, se borra sin llegar a dibujarse.
static func _after_loading(node: Node) -> void:
	for i: int in 30:
		await node.get_tree().process_frame
		if not is_instance_valid(node) or not node.is_inside_tree():
			return
		if i > 0 and node.get_process_delta_time() < 0.05:
			return


## Muestra de algo que se dibuja una sola vez, diminuta y delante de la cámara, y se borra enseguida.
static func draw_once(node: Node3D, camera: Camera3D) -> void:
	node.scale = Vector3.ONE * 0.002
	node.position = Vector3(0, 0, -5)
	camera.add_child(node)
	for i: int in 3:
		await camera.get_tree().process_frame
		if not is_instance_valid(node) or not node.is_inside_tree():
			return
	node.queue_free()


## Dibuja una vez cada efecto escondido bajo el piso, para que los shaders se compilen
## al entrar a la sala y no en plena pelea (evita tirones la primera vez).
static func prewarm(parent: Node3D) -> void:
	await _after_loading(parent)
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var hidden: Vector3 = parent.global_position + Vector3(0.0, -3.0, 0.0)
	ring_burst(parent, hidden, 1.0, Color.WHITE, 0.2)
	var attack_effects: AttackEffects = AttackEffects.of(parent)
	if attack_effects != null:
		attack_effects.prewarm(hidden)
		var hit_effects := attack_effects.get_parent() as HitEffects
		if hit_effects != null:
			hit_effects.prewarm(hidden)
	var camera: Camera3D = parent.get_viewport().get_camera_3d()
	if camera != null:
		draw_once(HealthBar3D.sample(), camera)
		var bubble := MeshInstance3D.new()
		bubble.mesh = SphereMesh.new()
		var bubble_material := ShaderMaterial.new()
		bubble_material.shader = Combatant.SHIELD_SHADER
		bubble.material_override = bubble_material
		draw_once(bubble, camera)
	slash(parent, hidden, Vector3.FORWARD, 1.0, 90.0, Color.WHITE, 0.2)
	var telegraph := Telegraph.new()
	parent.add_child(telegraph)
	telegraph.set_process(false)
	telegraph.visible = true  # sin show_circle(), que hace sonar el aviso
	telegraph.position.y = -3.0
	parent.get_tree().create_timer(0.3).timeout.connect(telegraph.queue_free)
	var aura := MeshInstance3D.new()
	aura.mesh = SphereMesh.new()
	var aura_material := ShaderMaterial.new()
	aura_material.shader = preload("res://assets/shaders/fury_aura.gdshader")
	aura.material_override = aura_material
	parent.add_child(aura)
	aura.global_position = hidden
	parent.get_tree().create_timer(0.3).timeout.connect(aura.queue_free)
