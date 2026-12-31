class_name ActorStage
extends TextureRect
## Un personaje en 3D adentro de un menú, en su propio mundo y con el estilo cómic (2026-12-30). Se dibuja
## a los píxeles reales de la pantalla: siempre nítido. Lo usan la guía (hace cada habilidad) y la charla
## con Yole.

const STYLE: ComicStyle = preload("res://data/visual/comic_style.tres")
const YOLE_SCENE: PackedScene = preload("res://scenes/hub/yole_sajor.tscn")
## De cerca, el contorno del juego (0,055 m) sería un manchón.
const OUTLINE := 0.011

var camera: Camera3D
var yole: YoleSajor
var _view: SubViewport
var _world: Node3D
var _figure: ActorFigure
var _comic: ComicActors
var _camera_tween: Tween
var _look_at: Vector3


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	add_child(_view)
	_world = Node3D.new()
	_view.add_child(_world)
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.72, 0.82)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.environment = env
	_world.add_child(environment)
	_sun(Vector3(-38, 32, 0), Color(1.0, 0.92, 0.8), 0.8)
	camera = Camera3D.new()
	_world.add_child(camera)
	_comic = ComicActors.new()
	_comic.style = STYLE
	_world.add_child(_comic)
	texture = _view.get_texture()


func _sun(angles: Vector3, color: Color, energy: float) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = angles
	sun.light_color = color
	sun.light_energy = energy
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 12.0
	_world.add_child(sun)


## Pone la cámara en `from` mirando a `at`. Con `time`, va hasta ahí.
func frame(from: Vector3, at: Vector3, fov: float, time: float = 0.0) -> void:
	if _camera_tween != null:
		_camera_tween.kill()
	if time <= 0.0:
		_look_at = at
		camera.fov = fov
		_place_camera(from)
		return
	var start: Vector3 = camera.position
	var start_look: Vector3 = _look_at
	var start_fov: float = camera.fov
	_camera_tween = create_tween()
	_camera_tween.tween_method(func(t: float) -> void:
		_look_at = start_look.lerp(at, t)
		camera.fov = lerpf(start_fov, fov, t)
		_place_camera(start.lerp(from, t)), 0.0, 1.0, time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _place_camera(from: Vector3) -> void:
	camera.look_at_from_position(from, _look_at)


func show_yole() -> void:
	yole = YOLE_SCENE.instantiate()
	yole.rotation.y = PI
	_world.add_child(yole)
	_dress(yole)


## `form`: la variante del modelo ("furia", "posesion") o "" para el de siempre.
func show_character(data: CharacterData, form: StringName, color: Color) -> void:
	if _figure != null:
		_figure.queue_free()
	_figure = ActorFigure.new()
	_figure.rotation.y = PI + 0.38
	_world.add_child(_figure)
	_figure.setup(data, form, color)
	_dress(_figure)


## Repite estas animaciones en orden, con una pausa entre vuelta y vuelta.
func perform(moves: Array) -> void:
	_figure.perform(moves)


func current_model() -> PlayerModel:
	return _figure.model


## Dibuja a los píxeles reales de la pantalla.
func fit() -> void:
	var pixels: Vector2 = size * get_viewport().get_final_transform().get_scale()
	var wanted := Vector2i(pixels.round()).clamp(Vector2i(16, 16), Vector2i(4096, 4096))
	if _view.size != wanted:
		_view.size = wanted


func _process(delta: float) -> void:
	fit()
	if _figure != null:
		_figure.advance(delta)


## Saca el arma que va con esa animación.
func hold_weapon_for(animation: StringName) -> void:
	_figure.hold_weapon_for(animation)


func _dress(body: Node3D) -> void:
	_comic.dress(body, OUTLINE)
