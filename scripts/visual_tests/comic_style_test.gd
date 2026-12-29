extends Node3D
## Prueba de estilo cómic inspirada en Hades (2026-12-29, pedido del grupo). Es una escena aparte:
## no la usa el juego y no cambia ninguna sala.
##
## El mismo pedazo de sala se ve de dos maneras, y se cambia con TAB:
##   actual: el piso, el pasto, las rocas, los árboles y la pared del juego, tal cual.
##   cómic: las mismas piezas, en el mismo lugar y con el mismo choque, con otro dibujo.
## Con P arranca una pelea de 4 jugadores contra 8 enemigos: al P1 lo manejás vos y los demás van
## solos. Es para ver cómo se lee el caos: nadie muere y no se guarda nada en la partida.
## Sin la pelea se puede caminar pero no pegar. Cada tanto salta un crítico y un aviso de ataque, para ver
## cómo se leen los efectos sobre cada fondo.

const PLAYER_SCENE: PackedScene = preload("res://scenes/characters/player_character.tscn")
const GROUND_SHADER: Shader = preload("res://assets/shaders/comic/comic_ground.gdshader")
const GRASS_SHADER: Shader = preload("res://assets/shaders/comic/comic_grass.gdshader")
const ROCK_SHADER: Shader = preload("res://assets/shaders/comic/comic_rock.gdshader")
const CHARACTER_SHADER: Shader = preload("res://assets/shaders/comic/comic_character.gdshader")
const OUTLINE_SHADER: Shader = preload("res://assets/shaders/comic/comic_outline.gdshader")
const SEE_THROUGH_DEPTH_SHADER: Shader = preload("res://assets/shaders/comic/comic_see_through_depth.gdshader")
const FLOWER_SHADER: Shader = preload("res://assets/shaders/comic/comic_flower.gdshader")
const LEAVES_SHADER: Shader = preload("res://assets/shaders/comic/comic_leaves.gdshader")

@export var start_comic: bool = true
@export var character_id: StringName = &"tali"
@export_group("Luz")
@export var game_environment: Environment
@export var comic_environment: Environment
@export var game_sun_color: Color = Color(1, 0.91, 0.78)
@export var game_sun_energy: float = 1.5
@export var comic_sun_color: Color = Color(1, 0.88, 0.7)
@export var comic_sun_energy: float = 1.45
@export_group("Pared cómic")
## Largo de cada tramo que se puede transparentar por separado.
@export var wall_section: float = 2.5
@export_group("Pasto cómic")
## Manchones de matas por metro de borde, al pie de rocas, árboles y pared.
@export var clumps_per_meter: float = 0.62
## Manchones sueltos en el resto del piso, siempre lejos del centro.
@export var loose_clumps: int = 26
## Radio del centro despejado, donde se pelea (x, z).
@export var clear_center: Vector2 = Vector2(9.0, 5.5)
@export var grass_area: Vector2 = Vector2(48, 30)
## Qué parte de los manchones de pasto lleva flores.
@export_range(0.0, 1.0) var flower_chance: float = 0.4
## Grupitos de piedras sueltas, sobre todo al borde de la tierra.
@export var pebble_groups: int = 34
@export_group("Personajes cómic")
## Qué tan suave es el paso de luz a sombra.
@export_range(0.01, 0.5) var shade_softness: float = 0.07
@export var shade_tint: Color = Color(0.5, 0.58, 0.82)
@export var outline_width: float = 0.055
@export var outline_color: Color = Color(0.05, 0.03, 0.08)
## Los jugadores van más vivos que los enemigos (GDD, Presentación).
@export var player_brightness: float = 1.6
@export var player_saturation: float = 1.25
@export var player_rim: float = 0.7
@export var enemy_brightness: float = 1.15
@export var enemy_saturation: float = 0.45
@export var enemy_rim: float = 0.22
@export var enemy_outline_width: float = 0.045
## Lo más oscuro que puede quedar un color de base (0 = como el modelo).
@export_range(0.0, 0.3) var darkest_tone: float = 0.06
## Luz mínima del lado de la sombra, para que nadie quede casi negro.
@export_range(0.0, 0.1) var shade_floor: float = 0.036
@export_subgroup("Destello de golpe")
## Cuánto dura, en segundos. En el juego son 0,12.
@export var flash_time: float = 0.07
## Cuánto aclara: 1 = mitad de camino al blanco.
@export_range(0.0, 1.0) var flash_strength: float = 0.7
@export_group("Avisos cómic")
## El mismo naranja del juego, con más luz: sobre el piso apagado se leía medio rojo.
@export var telegraph_base: Color = Color(1.2, 0.58, 0.02, 0.3)
@export var telegraph_fill: Color = Color(1.15, 0.5, 0.02, 0.92)

