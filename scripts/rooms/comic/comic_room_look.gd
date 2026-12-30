class_name ComicRoomLook
extends Node
## Aspecto cómic de una sala de la partida (2026-12-29). Solo lo tienen las salas de
## StageRoomsConfig.comic_rooms. F5 cambia entre el aspecto actual y el cómic, en el momento.
##
## La sala se arma como siempre y esto se pone arriba: escenario (ComicScenery), personajes
## (ComicActors), luz y transparencia de lo que tapa. Apagado, todo vuelve a como estaba.

const STYLE: ComicStyle = preload("res://data/visual/comic_style.tres")
const TOGGLE_KEY := KEY_F5
const HINT := "F5: cambiar entre el aspecto actual y el estilo cómic (prueba)"

## Queda como lo dejaron hasta cerrar el juego. Arranca con el aspecto actual.
static var wanted: bool = false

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
func enter(room: Node3D, light: LightPreset, day: LightPreset) -> void:
	leave()
	scenery = ComicScenery.new()
	scenery.name = "ComicScenery"
	add_child(scenery)
	var pieces: Array[Node] = [room]
	var area := Rect2(-_ground.grass_area * 0.5, _ground.grass_area)
	scenery.build(STYLE, _ground, _walls, pieces, _inside, area)
	scenery.set_shown(false)
	for child: Node in room.get_children():
		if child is RoomDoor:
			add_door(child)
	_prepare_light(light, day)
	set_shown(wanted)


## Se va de la sala: todo como estaba.
func leave() -> void:
	if scenery == null:
		return
	set_shown(false)
	scenery.remove()
	scenery = null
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


## De noche o con lluvia, la luz cómica cambia en la misma proporción que la del juego.
func _prepare_light(light: LightPreset, day: LightPreset) -> void:
	_comic_environment = STYLE.environment.duplicate()
	GameSettings.apply_to_environment(_comic_environment)
	_comic_sun_color = STYLE.sun_color
	_comic_sun_energy = STYLE.sun_energy
	actors.light_level = 1.0
	if light == null or day == null or light == day:
		return
	_comic_sun_color = _scaled(STYLE.sun_color, light.sun_color, day.sun_color)
	_comic_sun_energy *= light.sun_energy / day.sun_energy
	var ambient: float = maxf(light.ambient_energy / day.ambient_energy, STYLE.darkest_light_level)
	actors.light_level = minf(ambient, 1.0)
	var env: Environment = _comic_environment
	env.ambient_light_energy *= ambient
	env.background_color = env.background_color * ambient
	env.fog_light_color = _scaled(env.fog_light_color, light.fog_color, day.fog_color)
	env.fog_density *= light.fog_density / day.fog_density
	env.adjustment_saturation *= light.saturation / day.saturation
	env.adjustment_contrast *= light.contrast / day.contrast


func _scaled(base: Color, now: Color, reference: Color) -> Color:
	return Color(base.r * now.r / reference.r, base.g * now.g / reference.g, base.b * now.b / reference.b)
