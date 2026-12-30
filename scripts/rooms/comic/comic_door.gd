class_name ComicDoor
extends Node3D
## Dibujo cómico de una RoomDoor (2026-12-29): arco de piedra gastado con enredadera, portal que gira y el
## premio flotando arriba, cada uno con su color. Cerrada se ve gris y quieta; light_up() la prende.
## Es solo dibujo: el lugar, la distancia para usarla y las colisiones son los de RoomDoor.

const STYLE: DoorStyle = preload("res://data/visual/door_style.tres")
const PRIZE_SHADER: Shader = preload("res://assets/shaders/comic/comic_prize.gdshader")
## Desde acá abajo sale del piso la que aparece de sorpresa.
const BURIED := -4.5
## Casi al ras de la piedra: más adentro, el espesor del arco tapaba la curva vista desde la cámara.
const PORTAL_Z := 0.4
## Los íconos de siempre son más chicos que los del estilo cómic.
const GAME_ICON_SCALE := 1.35

## Mallas compartidas entre puertas (dos arcos: uno espejo del otro).
static var _shared: Dictionary[String, Variant] = {}

var color: Color
## Lo que puede tapar a alguien, para OcclusionHelper.
var parts: Array[OccluderPart] = []
## 0 = cerrada, 1 = prendida.
var power: float = 0.0
var _portal: ShaderMaterial
var _prizes: Array[ShaderMaterial] = []
var _icon: Node3D
var _halo: MeshInstance3D
var _light: OmniLight3D
var _pool: MeshInstance3D
var _motes: CPUParticles3D
var _flow: float = 0.0
var _time: float = 0.0
var _tween: Tween


## Va colgado de la puerta, ya en su lugar. `game_icon` es el ícono de siempre: las puertas escondidas y
## la del boss lo usan con los colores del estilo.
func build(door: RoomDoor, game_icon: Node3D) -> void:
	color = STYLE.reward_color(door.reward) if door.room_type < 0 else STYLE.room_color(door.room_type)
	_flow = door.position.x  # que dos portales no giren igual
	_build_arch(door.position.x > 0.0)
	_build_portal()
	_build_icon(door, game_icon)
	_build_lights()
	set_power(0.0)


# --- Prender y apagar ---

func set_power(value: float) -> void:
	power = value
	_portal.set_shader_parameter("power", value)
	for material: ShaderMaterial in _prizes:
		material.set_shader_parameter("power", value)
	_light.light_energy = STYLE.light_energy * value
	_light.visible = value > 0.0
	_pool.visible = value > 0.0
	(_pool.material_override as StandardMaterial3D).albedo_color = Color(color.lerp(Color.WHITE, 0.2), STYLE.floor_glow * value)
	_halo.visible = value > 0.0
	(_halo.material_override as StandardMaterial3D).albedo_color = Color(color.lerp(Color.WHITE, 0.3), STYLE.halo_strength * value)
	_motes.emitting = value >= 1.0