@onready var _environment: WorldEnvironment = $WorldEnvironment
@onready var _sun: DirectionalLight3D = $Sun
@onready var _ground: GroundWithGrass = $Ground
@onready var _wall: Node3D = $Wall
@onready var _rocks: Node3D = $Rocks
@onready var _trees: Node3D = $Trees
@onready var _camera: SharedCamera = $SharedCamera
@onready var _hit_effects: HitEffects = $HitEffects
@onready var _label: Label = $Hint/Label

## Personajes de la pelea, en orden de P1 a P4, y a qué distancia pelea cada uno.
const FIGHTERS: Array[Array] = [[&"tali", 5.0], [&"agucci", 2.0], [&"pipo", 6.0], [&"champaka", 2.0]]
const FIGHT_ENEMIES: Array[StringName] = [&"talinorteano_cegado", &"soldado_agucci", &"talinorteano_cegado",
	&"soldado_agucci", &"talinorteano_cegado", &"hondero_cegado", &"tirador_agucci", &"chaman_sombra"]

## Queda guardado al recargar la escena.
static var fight: bool = false

var is_comic: bool = false
var player: PlayerCharacter
var players: Array[PlayerCharacter] = []
var enemies: Array[Enemy] = []
var _comic: Node3D
var _noise: NoiseTexture2D
var _comic_materials: Dictionary[StandardMaterial3D, ShaderMaterial] = {}
## Vuelve semitransparente lo que tapa a alguien (la copa, la roca, el tramo de pared).
var _occlusion := OcclusionHelper.new()
var _see_through: Dictionary[ShaderMaterial, ShaderMaterial] = {}
## Mallas del aspecto actual, para esconderlas sin sacarles el choque.
var _game_meshes: Array[Node3D] = []


func _ready() -> void:
	GameSettings.apply_to_environment(game_environment)
	GameSettings.apply_to_environment(comic_environment)
	_make_noise()
	for part: Node in [_ground, _wall, _rocks, _trees]:
		for mesh: Node in part.find_children("*", "GeometryInstance3D", true, false):
			_game_meshes.append(mesh as Node3D)
	_build_comic()
	add_child(_occlusion)
	_spawn_player()
	_spawn_enemies()
	set_comic(start_comic)
	var timer := Timer.new()
	timer.wait_time = 2.5
	timer.autostart = true
	timer.timeout.connect(play_effects)
	if not fight:
		add_child(timer)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_TAB:
		set_comic(not is_comic)
	elif key != null and key.pressed and not key.echo and key.physical_keycode == KEY_P:
		fight = not fight
		start_comic = is_comic
		PlayerManager.reset()
		get_tree().reload_current_scene()


func set_comic(value: bool) -> void:
	is_comic = value
	_comic.visible = value
	_occlusion.reset_parts()
	_occlusion.set_process(value)
	for mesh: Node3D in _game_meshes:
		mesh.visible = not value
	_environment.environment = comic_environment if value else game_environment
	_sun.light_color = comic_sun_color if value else game_sun_color
	_sun.light_energy = comic_sun_energy if value else game_sun_energy
	_sun.shadow_blur = 0.7 if value else 1.6
	_style_everyone()
	for enemy: Enemy in enemies:
		var warning: ShaderMaterial = enemy.telegraph._material
		warning.set_shader_parameter("base_color", telegraph_base if value else Color(1.0, 0.45, 0.02, 0.2))
		warning.set_shader_parameter("fill_color", telegraph_fill if value else Color(1.0, 0.45, 0.02, 0.6))
	_label.text = "Estilo: %s   ·   TAB: cambiar estilo   ·   P: %s" % ["cómic" if value else "actual",
			"terminar la pelea" if fight else "pelea de 4 jugadores"]


## Crítico en un enemigo y aviso de ataque del otro. Es solo el dibujo: no hay daño.
func play_effects() -> void:
	var info := DamageInfo.new()
	info.is_crit = true
	info.final_amount = 45.0
	info.origin = player.global_position
	_hit_effects._on_hit_landed(info, enemies[0])
	enemies[1].telegraph.rotation.y = enemies[1].visual.rotation.y
	enemies[1].telegraph.show_sector(2.6, 100.0, 1.0)


