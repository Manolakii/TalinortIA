class_name LobbyStage
extends Node3D
## El claro donde esperan los personajes en la selección (2026-12-31, pedido del grupo: como la sala de
## espera de Fortnite). Hay cuatro lugares: el de cada jugador muestra su personaje en 3D y los libres,
## el aro apagado. Atrás está la ilustración del menú, fuera de foco.

const STYLE: ComicStyle = preload("res://data/visual/comic_style.tres")
const PALETTE: ComicPalette = preload("res://data/visual/palettes/llanuras.tres")
const RING_SHADER: Shader = preload("res://assets/shaders/player_ring.gdshader")
const SKY_SHADER: Shader = preload("res://assets/shaders/lobby_sky.gdshader")
const BEAM_SHADER: Shader = preload("res://assets/shaders/lobby_beam.gdshader")
const SKY := "res://assets/ui/menu/fondo_menu.jpg"
const OUTLINE := 0.013
const MOVE_TIME := 0.5
const FREE_COLOR := Color(0.8, 0.85, 0.8, 0.35)

## NOBODY: todavía no se unió nadie. SOLO: una persona en esta compu, con su panel a la izquierda y sus
## amigos alrededor. GROUP: varias en esta compu, una al lado de la otra arriba de su panel.
enum Layout { NOBODY, SOLO, GROUP }

## Cámara de cada vista: posición, adónde mira (altura) y cuánto se corre la imagen (metros).
const CAMERAS: Dictionary = {
	Layout.NOBODY: [Vector3(0, 1.75, 9.6), 0.95, Vector2(0, 0)],
	Layout.SOLO: [Vector3(0, 1.75, 8.8), 1.02, Vector2(-1.22, 0)],
	Layout.GROUP: [Vector3(0, 2.1, 12.2), 0.55, Vector2(0, -0.3)],
}
## Uno al lado del otro: justo arriba de cada panel.
const GROUP_STEP := 2.66
## Alrededor del que mira: él adelante y los demás a los costados, un poco más atrás.
const AROUND: Array[Vector3] = [Vector3(0, 0, 0.9), Vector3(-1.4, 0, -0.35), Vector3(1.4, 0, -0.35), Vector3(2.55, 0, -1.3)]
## Con los cuatro, él se corre un poco para que no se tapen.
const AROUND_FULL: Array[Vector3] = [Vector3(-0.38, 0, 0.8), Vector3(-1.72, 0, -0.35), Vector3(1.06, 0, -0.35),
		Vector3(2.3, 0, -0.9)]


class Spot:
	var place: Node3D
	var ring: ShaderMaterial
	var beam: ShaderMaterial
	var beam_mesh: MeshInstance3D
	var figure: ActorFigure
	var character: CharacterData
	var form: StringName
	var is_ready: bool = false
	var ring_color: Color = FREE_COLOR
	var pulse: float = 0.0
	var light: float = 0.0


var camera: Camera3D
var layout: Layout = Layout.NOBODY
var spots: Array[Spot] = []
var _comic: ComicActors
var _placed: bool = false
var _tween: Tween
## Los modelos quedan cargados mientras se elige, así cambiar de personaje no traba.
var _kept: Array[Resource] = []
var _loading: Array[String] = []


func _ready() -> void:
	PALETTE.apply()
	_build_light()
	camera = Camera3D.new()
	camera.fov = 28.0
	add_child(camera)
	camera.make_current()
	_build_sky()
	_build_hill()
	_comic = ComicActors.new()
	_comic.style = STYLE
	add_child(_comic)
	for i: int in Balance.player_slots.max_players:
		spots.append(_build_spot())
	for data: CharacterData in Balance.roster.characters:
		if data.model_path != "" and ResourceLoader.load_threaded_request(data.model_path) == OK:
			_loading.append(data.model_path)
	arrange(Layout.NOBODY, 0)


func _exit_tree() -> void:
	# Lo que quedó cargando se espera, si no Godot avisa que se perdió.
	for path: String in _loading:
		ResourceLoader.load_threaded_get(path)