## Se limpió la sala: el portal se prende desde el centro y el premio salta.
func light_up() -> void:
	_restart_tween()
	_tween.tween_method(set_power, 0.0, 1.0, STYLE.light_up_time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_property(_icon, "scale", Vector3.ONE * STYLE.icon_scale, STYLE.light_up_time) \
			.from(Vector3.ONE * STYLE.icon_scale * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## La que no estaba (Desafío, Tesoro, Cabaña): sale del piso mientras se prende.
func rise() -> void:
	light_up()
	_tween.parallel().tween_property(self, "position:y", 0.0, STYLE.light_up_time).from(BURIED) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Directo a como tiene que estar, sin transición.
func settle(is_open: bool) -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	position.y = 0.0
	_icon.scale = Vector3.ONE * STYLE.icon_scale
	set_power(1.0 if is_open else 0.0)


func _restart_tween() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	# Cerrada no gira; el premio apenas flota.
	_flow += delta * STYLE.swirl_speed * power
	_time += delta * lerpf(0.35, 1.0, power)
	_portal.set_shader_parameter("flow", _flow)
	_icon.position.y = STYLE.icon_height + sin(_time * 1.9) * STYLE.icon_bob
	_icon.rotation = Vector3(-deg_to_rad(STYLE.icon_tilt), sin(_time * 1.3) * deg_to_rad(STYLE.icon_swing), 0)


# --- Armado ---

func _build_arch(flip: bool) -> void:
	var key: String = "flip" if flip else "straight"
	if not _shared.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = 61
		var stones: Array[ArrayMesh] = ComicDoorMeshes.arch(flip, rng)
		var leaves: Array[ArrayMesh] = ComicDoorMeshes.ivy(flip, rng)
		_shared[key] = [stones, leaves, ComicMeshes.merge(stones), ComicMeshes.merge(leaves)]
	var built: Array = _shared[key]
	_add_shadow(built[2], "door")
	_add_shadow(built[3], "ivy")
	var side: float = -1.0 if flip else 1.0
	var middle: float = (ComicDoorMeshes.INNER + ComicDoorMeshes.OUTER) * 0.5
	# Pilar, pilar y curva: cada uno se transparenta por su lado.
	var boxes: Array[AABB] = [_box_around(-middle * side, 0.0, 0.8, ComicDoorMeshes.SPRING),
			_box_around(middle * side, 0.0, 0.8, ComicDoorMeshes.SPRING),
			_box_around(0.0, ComicDoorMeshes.SPRING + 0.9, 3.2, ComicDoorMeshes.HEIGHT - ComicDoorMeshes.SPRING - 0.9)]
	for i: int in 3:
		var part := OccluderPart.new()
		_add_covering(part, built[0][i], "door")
		_add_covering(part, built[1][i], "ivy")
		part.add_box(global_transform * boxes[i])
		parts.append(part)


func _box_around(x: float, y: float, width: float, height: float) -> AABB:
	return AABB(Vector3(x - width * 0.5, y, -0.5), Vector3(width, height, 1.0))


func _build_portal() -> void:
	if not _shared.has("portal"):
		_shared["portal"] = ComicDoorMeshes.portal()
	_portal = (load(ComicScenery.MATERIALS % "portal") as ShaderMaterial).duplicate()
	_portal.set_shader_parameter("prize_color", color)
	_portal.set_shader_parameter("half_width", ComicDoorMeshes.INNER)
	_portal.set_shader_parameter("spring", ComicDoorMeshes.SPRING)
	_portal.set_shader_parameter("stretch", ComicDoorMeshes.STRETCH)
	var surface: MeshInstance3D = _add_mesh(self, _shared["portal"], _portal, Transform3D(Basis.IDENTITY, Vector3(0, 0, PORTAL_Z)))
	var part := OccluderPart.new()
	part.add_geometry(surface)
	part.add_box(global_transform * AABB(Vector3(-ComicDoorMeshes.INNER, 0, PORTAL_Z - 0.05), Vector3(ComicDoorMeshes.INNER * 2.0, 3.0, 0.1)))
	parts.append(part)


func _build_icon(door: RoomDoor, game_icon: Node3D) -> void:
	_icon = Node3D.new()
	_icon.name = "Prize"
	_icon.position = Vector3(0, STYLE.icon_height, 0.1)
	_icon.scale = Vector3.ONE * STYLE.icon_scale
	add_child(_icon)
	var pieces: Array[Array] = []
	if door.room_type == RoomKind.Type.TREASURE:
		pieces = ComicDoorMeshes.chest(color)
	elif door.room_type >= 0:
		for mesh: MeshInstance3D in game_icon.find_children("*", "MeshInstance3D", true, false):
			pieces.append([mesh.mesh, (mesh.material_override as StandardMaterial3D).albedo_color.lightened(0.12),
					mesh.transform.scaled(Vector3.ONE * GAME_ICON_SCALE)])
	elif door.reward == RoomKind.Reward.GOLD:
		pieces = ComicDoorMeshes.coins(color)
	elif door.reward == RoomKind.Reward.CHALLENGE:
		pieces = ComicDoorMeshes.swords(color, STYLE.gold)
	elif door.reward == RoomKind.Reward.SURPRISE:
		pieces = ComicDoorMeshes.question(color)
	elif door.reward == RoomKind.Reward.ELITE:
		pieces = ComicDoorMeshes.crown(color)
	else:
		pieces = ComicDoorMeshes.gem(color)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.albedo_texture = Fx.soft_dot()
	glow.render_priority = -1
	var disc := QuadMesh.new()
	disc.size = Vector2.ONE * 3.0 * STYLE.icon_scale
	_halo = _add_mesh(self, disc, glow, Transform3D(Basis.IDENTITY, Vector3(0, STYLE.icon_height, -0.4)))
	var part := OccluderPart.new()
	for piece: Array in pieces:
		var material := ShaderMaterial.new()
		material.shader = PRIZE_SHADER
		material.set_shader_parameter("base_color", piece[1])
		_prizes.append(material)
		part.add_geometry(_add_mesh(_icon, piece[0], material, piece[2]))
	part.add_geometry(_halo)
	part.add_ellipsoid(global_transform.translated_local(_icon.position), Vector3.ONE * 0.8 * STYLE.icon_scale)
	parts.append(part)


## Luz sobre el piso y chispitas que suben. Nada de esto se ve con la puerta cerrada.
func _build_lights() -> void:
	# El brillo que se derrama en el piso, delante del umbral.
	var spill := StandardMaterial3D.new()
	spill.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spill.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spill.albedo_texture = Fx.soft_dot()
	spill.render_priority = -1
	var floor_plane := PlaneMesh.new()
	floor_plane.size = Vector2(4.4, 3.4)
	_pool = _add_mesh(self, floor_plane, spill, Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0.85)))
	_light = OmniLight3D.new()
	_light.light_color = color.lerp(Color.WHITE, 0.25)
	_light.omni_range = STYLE.light_range
	_light.position = Vector3(0, 1.5, 1.2)
	add_child(_light)
	_motes = CPUParticles3D.new()
	_motes.amount = 12
	_motes.lifetime = 2.2
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_motes.emission_box_extents = Vector3(1.0, 0.7, 0.15)
	_motes.position = Vector3(0, 0.9, 0.55)
	_motes.direction = Vector3.UP
	_motes.spread = 25.0
	_motes.gravity = Vector3.ZERO
	_motes.initial_velocity_min = 0.35
	_motes.initial_velocity_max = 0.9
	_motes.scale_amount_min = 0.5
	_motes.scale_amount_max = 1.0
	_motes.color = color.lerp(Color.WHITE, 0.45)
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
	_motes.color_ramp = fade
	_motes.mesh = Fx.soft_particle_mesh(0.16, 1.2)
	add_child(_motes)


func _add_mesh(parent: Node3D, mesh: Mesh, material: Material, at: Transform3D) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.transform = at
	parent.add_child(instance)
	return instance


func _add_covering(part: OccluderPart, mesh: Mesh, material_name: String) -> void:
	var solid: ShaderMaterial = ComicScenery._material(material_name)
	part.add_geometry(_add_mesh(self, mesh, solid, Transform3D.IDENTITY),
			ComicScenery._see_through_material(solid, material_name == "ivy"))


func _add_shadow(mesh: Mesh, material_name: String) -> void:
	_add_mesh(self, mesh, ComicScenery._material(material_name), Transform3D.IDENTITY).cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