# --- Personajes ---

func _spawn_player() -> void:
	if PlayerManager.player_count() == 0:
		PlayerManager.joining_open = true
		PlayerManager.join(true).character = Balance.get_character(character_id)
		if fight:
			for i: int in range(1, FIGHTERS.size()):
				PlayerManager.join(false, 90 + i)
			for slot: PlayerSlot in PlayerManager.active_slots():
				slot.character = Balance.get_character(FIGHTERS[slot.index][0])
		PlayerManager.joining_open = false
	for slot: PlayerSlot in PlayerManager.active_slots():
		var one: PlayerCharacter = PLAYER_SCENE.instantiate()
		one.setup(slot)
		one.position = ($PlayerSpot as Node3D).position
		if fight:
			one.position += Vector3([-1.6, 1.6, -2.6, 2.8][slot.index], 0, [-0.8, -1.0, 1.4, 1.2][slot.index])
			one.velocity_limiter = _camera.limit_velocity.bind(one)
		one.peaceful = not fight
		add_child(one)
		one.reset_physics_interpolation()
		players.append(one)
		if fight and slot.index > 0:
			make_bot(slot.index)
	player = players[0]
	_camera.set_targets(Array(players, TYPE_OBJECT, &"Node3D", null))


## Pasa un jugador a manejarse solo.
func make_bot(index: int) -> void:
	var bot := FightBotInput.new(90 + index, FIGHTERS[index][1])
	bot.player = players[index]
	PlayerManager.slots[index].input = bot


func _spawn_enemies() -> void:
	if fight:
		for i: int in FIGHT_ENEMIES.size():
			var angle: float = TAU * (i + 0.5) / FIGHT_ENEMIES.size()
			_spawn_enemy(FIGHT_ENEMIES[i], player.position + Vector3(cos(angle) * 7.5, 0, sin(angle) * 4.2 + 0.4), false)
		return
	for spot: Node in $EnemySpots.get_children():
		_spawn_enemy(spot.name, (spot as Node3D).position, true)


func _spawn_enemy(id: StringName, at: Vector3, quiet: bool) -> void:
	var enemy: Enemy = (load("res://scenes/enemies/%s.tscn" % id) as PackedScene).instantiate()
	enemy.position = at
	enemy.drops_gold = false
	# Quietos en su puesto, mirando al jugador, salvo en la pelea.
	enemy.waiting = quiet
	enemy.alert_radius = 0.0
	enemy.facing = (player.position - at).normalized()
	add_child(enemy)
	enemies.append(enemy)


## En la pelea nadie muere: al bajar de la mitad vuelven a tener toda la vida.
func _physics_process(_delta: float) -> void:
	if not fight:
		return
	var everyone: Array[Combatant] = []
	everyone.append_array(players)
	everyone.append_array(enemies)
	for one: Combatant in everyone:
		if is_instance_valid(one) and not one.health.is_dead and one.health.current < one.health.max_health * 0.5:
			one.health.current = one.health.max_health
			one.health.changed.emit(one.health.current, one.health.max_health)


## Aplica el estilo a todos los modelos, también a los que aparecen después (la Furia de Tali,
## las armas de Agucci).
func _style_everyone() -> void:
	for one: PlayerCharacter in players:
		_style_models(one.visual, true)
	for enemy: Enemy in enemies:
		if is_instance_valid(enemy):
			_style_models(enemy.visual, false)


func _style_models(root: Node3D, is_player: bool) -> void:
	for child: Node in root.get_children():
		if child is PlayerModel or child is EnemyModel:
			_style_character(child as Node3D, is_comic, is_player)


## Cambia los materiales del modelo por los de cómic (o vuelve a los suyos). Los originales siguen
## vivos: de ahí se copia el destello de daño.
func _style_character(model: Node3D, comic: bool, is_player: bool) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null:
			continue
		for i: int in mesh.mesh.get_surface_count():
			var key := StringName("game_material_%d" % i)
			if not mesh.has_meta(key):
				var current := mesh.get_surface_override_material(i) as StandardMaterial3D
				if current == null:
					continue
				mesh.set_meta(key, current)
			var original: StandardMaterial3D = mesh.get_meta(key)
			if not comic:
				mesh.set_surface_override_material(i, original)
				continue
			var material: ShaderMaterial = _comic_materials.get(original)
			if material == null:
				material = _character_material(original, is_player)
				_comic_materials[original] = material
			mesh.set_surface_override_material(i, material)


