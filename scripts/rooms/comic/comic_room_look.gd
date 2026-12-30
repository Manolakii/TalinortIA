class_name ComicRoomLook
extends Node
## Aspecto cómic de las salas de la partida (2026-12-29; desde el 2026-12-30, de todo el Stage 1). F5
## cambia entre el cómic y el aspecto anterior, en el momento.
##
## La sala se arma como siempre y esto se pone arriba: escenario (ComicScenery), personajes
## (ComicActors), luz y transparencia de lo que tapa. Apagado, todo vuelve a como estaba.

const STYLE: ComicStyle = preload("res://data/visual/comic_style.tres")
const TOGGLE_KEY := KEY_F5

## Queda como lo dejaron hasta cerrar el juego.
static var wanted: bool = true
## Materiales transparentes que ya se dibujaron una vez.
static var _warmed: Dictionary[Material, bool] = {}

## ¿Se está viendo el cómic?
var shown: bool = false
var actors: ComicActors
var scenery: ComicScenery
var _world: WorldEnvironment
var _sun: DirectionalLight3D
var _occlusion: OcclusionHelper
var _ground: GroundWithGrass
var _walls: Array[StaticBody3D] = []
## Puertas de la sala (RoomDoor). Sin tipo, porque la del Desafío se borra al usarla.
var _doors: Array = []
var _inside: Rect2
var _comic_environment: Environment
var _game_environment: Environment
var _comic_sun_color: Color
var _comic_sun_energy: float
var _game_sun: Array = []  # color, energía, suavidad de la sombra


func _init() -> void:
	name = "ComicRoomLook"
	# También en pausa, para poder comparar con la imagen quieta.
	process_mode = Node.PROCESS_MODE_ALWAYS


## `stage`: la partida (los nodos fijos que comparten todas las salas).
func setup(stage: Node3D) -> void:
	_world = stage.get_node("WorldEnvironment")
	_sun = stage.get_node("Sun")
	_occlusion = stage.get_node("Occlusion")
	_ground = stage.get_node("Ground")
	_walls.assign(stage.get_node("Walls").get_children())
	# El piso entre las paredes del borde.
	_inside = Rect2(_walls[0].global_position.x, _walls[0].global_position.z, 0, 0)
	for wall: StaticBody3D in _walls:
		_inside = _inside.expand(Vector2(wall.global_position.x, wall.global_position.z))
	_inside = _inside.grow(-0.5)
	actors = ComicActors.new()
	actors.style = STYLE
	add_child(actors)
	Events.quality_changed.connect(func(_preset: QualityPreset) -> void:
		GameSettings.apply_to_environment(_comic_environment))


## Prepara la sala recién armada. `light` es la luz que le tocó y `day` la de día del 1-1, con la que
## se eligieron los colores.
func enter(room: Node3D, light: LightPreset, day: LightPreset, palette: ComicPalette, weather: bool = false) -> void:
	leave()
	_prepare_light(light, day, palette, weather)
	scenery = ComicScenery.new()
	scenery.name = "ComicScenery"
	add_child(scenery)
	var pieces: Array[Node] = [room]
	var area := Rect2(-_ground.grass_area * 0.5, _ground.grass_area)
	scenery.light_level = actors.light_level
	scenery.build(STYLE, _ground, _walls, pieces, _inside, area, palette)
	scenery.set_shown(false)
	for child: Node in room.get_children():
		if child is RoomDoor:
			add_door(child)
	actors.room = room
	actors.scenery = scenery
	set_shown(wanted)
	_prewarm()


## Lo transparente se dibuja una vez, diminuto y delante de la cámara, mientras carga la sala. Si no, la
## placa lo prepara recién cuando alguien queda tapado, y la primera vez en cada compu se congela.
func _prewarm() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var samples: Dictionary[Material, Mesh] = scenery.see_through_samples()
	for material: Material in samples:
		if _warmed.has(material):
			continue
		_warmed[material] = true
		var sample := MeshInstance3D.new()
		sample.mesh = samples[material]
		sample.material_override = material
		sample.transparency = OccluderPart.FADED
		sample.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sample.scale = Vector3.ONE * 0.002
		sample.position = Vector3(0, 0, -5)
		camera.add_child(sample)
		get_tree().create_timer(0.5).timeout.connect(sample.queue_free)