func _process(delta: float) -> void:
	for i: int in range(_loading.size() - 1, -1, -1):
		if ResourceLoader.load_threaded_get_status(_loading[i]) == ResourceLoader.THREAD_LOAD_LOADED:
			_kept.append(ResourceLoader.load_threaded_get(_loading[i]))
			_loading.remove_at(i)
	for spot: Spot in spots:
		if spot.figure != null:
			spot.figure.advance(delta)
		spot.pulse = move_toward(spot.pulse, 0.0, delta * 2.2)
		spot.light = lerpf(spot.light, 1.0 if spot.is_ready else 0.0, 1.0 - exp(-delta * 7.0))
		spot.ring.set_shader_parameter("ring_color", Color(spot.ring_color, spot.ring_color.a).lightened(spot.pulse * 0.6))
		spot.ring.set_shader_parameter("fill_alpha", 0.12 + spot.light * 0.3 + spot.pulse * 0.4)
		spot.beam.set_shader_parameter("strength", spot.light * 0.5 + spot.pulse * 0.6)
		spot.beam_mesh.visible = spot.light + spot.pulse > 0.01


## Acomoda los lugares y la cámara. `mine`: el lugar del que mira (en SOLO queda adelante).
func arrange(new_layout: Layout, mine: int, everyone: bool = false) -> void:
	layout = new_layout
	var goals: Array[Vector3] = []
	goals.resize(spots.size())
	var next: int = 1
	var around: Array[Vector3] = AROUND_FULL if everyone else AROUND
	for i: int in spots.size():
		if layout == Layout.SOLO:
			goals[i] = around[0] if i == mine else around[next]
			next += 0 if i == mine else 1
		else:
			var step: float = GROUP_STEP if layout == Layout.GROUP else 1.75
			goals[i] = Vector3((i - (spots.size() - 1) * 0.5) * step, 0, 0)
	var view: Array = CAMERAS[layout]
	if _tween != null:
		_tween.kill()
	if not _placed:
		_placed = true
		for i: int in spots.size():
			spots[i].place.position = goals[i]
		_aim(view[0], view[1], view[2])
		return
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i: int in spots.size():
		_tween.tween_property(spots[i].place, "position", goals[i], MOVE_TIME)
	var from: Array = [camera.position, _look_height, Vector2(camera.h_offset, camera.v_offset)]
	_tween.tween_method(func(t: float) -> void:
		_aim((from[0] as Vector3).lerp(view[0], t), lerpf(from[1], view[1], t), (from[2] as Vector2).lerp(view[2], t)),
			0.0, 1.0, MOVE_TIME)


var _look_height: float = 1.0


func _aim(at: Vector3, look_height: float, offset: Vector2) -> void:
	_look_height = look_height
	camera.look_at_from_position(at, Vector3(at.x, look_height, 0))
	camera.h_offset = offset.x
	camera.v_offset = offset.y


## Quién está en ese lugar (null = libre). Si cambió de personaje, entra el nuevo; si confirmó, festeja.
func show_player(index: int, character: CharacterData, color: Color, is_ready: bool, form: StringName = &"") -> void:
	var spot: Spot = spots[index]
	spot.ring_color = color if character != null else FREE_COLOR
	spot.beam.set_shader_parameter("color", color)
	if character != spot.character or (character != null and form != spot.form):
		if spot.figure != null:
			spot.figure.queue_free()
			spot.figure = null
		spot.character = character
		spot.form = form
		if character != null:
			_put(spot, character, form, color)
	if is_ready and not spot.is_ready:
		spot.pulse = 1.0
		if spot.figure != null:
			spot.figure.perform(_party_move(character), true)
	spot.is_ready = is_ready and character != null


## Lo que hace al confirmar: el gesto de su definitiva.
static func _party_move(character: CharacterData) -> Array:
	var forms: Array = CharacterGuide.texts_for(character.id).get("forms", [])
	return forms[0]["abilities"][3]["anim"] if not forms.is_empty() else []


func perform(index: int, moves: Array) -> void:
	if spots[index].figure != null:
		spots[index].figure.perform(moves)