func _character_material(original: StandardMaterial3D, is_player: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = CHARACTER_SHADER
	if original.albedo_texture != null:
		material.set_shader_parameter("albedo_tex", original.albedo_texture)
	if original.emission_texture != null:
		material.set_shader_parameter("glow_tex", original.emission_texture)
	material.set_shader_parameter("albedo_color", original.albedo_color)
	material.set_shader_parameter("metal", original.metallic)
	material.set_shader_parameter("shade_tint", shade_tint)
	material.set_shader_parameter("softness", shade_softness)
	material.set_shader_parameter("brightness", player_brightness if is_player else enemy_brightness)
	material.set_shader_parameter("saturation", player_saturation if is_player else enemy_saturation)
	material.set_shader_parameter("rim", player_rim if is_player else enemy_rim)
	material.set_shader_parameter("darkest", darkest_tone)
	material.set_shader_parameter("shade_floor", shade_floor)
	var outline := ShaderMaterial.new()
	outline.shader = OUTLINE_SHADER
	outline.set_shader_parameter("outline_width", outline_width if is_player else enemy_outline_width)
	outline.set_shader_parameter("outline_color", outline_color)
	material.next_pass = outline
	return material


## Las piedras del Hondero traen su propio aviso, que aparece en cualquier momento.
func _style_warnings() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"telegraphs"):
		var warning := node as Telegraph
		if warning != null:
			warning._material.set_shader_parameter("base_color", telegraph_base)
			warning._material.set_shader_parameter("fill_color", telegraph_fill)


func _process(_delta: float) -> void:
	if not is_comic:
		return
	if Engine.get_process_frames() % 20 == 0:
		_style_everyone()
	_style_warnings()
	var peak: float = Balance.combat.flash_energy
	var game_time: float = Balance.combat.flash_duration
	for original: StandardMaterial3D in _comic_materials:
		var glow := Vector3.ZERO
		var flash: float = 0.0
		if original.emission_enabled and original.emission == Color.WHITE:
			# El blanco es el destello de golpe. El juego lo baja parejo desde `peak`, y de ahí sale
			# cuánto tiempo pasó: acá se apaga antes y no tapa el color.
			var energy: float = original.emission_energy_multiplier
			if energy > 0.0:
				var elapsed: float = (1.0 - minf(energy / peak, 1.0)) * game_time
				flash = maxf(1.0 - elapsed / flash_time, 0.0) * flash_strength
		elif original.emission_enabled:
			var light: Color = original.emission.srgb_to_linear()
			glow = Vector3(light.r, light.g, light.b) * original.emission_energy_multiplier
		var comic: ShaderMaterial = _comic_materials[original]
		comic.set_shader_parameter("glow", glow)
		comic.set_shader_parameter("flash", flash)
		# Capas que el juego agrega arriba del contorno (la sombra de la Posesión de Agucci).
		if original.next_pass != null and comic.next_pass.next_pass != original.next_pass.next_pass:
			comic.next_pass.next_pass = original.next_pass.next_pass


# --- Escenario cómic ---

func _make_noise() -> void:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.seed = 7
	noise.frequency = 0.012
	noise.fractal_octaves = 3
	_noise = NoiseTexture2D.new()
	_noise.width = 512
	_noise.height = 512
	_noise.seamless = true
	_noise.generate_mipmaps = true
	_noise.noise = noise


func _material(shader: Shader, parameters: Dictionary = {}) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("noise_tex", _noise)
	for key: String in parameters:
		material.set_shader_parameter(key, parameters[key])
	return material


func _build_comic() -> void:
	_comic = Node3D.new()
	_comic.name = "Comic"
	add_child(_comic)
	var stone: ShaderMaterial = _material(ROCK_SHADER)
	_build_ground()
	_build_grass()
	_build_pebbles()
	_build_wall()
	for i: int in _rocks.get_child_count():
		var rock: RockProp = _rocks.get_child(i)
		var part := OccluderPart.new()
		_add_covering_mesh(part, ComicMeshes.rock(rock.size, _rng(40 + i)), stone, rock.global_transform)
		part.add_ellipsoid(rock.global_transform, Vector3(rock.size.x * 0.5, rock.size.y, rock.size.z * 0.5))
		_occlusion.add_part(part)
	for i: int in _trees.get_child_count():
		_build_tree(_trees.get_child(i) as RoomWall, _rng(70 + i))


