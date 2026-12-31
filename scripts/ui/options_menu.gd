class_name OptionsMenu
extends Control
## Opciones (pedido del grupo): se abre desde la pausa o el menú de inicio. Cualquier jugador lo maneja:
## arriba / abajo para elegir, izquierda / derecha para cambiar, B o Esc para volver.
## Es parte de la pausa, así que se ve igual (2026-12-31, pedido del grupo): fondo desenfocado, título en
## pergamino y letras que se ponen amarillas (SettingsList).
## Todo se guarda en user://settings.cfg.

signal closed

const BACKDROP: Shader = preload("res://assets/shaders/ui/pause_backdrop.gdshader")
const QUALITIES: Array[StringName] = [&"low", &"medium", &"high"]
const QUALITY_NAMES: Array[String] = ["Baja", "Media", "Alta"]
const ROWS: Array[String] = ["Volumen general", "Música", "Efectos", "Calidad gráfica",
		"Pantalla completa", "Sacudida de cámara", "Números de daño", "Vibración del joystick",
		"Consejos de la primera vez", "Volver"]

## Una línea que explica la opción marcada.
const NOTES: Array[String] = ["Todo el sonido del juego", "Solo la música", "Golpes, pasos, avisos y voces",
		"Si el juego va lento, bajala", "O en una ventana", "Cuánto tiembla la pantalla con los golpes fuertes",
		"Cuánto saca cada golpe, arriba del enemigo", "Con los golpes que das y los que recibís",
		"Al volver a prenderlos, salen todos de nuevo", ""]

## Abierto desde la pausa: el fondo desenfocado ya está puesto.
var over_pause: bool = false
var selected: int:
	get:
		return _list.selected
	set(value):
		_list.selected = value
var _list := SettingsList.new()
var _content: Control
var _note: Label
var _wait: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if not over_pause:
		var backdrop := ColorRect.new()
		backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var material := ShaderMaterial.new()
		material.shader = BACKDROP
		backdrop.material = material
		add_child(backdrop)
	_content = Control.new()
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(column)
	var scroll := PanelContainer.new()
	scroll.add_theme_stylebox_override("panel", UiSkin.box("cartel"))
	scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	scroll.custom_minimum_size = Vector2(500, 0)
	column.add_child(scroll)
	scroll.add_child(_label("Opciones", 52, "title", UiSkin.INK, 0))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	column.add_child(gap)
	_list.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_list.moved.connect(_refresh)
	_list.chosen.connect(func(_id: StringName, _by_mouse: bool) -> void: close())
	_list.nudged.connect(change)
	column.add_child(_list)
	_note = _label("", 21, "body", UiSkin.BRONZE_LIGHT, 5)
	_note.custom_minimum_size = Vector2(0, 34)
	column.add_child(_note)
	var keys := _label("Arriba y abajo para moverte  ·  Izquierda y derecha para cambiar  ·  B o Esc para volver",
			17, "body", UiSkin.TEXT_DIM, 4)
	keys.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	keys.offset_bottom = -34.0
	_content.add_child(keys)
	_list.set_entries(ROWS.map(func(row: String) -> Array: return [StringName(row), row]))
	_refresh()


func open() -> void:
	visible = true
	_list.set_entries(ROWS.map(func(row: String) -> Array: return [StringName(row), row]))
	UiMotion.pop_in(_content)
	_wait = 0.15
	for slot: PlayerSlot in PlayerManager.active_slots():
		slot.input.consume_all()
	_refresh()


func _physics_process(delta: float) -> void:
	if not visible:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	var slots: Array = PlayerManager.active_slots()
	if slots.is_empty():
		# Menú de inicio: todavía no se unió nadie, vale cualquier teclado o joystick.
		_handle(Input.is_action_just_pressed(&"ui_cancel"), Input.is_action_just_pressed(&"ui_up"),
				Input.is_action_just_pressed(&"ui_down"), Input.is_action_just_pressed(&"ui_left"),
				Input.is_action_just_pressed(&"ui_right"), Input.is_action_just_pressed(&"ui_accept"))
		return
	for slot: PlayerSlot in slots:
		var input: PlayerInput = slot.input
		if _handle(input.just_pressed(PlayerInput.Action.BACK) or input.just_pressed(PlayerInput.Action.PAUSE),
				input.just_pressed(PlayerInput.Action.UP), input.just_pressed(PlayerInput.Action.DOWN),
				input.just_pressed(PlayerInput.Action.LEFT), input.just_pressed(PlayerInput.Action.RIGHT),
				input.just_pressed(PlayerInput.Action.CONFIRM) or input.just_pressed(PlayerInput.Action.INTERACT)):
			return