## Dónde está la cabeza de ese lugar en la pantalla (para el cartel con el nombre).
func head_on_screen(index: int) -> Vector2:
	var height: float = spots[index].character.model_height if spots[index].character != null else -0.2
	return camera.unproject_position(spots[index].place.global_position + Vector3.UP * (height + 0.14))


func _put(spot: Spot, character: CharacterData, form: StringName, color: Color) -> void:
	var figure := ActorFigure.new()
	spot.figure = figure
	spot.place.add_child(figure)
	# Un poco en diagonal, mirando a la cámara.
	figure.rotation.y = PI + atan2(-spot.place.position.x, 14.0) + 0.2
	figure.setup(character, form, color, character.model_height)
	_comic.dress(figure, OUTLINE)
	spot.pulse = maxf(spot.pulse, 0.55)
	figure.scale = Vector3(0.86, 0.8, 0.86)
	var tween: Tween = figure.create_tween()
	tween.tween_property(figure, "scale", Vector3.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _build_spot() -> Spot:
	var spot := Spot.new()
	spot.place = Node3D.new()
	add_child(spot.place)
	var ring := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.5, 1.5)
	ring.mesh = plane
	ring.position.y = 0.025
	spot.ring = ShaderMaterial.new()
	spot.ring.shader = RING_SHADER
	ring.material_override = spot.ring
	spot.place.add_child(ring)
	spot.beam_mesh = MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 0.75
	tube.bottom_radius = 0.66
	tube.height = 2.6
	tube.cap_top = false
	tube.cap_bottom = false
	spot.beam_mesh.mesh = tube
	spot.beam_mesh.position.y = 1.3
	spot.beam = ShaderMaterial.new()
	spot.beam.shader = BEAM_SHADER
	spot.beam_mesh.material_override = spot.beam
	spot.place.add_child(spot.beam_mesh)
	return spot


# --- El claro ---

func _build_light() -> void:
	var world := WorldEnvironment.new()
	world.environment = STYLE.environment.duplicate()
	GameSettings.apply_to_environment(world.environment)
	world.environment.fog_enabled = false
	# Atardecer, como en la ilustración: relleno más cálido que el del juego.
	world.environment.ambient_light_color = Color(0.6, 0.63, 0.75)
	world.environment.ambient_light_energy *= 1.15
	add_child(world)
	Events.quality_changed.connect(func(_preset: QualityPreset) -> void:
		GameSettings.apply_to_environment(world.environment)
		world.environment.fog_enabled = false)
	# La que ilumina las caras, y otra desde el fondo que recorta las siluetas.
	_sun(Vector3(-34, 24, 0), Color(1.0, 0.9, 0.76), 1.55, true)
	_sun(Vector3(-22, 200, 0), Color(1.0, 0.76, 0.46), 0.65, false)


func _sun(angles: Vector3, color: Color, energy: float, shadows: bool) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = angles
	sun.light_color = color
	sun.light_energy = energy
	sun.shadow_enabled = shadows
	sun.directional_shadow_max_distance = 26.0
	sun.shadow_blur = STYLE.shadow_blur
	add_child(sun)


## Cuelga de la cámara, muy atrás: no se mueve con ella y siempre tapa todo el cuadro.
func _build_sky() -> void:
	var art: Texture2D = load(SKY)
	var sky := MeshInstance3D.new()
	var quad := QuadMesh.new()
	const FAR := 60.0
	var height: float = 2.0 * FAR * tan(deg_to_rad(camera.fov * 0.5)) * 1.3
	quad.size = Vector2(height * art.get_width() / art.get_height(), height)
	sky.mesh = quad
	sky.position = Vector3(0, 3.2, -FAR)
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = SKY_SHADER
	material.set_shader_parameter("art", art)
	sky.material_override = material
	camera.add_child(sky)


## Altura del suelo: plano donde están los personajes y en bajada hacia el fondo, así termina en una loma.
static func ground_height(at: Vector2) -> float:
	var out: float = Vector2(at.x * 0.72, at.y - 1.0).length()
	return -4.5 * pow(smoothstep(4.2, 15.0, out), 1.4)


