extends Control
## Visor del Tali nuevo (2026-12-30): el modelo de cerca, con el mismo material y contorno que en el
## juego. Arrastrar gira, la rueda acerca, TAB compara con el anterior y los números hacen cada animación.

const DATA: CharacterData = preload("res://data/characters/tali.tres")
const NEW_MODEL := "res://assets/models/characters/tali/tali.glb"
const OLD_MODEL := "res://assets/models/characters/tali/tali_prueba.glb"
const HEIGHT := 2.0
## Tecla -> [animación, velocidad al caminar o correr]. Con velocidad 0 se hace una vez.
const MOVES: Dictionary[Key, Array] = {
	KEY_1: [&"Idle", 0.0], KEY_2: [&"Walk", 2.0], KEY_3: [&"Run", 5.6], KEY_4: [&"Throw", 0.0],
	KEY_5: [&"Dodge", 0.0], KEY_6: [&"Call", 0.0], KEY_7: [&"Down", 0.0],
}

var stage: ActorStage
var model: PlayerModel
var showing_new: bool = true
var angle: float = 0.45
var tilt: float = 0.12
var distance: float = 5.2
var _speed: float = 0.0
var _downed: bool = false
var _title: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.color = Color(0.2, 0.23, 0.27)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	stage = ActorStage.new()
	stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(stage)
	_title = _label(28, 24)
	var help: Label = _label(18, 66)
	help.text = "TAB: nuevo / anterior     Arrastrar: girar     Rueda: acercar\n" \
			+ "1 quieto   2 caminar   3 correr   4 tirar la piedra   5 esquivar   6 el Llamado   7 caer"
	show_model(true)


func _label(font_size: int, top: float) -> Label:
	var label := Label.new()
	label.position = Vector2(28, top)
	label.add_theme_font_size_override("font_size", font_size)
	add_child(label)
	return label


func show_model(new_one: bool) -> void:
	showing_new = new_one
	var data: CharacterData = DATA.duplicate()
	data.model_path = NEW_MODEL if new_one else OLD_MODEL
	stage.show_character(data, &"", Color.WHITE)
	model = stage.current_model()
	# El visor maneja la velocidad y las caídas: el escenario del menú lo deja siempre quieto.
	stage.set_process(false)
	_title.text = "Tali nuevo" if new_one else "Tali anterior"
	_place()


func move(key: Key) -> void:
	var animation: StringName = MOVES[key][0]
	_speed = MOVES[key][1]
	_downed = animation == &"Down"
	if _speed == 0.0 and animation != &"Idle" and not _downed:
		model.play_action(animation, model.length_of(animation))


func _process(delta: float) -> void:
	stage.fit()
	model.update(_speed, _downed, delta)


func _place() -> void:
	var look := Vector3(0, lerpf(HEIGHT * 0.78, HEIGHT * 0.5, clampf((distance - 1.6) / 3.0, 0.0, 1.0)), 0)
	var from: Vector3 = Vector3(sin(angle) * cos(tilt), sin(tilt), cos(angle) * cos(tilt)) * distance
	stage.frame(look + from, look, 28.0)


func _unhandled_input(event: InputEvent) -> void:
	var drag := event as InputEventMouseMotion
	if drag != null and drag.button_mask & MOUSE_BUTTON_MASK_LEFT:
		angle -= drag.relative.x * 0.008
		tilt = clampf(tilt + drag.relative.y * 0.006, -0.1, 1.3)
		_place()
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		distance = clampf(distance * (0.9 if button.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1), 1.4, 9.0)
		_place()
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_TAB:
		show_model(not showing_new)
	elif MOVES.has(key.physical_keycode):
		move(key.physical_keycode)