## Un tramo de pared es una parte: se transparenta el que tapa y el resto queda igual.
func _build_wall() -> void:
	var size: Vector3 = (($Wall/Mesh as MeshInstance3D).mesh as BoxMesh).size
	var at := Vector3(_wall.position.x, 0, _wall.position.z)
	var material: ShaderMaterial = _material(ROCK_SHADER, {"base_color": Color(0.315, 0.325, 0.29),
			"edge_color": Color(0.5, 0.5, 0.43)})
	var sections: Array[ArrayMesh] = ComicMeshes.block_wall(size, wall_section, _rng(11))
	for i: int in sections.size():
		var part := OccluderPart.new()
		_add_covering_mesh(part, sections[i], material, Transform3D(Basis.IDENTITY, at))
		part.add_box(AABB(at + Vector3(i * wall_section - size.x * 0.5, 0, -size.z * 0.5),
				Vector3(wall_section, size.y, size.z)))
		_occlusion.add_part(part)


func _build_ground() -> void:
	var floor_mesh := _ground.get_node("Floor") as MeshInstance3D
	var mask: Texture2D = (floor_mesh.material_override as ShaderMaterial).get_shader_parameter("dirt_mask")
	_add_mesh(floor_mesh.mesh, _material(GROUND_SHADER, {"dirt_mask": mask,
			"mask_world_size": _ground.ground_size, "outside_z": _wall.position.z - 0.5}), Transform3D.IDENTITY)


## Matas en manchones al pie de rocas, árboles y pared, y algunos sueltos lejos del centro. Las matas
## altas van en el medio del manchón y las bajitas en el borde.
func _build_grass() -> void:
	var rng: RandomNumberGenerator = _rng(5)
	var clumps: Array[Vector3] = []  # x, z, radio
	for rock: RockProp in _rocks.get_children():
		_ring_clumps(clumps, rock.position, maxf(rock.size.x, rock.size.z) * 0.5 + 0.1, rng)
	for tree: RoomWall in _trees.get_children():
		_ring_clumps(clumps, tree.position, tree.size.x * 0.75, rng)
	for side: float in [1.0, -1.0]:
		var x: float = -grass_area.x * 0.5
		while x < grass_area.x * 0.5:
			x += rng.randf_range(0.6, 1.4) / clumps_per_meter
			clumps.append(Vector3(x, _wall.position.z + side * rng.randf_range(0.75, 1.0), rng.randf_range(0.35, 0.8)))
	var placed: int = 0
	for attempt: int in loose_clumps * 20:
		if placed == loose_clumps:
			break
		var p := Vector2(rng.randf_range(-0.5, 0.5) * grass_area.x, rng.randf_range(-0.5, 0.5) * grass_area.y)
		if (p / clear_center).length() < 1.0:
			continue
		clumps.append(Vector3(p.x, p.y, rng.randf_range(0.5, 1.1)))
		placed += 1

	var transforms: Array[Array] = [[], [], [], []]
	for clump: Vector3 in clumps:
		# Cada manchón tiene su forma principal, así no son todos iguales.
		var main: int = [0, 0, 1, 2][rng.randi() % 4]
		for i: int in int(4.0 + clump.z * 9.0):
			var out: float = sqrt(rng.randf())
			var a: float = rng.randf() * TAU
			var at := Vector3(clump.x + cos(a) * out * clump.z, 0, clump.y + sin(a) * out * clump.z)
			if _is_blocked(at) or _ground.dirt_at(Vector2(at.x, at.z)) > 0.6:
				continue
			var kind: int = main if rng.randf() < 0.55 else (3 if out > 0.65 else rng.randi() % 4)
			var s: float = rng.randf_range(0.7, 1.35) * lerpf(1.15, 0.75, out)
			var basis := Basis(Vector3.UP, rng.randf() * TAU).rotated(Vector3.RIGHT, rng.randf_range(-0.2, 0.2))
			basis = basis.scaled(Vector3(s, s * rng.randf_range(0.85, 1.2), s))
			transforms[kind].append(Transform3D(basis, at))
	for kind: int in transforms.size():
		_add_tufts(kind, transforms[kind], rng)
	_build_flowers(clumps)