## Devuelve true si se cerró.
func _handle(back: bool, up: bool, down: bool, left: bool, right: bool, confirm: bool) -> bool:
	if back:
		close()
		return true
	if up:
		move(-1)
	elif down:
		move(1)
	elif left:
		change(-1)
	elif right:
		change(1)
	elif confirm:
		if selected == ROWS.size() - 1:
			close()
			return true
		change(1)
	return false


func move(step: int) -> void:
	_list.move(step)


## Cambia la opción marcada (también lo usan los tests).
func change(step: int) -> void:
	match selected:
		0:
			GameSettings.master_volume = _step_volume(GameSettings.master_volume, step)
		1:
			GameSettings.music_volume = _step_volume(GameSettings.music_volume, step)
		2:
			GameSettings.sfx_volume = _step_volume(GameSettings.sfx_volume, step)
		3:
			var index: int = QUALITIES.find(GameSettings.current_preset_id)
			GameSettings.set_quality(QUALITIES[clampi(index + step, 0, QUALITIES.size() - 1)])
		4:
			GameSettings.set_fullscreen(not GameSettings.fullscreen)
		5:
			GameSettings.shake_scale = clampf(snappedf(GameSettings.shake_scale + 0.25 * step, 0.25), 0.0, 1.0)
		6:
			GameSettings.damage_numbers = not GameSettings.damage_numbers
		7:
			GameSettings.vibration = not GameSettings.vibration
		8:
			# Al volver a prenderlos, salen todos de nuevo desde el principio.
			GameSettings.hints = not GameSettings.hints
			if GameSettings.hints:
				Hints.reset()
		_:
			return
	GameSettings.apply_audio()
	GameSettings.save_options()
	Sound.play("ui_confirm", -6.0, 0.0)
	_list.nudge(step)
	_refresh()


func close() -> void:
	visible = false
	for slot: PlayerSlot in PlayerManager.active_slots():
		slot.input.consume_all()
	closed.emit()


func _step_volume(value: float, step: int) -> float:
	return clampf(snappedf(value + 0.1 * step, 0.1), 0.0, 1.0)


## Lo que se muestra al lado de cada opción: un texto y, si es una cantidad, cuántas gemas van prendidas.
func _value(index: int) -> Dictionary:
	match index:
		0:
			return _amount(GameSettings.master_volume, 10)
		1:
			return _amount(GameSettings.music_volume, 10)
		2:
			return _amount(GameSettings.sfx_volume, 10)
		3:
			var quality: int = maxi(QUALITIES.find(GameSettings.current_preset_id), 0)
			return {"text": QUALITY_NAMES[quality], "first": quality == 0, "last": quality == QUALITIES.size() - 1}
		4:
			return _yes_no(GameSettings.fullscreen)
		5:
			return _amount(GameSettings.shake_scale, 4)
		6:
			return _yes_no(GameSettings.damage_numbers)
		7:
			return _yes_no(GameSettings.vibration)
		8:
			return _yes_no(GameSettings.hints)
	return {}


func _amount(value: float, steps: int) -> Dictionary:
	return {"text": "%d%%" % roundi(value * 100.0), "steps": steps, "lit": roundi(value * steps),
			"first": value <= 0.001, "last": value >= 0.999}


func _yes_no(value: bool) -> Dictionary:
	return {"text": "Sí" if value else "No", "off": not value}


func _refresh() -> void:
	for i: int in ROWS.size():
		_list.set_value(i, _value(i))
	_note.text = NOTES[selected]


func _label(text: String, font_size: int, kind: String, color: Color, outline: int) -> Label:
	var label := UiSkin.label(text, font_size, kind, color, outline)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
