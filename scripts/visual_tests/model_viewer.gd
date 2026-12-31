extends Control
## Visor de los modelos nuevos (2026-12-30): cada personaje de cerca, con el mismo material, contorno y armas
## que en el juego. Las flechas cambian de personaje, F de forma (Furia, Sombra), TAB compara con el modelo
## anterior, arrastrar gira, la rueda acerca y los números hacen cada animación.

const CHARACTERS: Array[StringName] = [&"tali", &"croco", &"agucci", &"pipo", &"champaka", &"maestro"]
## El modelo anterior de cada uno, por forma. Sin nada acá, no hay con qué comparar.
const OLD: Dictionary[StringName, Dictionary] = {
	&"tali": {&"": "tali/tali_prueba.glb", &"furia": "tali/tali_furia_prueba.glb"},
	&"agucci": {&"": "agucci/agucci_prueba.glb", &"posesion": "agucci/agucci_sombra_prueba.glb"},
	&"pipo": {&"": "pipo/pipo_prueba.glb"},
	&"champaka": {&"": "champaka/champaka_prueba.glb"},
	&"maestro": {&"": "maestro/maestro_prueba.glb", &"stewie": "maestro/stewie_prueba.glb"},
}
## Los que acompañan a un personaje: se ven con F, como una forma más.
const COMPANIONS: Dictionary[StringName, Dictionary] = {&"maestro": {&"stewie": "maestro/stewie.glb"}}
const FOLDER := "res://assets/models/characters/"
const HEIGHT := 2.0
const SPEEDS: Dictionary[StringName, float] = {&"Walk": 2.0, &"Run": 5.6}
const KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_Q, KEY_W, KEY_E,
		KEY_R, KEY_T, KEY_Y, KEY_U, KEY_I, KEY_O, KEY_P]

var stage: ActorStage
var model: PlayerModel
var who: int = 0
var form: StringName = &""
var showing_new: bool = true
var angle: float = 0.45
var tilt: float = 0.12
var distance: float = 5.2
var _moves: Array[StringName] = []
var _speed: float = 0.0
var _downed: bool = false
var _title: Label
var _help: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.color = Color(0.36, 0.42, 0.36)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	stage = ActorStage.new()
	stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(stage)
	_title = _label(28, 24)
	_help = _label(18, 66)
	show_character(0)


func _label(font_size: int, top: float) -> Label:
	var label := Label.new()
	label.position = Vector2(28, top)
	label.add_theme_font_size_override("font_size", font_size)
	add_child(label)
	return label


func show_character(index: int) -> void:
	who = wrapi(index, 0, CHARACTERS.size())
	form = &""
	show_model(true)


func show_model(new_one: bool) -> void:
	var id: StringName = CHARACTERS[who]
	var data: CharacterData = load("res://data/characters/%s.tres" % id)
	var old: String = OLD.get(id, {}).get(form, "")
	var friend: String = COMPANIONS.get(id, {}).get(form, "")
	showing_new = new_one or old == ""
	if not showing_new or friend != "":
		data = data.duplicate()
		data.model_path = FOLDER + (friend if showing_new else old)
		data.model_variants = {}
	stage.show_character(data, form if showing_new and friend == "" else &"", Color.WHITE)
	model = stage.current_model()
	# El visor maneja la velocidad y las caídas: el escenario del menú lo deja siempre quieto.
	stage.set_process(false)
	_speed = 0.0
	_downed = false
	_moves = model.animations() if model != null else ([] as Array[StringName])
	_title.text = "%s%s - modelo %s" % [data.display_name, " (%s)" % form if form != &"" else "", "nuevo" if showing_new else "anterior"]
	var lines: PackedStringArray = ["Flechas: otro personaje     Arrastrar: girar     Rueda: acercar"
			+ ("     TAB: nuevo / anterior" if old != "" else "") + ("     F: otra forma" if _forms().size() > 1 else ""), ""]
	for i: int in mini(_moves.size(), KEYS.size()):
		lines.append("%s   %s" % [OS.get_keycode_string(KEYS[i]), _moves[i]])
	_help.text = "\n".join(lines)
	_place()


func _forms() -> Array:
	var data: CharacterData = load("res://data/characters/%s.tres" % CHARACTERS[who])
	return [&""] + data.model_variants.keys() + COMPANIONS.get(CHARACTERS[who], {}).keys()


func move(animation: StringName) -> void:
	_speed = SPEEDS.get(animation, 0.0)
	_downed = animation == &"Down"
	model.stop_action()
	stage.hold_weapon_for(animation)
	if _speed == 0.0 and animation != &"Idle" and not _downed:
		model.play_action(animation, model.length_of(animation))


func _process(delta: float) -> void:
	stage.fit()
	if model != null:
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
	match key.physical_keycode:
		KEY_TAB:
			show_model(not showing_new)
		KEY_RIGHT:
			show_character(who + 1)
		KEY_LEFT:
			show_character(who - 1)
		KEY_F:
			var forms: Array = _forms()
			form = forms[(forms.find(form) + 1) % forms.size()]
			show_model(true)
		_:
			var index: int = KEYS.find(key.physical_keycode)
			if index >= 0 and index < _moves.size():
				move(_moves[index])