## Se va de la sala: todo como estaba.
func leave() -> void:
	if scenery == null:
		return
	set_shown(false)
	scenery.remove()
	scenery = null
	actors.scenery = null
	actors.room = null
	_doors.clear()


## Le da el dibujo cómico a una puerta. También a las que aparecen con la sala empezada.
func add_door(door: RoomDoor) -> void:
	if scenery == null or door in _doors:
		return
	_doors.append(door)
	# La lista de partes es la misma que ya usa OcclusionHelper.
	scenery.parts.append_array(door.prepare_comic())
	door.set_comic(shown)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if scenery != null and key.pressed and not key.echo and key.physical_keycode == TOGGLE_KEY:
		set_on(not wanted)
		get_viewport().set_input_as_handled()


func set_on(value: bool) -> void:
	wanted = value
	if scenery != null:
		set_shown(value)


func set_shown(value: bool) -> void:
	if value == shown:
		return
	shown = value
	scenery.set_shown(value)
	actors.set_active(value)
	for door: Variant in _doors:
		if is_instance_valid(door):
			(door as RoomDoor).set_comic(value)
	var no_parts: Array[OccluderPart] = []
	_occlusion.set_parts(scenery.parts if value else no_parts)
	var stage: Node = get_parent()
	if value:
		_game_environment = _world.environment
		# El tinte de sala puede estar a mitad de camino: el color de verdad es el que anotó la sala.
		_game_sun = [stage.get_meta(&"sun_color", _sun.light_color), stage.get_meta(&"sun_energy", _sun.light_energy),
				_sun.shadow_blur]
		_world.environment = _comic_environment
		_set_sun(_comic_sun_color, _comic_sun_energy, STYLE.shadow_blur)
	else:
		_world.environment = _game_environment
		GameSettings.apply_to_environment(_game_environment)
		_set_sun(_game_sun[0], _game_sun[1], _game_sun[2])


func _set_sun(color: Color, energy: float, blur: float) -> void:
	_sun.light_color = color
	_sun.light_energy = energy
	_sun.shadow_blur = blur
	get_parent().set_meta(&"sun_color", color)
	get_parent().set_meta(&"sun_energy", energy)


## La luz cómica cambia en la misma proporción que la del juego. De noche o con lluvia (`weather`), entera;
## de día, cada lugar dice cuánto la sigue, porque sus colores ya vienen elegidos.
func _prepare_light(light: LightPreset, day: LightPreset, palette: ComicPalette, weather: bool) -> void:
	_comic_environment = STYLE.environment.duplicate()
	GameSettings.apply_to_environment(_comic_environment)
	_comic_environment.ambient_light_color *= palette.ambient_tint
	_comic_sun_color = STYLE.sun_color
	_comic_sun_energy = STYLE.sun_energy
	actors.light_level = 1.0
	if light == null or day == null or light == day:
		return
	var follow: float = 1.0 if weather else palette.light_follow
	_comic_sun_color = _scaled(STYLE.sun_color, light.sun_color, day.sun_color, follow)
	_comic_sun_energy *= lerpf(1.0, light.sun_energy / day.sun_energy, follow)
	var ambient: float = maxf(light.ambient_energy / day.ambient_energy, STYLE.darkest_light_level)
	actors.light_level = minf(ambient, 1.0)
	var env: Environment = _comic_environment
	env.ambient_light_energy *= ambient
	env.background_color = env.background_color * ambient
	env.fog_light_color = _scaled(env.fog_light_color, light.fog_color, day.fog_color, follow)
	env.fog_density *= lerpf(1.0, light.fog_density / day.fog_density, follow)
	env.adjustment_saturation *= lerpf(1.0, light.saturation / day.saturation, follow)
	env.adjustment_contrast *= lerpf(1.0, light.contrast / day.contrast, follow)


func _scaled(base: Color, now: Color, reference: Color, follow: float) -> Color:
	return base * Color.WHITE.lerp(Color(now.r / reference.r, now.g / reference.g, now.b / reference.b), follow)
