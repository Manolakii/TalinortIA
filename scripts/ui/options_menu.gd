class_name OptionsMenu
extends Control
## Opciones (pedido del grupo): se abre desde la pausa. Cualquier jugador lo maneja:
## arriba / abajo para elegir, izquierda / derecha para cambiar, B o Esc para volver.
## Todo se guarda en user://settings.cfg.

signal closed

const ROW_COLOR := Color(0.85, 0.8, 0.7)
const SELECTED_COLOR := Color(1.0, 0.82, 0.3)
const QUALITIES: Array[StringName] = [&"low", &"medium", &"high"]
const QUALITY_NAMES: Array[String] = ["Baja", "Media", "Alta"]
const ROWS: Array[String] = ["Volumen general", "Música", "Efectos", "Calidad gráfica",
		"Pantalla completa", "Sacudida de cámara", "Números de daño", "Vibración del joystick",
		"Consejos de la primera vez", "Volver"]

var selected: int = 0
var _labels: Array[Label] = []
var _wait: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	# Panel de bronce con el título en un cartel de pergamino (UiSkin).
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", -14)
	center.add_child(outer)
	var scroll := PanelContainer.new()
	scroll.add_theme_stylebox_override("panel", UiSkin.box("cartel"))
	scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	scroll.custom_minimum_size = Vector2(380, 0)
	scroll.z_index = 1
	outer.add_child(scroll)
	var title := UiSkin.label("Opciones", 32, "title", UiSkin.INK, 0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scroll.add_child(title)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiSkin.box("panel"))
	panel.custom_minimum_size = Vector2(640, 0)
	outer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	box.add_child(Control.new())
	for i: int in ROWS.size():
		var row := _label(24)
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.mouse_entered.connect(func() -> void:
			if selected != i:
				selected = i
				_refresh())
		row.gui_input.connect(_on_row_input.bind(i))
		box.add_child(row)
		_labels.append(row)
	var hint := UiSkin.label("Arriba / abajo para elegir · Izquierda / derecha para cambiar · B o Esc para volver",
			15, "body", UiSkin.TEXT_DIM, 4)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)
	var bottom := Control.new()
	bottom.custom_minimum_size = Vector2(0, 8)
	box.add_child(bottom)
	_refresh()


## Con el mouse: clic izquierdo cambia hacia adelante, clic derecho hacia atrás.
func _on_row_input(event: InputEvent, index: int) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed:
		return
	selected = index
	if index == ROWS.size() - 1:
		close()
	elif click.button_index == MOUSE_BUTTON_LEFT:
		change(1)
	elif click.button_index == MOUSE_BUTTON_RIGHT:
		change(-1)


func open() -> void:
	visible = true
	selected = 0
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
	selected = wrapi(selected + step, 0, ROWS.size())
	Sound.play("ui_move", -6.0, 0.0)
	_refresh()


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
	_refresh()


func close() -> void:
	visible = false
	for slot: PlayerSlot in PlayerManager.active_slots():
		slot.input.consume_all()
	closed.emit()


func _step_volume(value: float, step: int) -> float:
	return clampf(snappedf(value + 0.1 * step, 0.1), 0.0, 1.0)


func _value_text(index: int) -> String:
	match index:
		0:
			return "%d%%" % roundi(GameSettings.master_volume * 100.0)
		1:
			return "%d%%" % roundi(GameSettings.music_volume * 100.0)
		2:
			return "%d%%" % roundi(GameSettings.sfx_volume * 100.0)
		3:
			var index_q: int = QUALITIES.find(GameSettings.current_preset_id)
			return QUALITY_NAMES[maxi(index_q, 0)]
		4:
			return "Sí" if GameSettings.fullscreen else "No"
		5:
			return "%d%%" % roundi(GameSettings.shake_scale * 100.0)
		6:
			return "Sí" if GameSettings.damage_numbers else "No"
		7:
			return "Sí" if GameSettings.vibration else "No"
		8:
			return "Sí" if GameSettings.hints else "No"
	return ""


func _refresh() -> void:
	for i: int in _labels.size():
		var value: String = _value_text(i)
		var on: bool = i == selected
		_labels[i].text = ROWS[i] + ("   ‹ %s ›" % value if value != "" else "")
		_labels[i].add_theme_color_override("font_color", SELECTED_COLOR if on else ROW_COLOR)
		_labels[i].add_theme_stylebox_override("normal", UiSkin.box("placa") if on else StyleBoxEmpty.new())


func _label(font_size: int) -> Label:
	var label := UiSkin.label("", font_size, "body", ROW_COLOR, 6)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label
