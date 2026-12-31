class_name ActorStage
extends TextureRect
## Un personaje en 3D adentro de un menú, en su propio mundo y con el estilo cómic (2026-12-30). Se dibuja
## a los píxeles reales de la pantalla: siempre nítido. Lo usan la guía (hace cada habilidad) y la charla
## con Yole.

const STYLE: ComicStyle = preload("res://data/visual/comic_style.tres")
const YOLE_SCENE: PackedScene = preload("res://scenes/hub/yole_sajor.tscn")
## De cerca, el contorno del juego (0,055 m) sería un manchón.
const OUTLINE := 0.011
## Cuánto espera quieto antes de repetir la habilidad.
const REST := 0.9

var camera: Camera3D
var yole: YoleSajor
var _view: SubViewport
var _world: Node3D
var _actor: Node3D
var _model: PlayerModel
var _weapons: AgucciWeapons
var _croco_weapon: CrocoWeapon
var _comic: ComicActors
var _moves: Array = []
var _move: int = 0
var _move_left: float = 0.0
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
	_actor = yole
	_dress(yole)


## `form`: la variante del modelo ("furia", "posesion") o "" para el de siempre.
func show_character(data: CharacterData, form: StringName, color: Color) -> void:
	if _actor != null:
		_actor.queue_free()
	_actor = Node3D.new()
	_actor.rotation.y = PI + 0.38
	_world.add_child(_actor)
	_model = null
	_weapons = null
	_croco_weapon = null
	_moves = []
	var path: String = data.model_variants.get(form, data.model_path)
	if path != "":
		_model = PlayerModel.new()
		_actor.add_child(_model)
		_model.setup(path, 2.0)
		if data.id == &"agucci":
			_weapons = AgucciWeapons.new()
			_actor.add_child(_weapons)
			_weapons.attach(_model)
			if form == &"posesion":
				_weapons.add_shadow_fx(_model)
		elif data.id == &"croco":
			_croco_weapon = CrocoWeapon.new()
			_actor.add_child(_croco_weapon)
			_croco_weapon.attach(_model)
	else:
		# Sin modelo, la misma cápsula que en el juego.
		_actor.add_child(_capsule(data, color))
	_dress(_actor)


## Repite estas animaciones en orden, con una pausa entre vuelta y vuelta.
func perform(moves: Array) -> void:
	_moves = moves
	_move = 0
	_move_left = 0.12


func current_model() -> PlayerModel:
	return _model


## Dibuja a los píxeles reales de la pantalla.
func fit() -> void:
	var pixels: Vector2 = size * get_viewport().get_final_transform().get_scale()
	var wanted := Vector2i(pixels.round()).clamp(Vector2i(16, 16), Vector2i(4096, 4096))
	if _view.size != wanted:
		_view.size = wanted


func _process(delta: float) -> void:
	fit()
	if _model == null:
		return
	_model.update(0.0, false, delta)
	if _moves.is_empty():
		return
	_move_left -= delta
	if _move_left > 0.0:
		return
	if _move >= _moves.size():
		_move = 0
		_move_left = REST
		return
	var animation: StringName = StringName(_moves[_move])
	_move += 1
	var time: float = _model.length_of(animation)
	_model.play_action(animation, time)
	_move_left = time
	hold_weapon_for(animation)


## Saca el arma que va con esa animación.
func hold_weapon_for(animation: StringName) -> void:
	if _weapons != null:
		if String(animation).begins_with("Cut"):
			_weapons.draw_katana()
		elif animation == &"Shoot":
			_weapons.draw_smg()
	elif _croco_weapon != null:
		_croco_weapon.set_form(CrocoWeapon.FORM_OF.get(animation, CrocoWeapon.Form.PISTOL))
		_croco_weapon.charge = 1.0 if animation == &"Rail" else (0.6 if animation == &"Aim" else 0.0)
		if animation in [&"Shotgun", &"Pistol", &"Rifle", &"Snipe"]:
			_croco_weapon.fire(1.6 if animation != &"Rifle" else 0.8)


func _dress(body: Node3D) -> void:
	_comic.dress(body, OUTLINE)


func _capsule(data: CharacterData, color: Color) -> Node3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = data.placeholder_radius
	mesh.height = data.placeholder_height
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position.y = data.placeholder_height * 0.5
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	var outline := ShaderMaterial.new()
	outline.shader = ComicActors.GAME_OUTLINE
	material.next_pass = outline
	node.material_override = material
	return node