## Flores bajitas en grupos de 3 a 7, al borde de algunos manchones. Solo tonos
## claros: los colores fuertes están reservados, y un rosa a la sombra se ve violeta (GDD, Presentación).
func _build_flowers(clumps: Array[Vector3]) -> void:
	var rng: RandomNumberGenerator = _rng(23)
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	for clump: Vector3 in clumps:
		if rng.randf() > flower_chance or clump.y < _wall.position.z:
			continue
		var color: Color = Color(0.72, 0.71, 0.64) if rng.randf() < 0.6 else Color(0.66, 0.7, 0.58)
		var a: float = rng.randf() * TAU
		var center := Vector3(clump.x, 0, clump.y) + Vector3(cos(a), 0, sin(a)) * clump.z * 0.9
		for i: int in rng.randi_range(3, 7):
			var at: Vector3 = center + Vector3(rng.randf_range(-0.45, 0.45), 0, rng.randf_range(-0.4, 0.4))
			if _is_blocked(at) or _in_center(at) or _ground.dirt_at(Vector2(at.x, at.z)) > 0.5:
				continue
			var basis := Basis(Vector3.RIGHT, rng.randf_range(0.05, 0.45)) * Basis(Vector3.UP, rng.randf() * TAU)
			transforms.append(Transform3D(basis.scaled(Vector3.ONE * rng.randf_range(0.8, 1.25)), at))
			colors.append((color * rng.randf_range(0.92, 1.06)).srgb_to_linear())
	var material := _material(FLOWER_SHADER)
	_add_scatter("Flowers", ComicMeshes.flower(), material, transforms, colors)


## Piedritas en grupos: al borde de la tierra y al pie de las rocas grandes. En el centro, ninguna.
func _build_pebbles() -> void:
	var rng: RandomNumberGenerator = _rng(31)
	var spots: Array[Vector3] = []
	for rock: RockProp in _rocks.get_children():
		for i: int in 2:
			var a: float = rng.randf() * TAU
			spots.append(rock.position + Vector3(cos(a), 0, sin(a)) * (maxf(rock.size.x, rock.size.z) * 0.5 + 0.35))
	for attempt: int in pebble_groups * 40:
		if spots.size() >= pebble_groups:
			break
		var p := Vector3(rng.randf_range(-0.5, 0.5) * grass_area.x, 0, rng.randf_range(-0.5, 0.5) * grass_area.y)
		var dirt: float = _ground.dirt_at(Vector2(p.x, p.z))
		if (dirt > 0.2 and dirt < 0.9) or rng.randf() < 0.02:
			spots.append(p)
	var groups: Array[Array] = [[], [], []]
	for spot: Vector3 in spots:
		for i: int in rng.randi_range(2, 5):
			var at: Vector3 = spot + Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.4, 0.4))
			if _is_blocked(at) or _in_center(at):
				continue
			var s: float = rng.randf_range(0.45, 1.0) if i > 0 else rng.randf_range(1.0, 1.35)
			groups[rng.randi() % 3].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), at))
	for kind: int in groups.size():
		_add_scatter("Pebbles%d" % kind, ComicMeshes.pebble(rng), _material(ROCK_SHADER, {"moss_amount": 0.1,
				"base_color": Color(0.33, 0.33, 0.295), "edge_amount": 0.0}),
				groups[kind])


## El centro despejado, donde se pelea.
func _in_center(at: Vector3) -> bool:
	return (Vector2(at.x, at.z) / clear_center).length() < 1.0


func _add_scatter(node_name: String, mesh: Mesh, material: Material, transforms: Array, colors: Array = []) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = not colors.is_empty()
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i: int in transforms.size():
		multimesh.set_instance_transform(i, transforms[i])
		if not colors.is_empty():
			multimesh.set_instance_color(i, colors[i])
	var node := MultiMeshInstance3D.new()
	node.name = node_name
	node.multimesh = multimesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_comic.add_child(node)


func _ring_clumps(clumps: Array[Vector3], center: Vector3, radius: float, rng: RandomNumberGenerator) -> void:
	var count: int = maxi(int(TAU * radius * clumps_per_meter), 3)
	for i: int in count:
		var a: float = TAU * (i + rng.randf_range(-0.35, 0.35)) / count
		clumps.append(Vector3(center.x + cos(a) * radius, center.z + sin(a) * radius, rng.randf_range(0.3, 0.65)))