func _build_hill() -> void:
	const HALF := 16
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for x: int in range(-HALF, HALF):
		for z: int in range(-HALF, HALF):
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var at := Vector2(x, z) + corner
				tool.add_vertex(Vector3(at.x, ground_height(at), at.y))
	tool.generate_normals()
	var hill := MeshInstance3D.new()
	hill.mesh = tool.commit()
	var ground: ShaderMaterial = ComicScenery.materials_of("ground")[0].duplicate()
	# Tierra pisada en el medio, donde se paran.
	var mask := Image.create_empty(64, 64, false, Image.FORMAT_R8)
	for x: int in 64:
		for y: int in 64:
			var away: float = Vector2((x - 31.5) / 9.5, (y - 33.0) / 4.4).length()
			mask.set_pixel(x, y, Color(1.0 - smoothstep(0.5, 1.5, away), 0, 0))
	ground.set_shader_parameter("dirt_mask", ImageTexture.create_from_image(mask))
	ground.set_shader_parameter("mask_world_size", Vector2(36, 36))
	hill.material_override = ground
	add_child(hill)

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261231
	for pine: Array in [[Vector2(-6.4, -5.0), 5.4], [Vector2(-8.3, -2.6), 6.0], [Vector2(-4.7, -7.6), 4.4],
			[Vector2(6.2, -5.6), 5.0], [Vector2(8.2, -3.0), 6.2], [Vector2(9.6, -6.0), 5.4]]:
		var at := Transform3D(Basis(Vector3.UP, rng.randf() * TAU), _on_ground(pine[0]))
		_add(ComicMeshes.post(pine[1] * 0.5, 0.2, rng), "wood", at)
		_add(ComicMeshes.pine(pine[1], pine[1] * 0.27, rng), "leaves", at)
	var clumps: Array[Vector3] = []
	for rock: Array in [[Vector2(-4.4, -2.5), Vector3(1.5, 1.1, 1.2)], [Vector2(-5.3, -1.6), Vector3(0.9, 0.6, 0.8)],
			[Vector2(4.6, -2.9), Vector3(1.7, 1.35, 1.3)], [Vector2(5.6, -1.9), Vector3(1.0, 0.6, 0.9)],
			[Vector2(0.4, -5.2), Vector3(1.3, 0.7, 1.0)], [Vector2(-5.6, 2.4), Vector3(0.9, 0.55, 0.8)]]:
		_add(ComicMeshes.rock(rock[1], rng), "rock", Transform3D(Basis(Vector3.UP, rng.randf() * TAU), _on_ground(rock[0])))
		clumps.append(Vector3(rock[0].x, rock[0].y, rock[1].x * 0.85))
	for i: int in 46:
		var a: float = rng.randf() * TAU
		var out: float = rng.randf_range(4.0, 9.0)
		clumps.append(Vector3(cos(a) * out * 1.15, sin(a) * out * 0.72 - 0.4, rng.randf_range(0.4, 0.9)))
	var tufts: Array[Array] = [[], [], [], []]
	for clump: Vector3 in clumps:
		for i: int in 5 + int(clump.z * 9.0):
			var a: float = rng.randf() * TAU
			var at := Vector2(clump.x, clump.y) + Vector2(cos(a), sin(a)) * sqrt(rng.randf()) * clump.z
			# El medio, despejado: ahí están los personajes.
			if Vector2(at.x / 6.6, (at.y - 0.6) / 2.9).length() < 1.0:
				continue
			var s: float = rng.randf_range(0.6, 1.15)
			tufts[rng.randi() % 4].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), _on_ground(at)))
	for kind: int in 4:
		_scatter(ComicMeshes.tuft(kind, rng), "grass", tufts[kind], Color.WHITE)


func _on_ground(at: Vector2) -> Vector3:
	return Vector3(at.x, ground_height(at) - 0.02, at.y)


func _add(mesh: Mesh, material: String, at: Transform3D) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = ComicScenery.materials_of(material)[0]
	node.transform = at
	add_child(node)


func _scatter(mesh: Mesh, material: String, at: Array, color: Color) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = at.size()
	for i: int in at.size():
		many.set_instance_transform(i, at[i])
		many.set_instance_color(i, color)
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = ComicScenery.materials_of(material)[0]
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
