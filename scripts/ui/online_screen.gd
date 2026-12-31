extends Control
## Jugar online, cada uno en su compu (2026-12-30): crear una partida o unirse a la de un amigo con su
## código. Las partidas abiertas en la misma red aparecen solas. Después se pasa a la pantalla de
## unión, que es la de siempre.

const JOIN_SCENE := "res://scenes/ui/join_screen.tscn"
const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const BACKGROUND := "res://assets/ui/menu/fondo_menu.jpg"
const LIST_ROWS := 3
## A los tantos segundos de no poder entrar, se muestra el plan B (los dos códigos).
const PLAN_B_TIME := 7.0

var _create: Button
var _code: LineEdit
var _join: Button
var _back: Button
var _status: Label
var _lan_box: VBoxContainer
var _busy: Control
var _busy_text: Label
var _trying_time: float = -1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Sound.music("birig_bamba")
	Net.stop()
	PlayerManager.reset()
	_build()
	Net.joined.connect(_on_joined)
	Net.failed.connect(_on_failed)
	Net.link.changed.connect(_refresh)
	Net.link.start_listening()
	_create.grab_focus.call_deferred()
	_refresh()


func _exit_tree() -> void:
	Net.link.stop_listening()


func _process(delta: float) -> void:
	if _trying_time < 0.0:
		return
	_trying_time += delta
	if _trying_time > PLAN_B_TIME and Net.my_code != "":
		_busy_text.text = "Todavía no entra. Capaz que el router de tu amigo no deja pasar.\n\n" \
				+ "Pasale este código: %s\nQue lo copie y apriete V en su pantalla de unión.\n\nEsc o B: cancelar" % Net.my_code


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		if Net.connecting:
			Net.stop()
			_set_busy("")
			_status.text = ""
			_join.grab_focus()
		else:
			_go(MENU_SCENE)


func _on_create() -> void:
	Sound.play("ui_confirm", -4.0, 0.0)
	_set_busy("Creando la partida...")
	Net.host_game()


func _on_paste() -> void:
	_code.text = DisplayServer.clipboard_get().strip_edges().left(60)
	_status.text = "" if _code.text != "" else "No hay nada copiado todavía."
	_join.grab_focus()


func _on_join() -> void:
	var target: Dictionary = JoinCode.parse(_code.text, Net.PORT)
	if target.is_empty():
		Sound.play("ui_error")
		_status.text = "Ese código no es. Fijate que no falte ninguna letra." if _code.text.strip_edges() != "" \
				else "Escribí el código que te pasó tu amigo."
		_code.grab_focus()
		return
	_join_to(target["ip"], target["port"])


func _join_to(ip: String, port: int) -> void:
	Sound.play("ui_confirm", -4.0, 0.0)
	_set_busy("Entrando a la partida...\n\nEsc o B: cancelar")
	_trying_time = 0.0
	Net.join_game(ip, port)


func _on_joined() -> void:
	_go(JOIN_SCENE)


func _on_failed(text: String) -> void:
	Sound.play("ui_error")
	_set_busy("")
	_status.text = text
	_create.grab_focus()


func _set_busy(text: String) -> void:
	_trying_time = -1.0
	_busy.visible = text != ""
	_busy_text.text = text
	if text != "":
		get_viewport().gui_release_focus()


func _go(scene: String) -> void:
	if is_inside_tree():
		get_tree().change_scene_to_file(scene)


## Partidas abiertas en esta red.
func _refresh() -> void:
	for child: Node in _lan_box.get_children():
		child.queue_free()
	var shown: int = 0
	for ip: String in Net.link.lan_games:
		if shown >= LIST_ROWS:
			break
		var game: Dictionary = Net.link.lan_games[ip]
		var button := _button("Partida en %s  ·  %d de 4" % [ip, game["players"]], 20)
		button.pressed.connect(_join_to.bind(ip, game["port"]))
		_lan_box.add_child(button)
		shown += 1
	if shown == 0:
		_lan_box.add_child(UiSkin.label("Buscando... si alguien crea una en esta misma red, aparece acá.", 17,
				"body", UiSkin.TEXT_DIM, 4))


func _build() -> void:
	var back := ColorRect.new()
	back.color = Color(0.05, 0.04, 0.03)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	if ResourceLoader.exists(BACKGROUND):
		var art := TextureRect.new()
		art.texture = load(BACKGROUND)
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.modulate = Color(0.32, 0.3, 0.28)
		add_child(art)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.custom_minimum_size = Vector2(720, 0)
	center.add_child(column)
	var scroll := PanelContainer.new()
	scroll.add_theme_stylebox_override("panel", UiSkin.box("cartel"))
	scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	scroll.custom_minimum_size = Vector2(520, 0)
	column.add_child(scroll)
	var title := UiSkin.label("Jugar online", 44, "title", UiSkin.INK, 0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scroll.add_child(title)

	_create = _button("Crear una partida", 26)
	_create.pressed.connect(_on_create)
	_panel(column, "Uno la crea y le pasa el código a los demás").add_child(_create)

	var join_box: VBoxContainer = _panel(column, "Unirte con el código de un amigo")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	join_box.add_child(row)
	_code = LineEdit.new()
	_code.placeholder_text = "Código (o la IP)"
	_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_code.custom_minimum_size = Vector2(0, 58)
	_code.add_theme_font_size_override("font_size", 26)
	_code.text_submitted.connect(func(_text: String) -> void: _on_join())
	row.add_child(_code)
	# Con joystick no se puede escribir: así se pega el código que mandó el amigo.
	var paste := _button("Pegar", 26)
	paste.custom_minimum_size.x = 130
	paste.pressed.connect(_on_paste)
	row.add_child(paste)
	_join = _button("Unirse", 26)
	_join.custom_minimum_size.x = 180
	_join.pressed.connect(_on_join)
	row.add_child(_join)

	_lan_box = _panel(column, "Partidas en esta red")
	_status = UiSkin.label("", 22, "body", Color(1.0, 0.7, 0.55), 5)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(0, 34)
	column.add_child(_status)
	_back = _button("Volver", 22)
	_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back.custom_minimum_size.x = 220
	_back.pressed.connect(func() -> void: _go(MENU_SCENE))
	column.add_child(_back)

	_busy = ColorRect.new()
	(_busy as ColorRect).color = Color(0.03, 0.025, 0.02, 0.94)
	_busy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_busy.visible = false
	add_child(_busy)
	_busy_text = UiSkin.label("", 30, "body", Color.WHITE, 6)
	_busy_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_busy_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_busy_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_busy.add_child(_busy_text)


func _panel(parent: Control, heading: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiSkin.box("panel"))
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	box.add_child(UiSkin.label(heading, 19, "body", UiSkin.TEXT, 4))
	var inside := VBoxContainer.new()
	inside.add_theme_constant_override("separation", 8)
	box.add_child(inside)
	return inside


func _button(text: String, size: int) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 58 if size > 22 else 46)
	button.add_theme_font_override("font", UiSkin.font("title"))
	button.add_theme_font_size_override("font_size", size)
	return button