func _add_tufts(kind: int, transforms: Array, rng: RandomNumberGenerator) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = ComicMeshes.tuft(kind, rng)
	multimesh.instance_count = transforms.size()
	for i: int in transforms.size():
		var at: Transform3D = transforms[i]
		multimesh.set_instance_transform(i, at)
		var tint: float = rng.randf_range(0.92, 1.1) * (0.5 if at.origin.z < _wall.position.z else 1.0)
		multimesh.set_instance_color(i, Color(tint, tint, tint))
	var grass := MultiMeshInstance3D.new()
	grass.name = "Tufts%d" % kind
	grass.multimesh = multimesh
	grass.material_override = _material(GRASS_SHADER)
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_comic.add_child(grass)


## Adentro de una roca, un tronco o la pared no crece pasto.
func _is_blocked(p: Vector3) -> bool:
	if absf(p.z - _wall.position.z) < 0.7:
		return true
	for rock: RockProp in _rocks.get_children():
		if Vector2(p.x - rock.position.x, p.z - rock.position.z).length() < maxf(rock.size.x, rock.size.z) * 0.45:
			return true
	for tree: RoomWall in _trees.get_children():
		if Vector2(p.x - tree.position.x, p.z - tree.position.z).length() < tree.size.x * 0.6:
			return true
	return false


func _build_tree(tree: RoomWall, rng: RandomNumberGenerator) -> void:
	var at: Transform3D = tree.global_transform
	_add_mesh(ComicMeshes.trunk(tree.size, rng), _material(ROCK_SHADER, {"base_color": Color(0.32, 0.25, 0.18),
			"edge_color": Color(0.46, 0.37, 0.26), "edge_width": 0.02, "edge_amount": 0.15, "moss_amount": 0.4}), at)
	var masses: Array[Vector4] = ComicMeshes.crown_masses(tree.size, rng)
	# La copa es la parte que se transparenta. El tronco queda.
	var crown := OccluderPart.new()
	var inside: ShaderMaterial = _material(LEAVES_SHADER, {"use_instance_normal": false})
	for mass: Vector4 in masses:
		var ball := SphereMesh.new()
		ball.radius = mass.w * 0.95
		ball.height = mass.w * 1.9 * 0.85
		ball.radial_segments = 16
		ball.rings = 8
		var center: Transform3D = at.translated_local(Vector3(mass.x, mass.y, mass.z))
		_add_covering_mesh(crown, ball, inside, center, true)
		# Un poco más que la bola: las hojas asoman.
		crown.add_ellipsoid(center, Vector3(1.0, 0.85, 1.0) * mass.w * 1.08)
	var leaves := MultiMeshInstance3D.new()
	leaves.name = "Leaves"
	leaves.multimesh = ComicMeshes.leaves(masses, 16.0, rng)
	leaves.material_override = _material(LEAVES_SHADER)
	leaves.transform = at
	_add_covering(crown, leaves, true)
	_occlusion.add_part(crown)


func _add_covering_mesh(part: OccluderPart, mesh: Mesh, material: ShaderMaterial, at: Transform3D,
		is_leaves: bool = false) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.transform = at
	_add_covering(part, instance, is_leaves)


## Agrega algo que puede tapar. Va dos veces: lo que se ve, que se transparenta, y una copia que
## solo da sombra y no cambia nunca.
func _add_covering(part: OccluderPart, geometry: GeometryInstance3D, is_leaves: bool) -> void:
	var shadow := geometry.duplicate() as GeometryInstance3D
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_comic.add_child(geometry)
	_comic.add_child(shadow)
	part.add_geometry(geometry, _see_through_material(geometry.material_override as ShaderMaterial, is_leaves))


## Material mientras está transparente: primero la distancia y después el dibujo de siempre. Va
## después de los avisos y los aros del piso (prioridad 0), para que se vean a través.
func _see_through_material(solid: ShaderMaterial, is_leaves: bool) -> ShaderMaterial:
	if _see_through.has(solid):
		return _see_through[solid]
	var paint: ShaderMaterial = solid.duplicate()
	paint.render_priority = 2
	var depth := ShaderMaterial.new()
	depth.shader = SEE_THROUGH_DEPTH_SHADER
	depth.set_shader_parameter("is_leaves", is_leaves)
	depth.render_priority = 1
	depth.next_pass = paint
	_see_through[solid] = depth
	return depth


func _add_mesh(mesh: Mesh, material: Material, at: Transform3D) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.transform = at
	_comic.add_child(instance)


func _rng(random_seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	return rng
