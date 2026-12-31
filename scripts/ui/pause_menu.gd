extends CanvasLayer
## Pausa compartida: cualquier jugador pausa con Start o Esc, y la pausa es para todos.
## Si se desconecta un joystick en plena partida, se pausa sola hasta que vuelva.
##
## Es una lista (pedido del grupo, 2026-12-31: antes cada botón hacía una cosa): arriba y abajo para
## moverse, A / Enter / clic para elegir, B / Esc / Start para seguir jugando. Abandonar la partida pregunta
## antes (2026-11-20: con dos botones sin querer se perdía una partida entera).

const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const JOIN_SCENE := "res://scenes/ui/join_screen.tscn"
const BACKDROP: Shader = preload("res://assets/shaders/ui/pause_backdrop.gdshader")

const MAIN: Array = [[&"resume", "Seguir jugando"], [&"options", "Opciones"], [&"guide", "Guía de tu personaje"],
		[&"inventory", "Lo que juntaste"], [&"exit", "Abandonar la partida"]]
const CONFIRM: Array = [[&"stay", "No, me quedo"], [&"leave", "Sí, abandonar"]]
const LOST: Array = [[&"exit", "Abandonar la partida"]]
## Una línea que explica la opción marcada.
const NOTES: Dictionary = {
	&"resume": "Volver al juego",
	&"options": "Sonido, pantalla, vibración y consejos",
	&"guide": "Qué hace cada habilidad (jugando, F1 o LB)",
	&"inventory": "Objetos, reliquias y mejoras de esta partida (jugando, Tab o Back)",
	&"exit": "Vuelven a la pantalla para elegir personaje",
}

var _is_open: bool = false
var _panel: Control
var _content: Control
var _backdrop: ColorRect
var _title: Label
var _place: Label
var _message: Label
var _menu: WordMenu
var _note: Label
var _options: OptionsMenu
## Preguntando si de verdad quieren abandonar la partida.
var _confirming: bool = false
## Lo que está abierto arriba del juego en pausa: la tabla de lo que juntaste o la guía.
var _overlay: CanvasLayer
## Quién eligió la opción (para abrir su guía y no la de otro).
var _chooser: PlayerSlot


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 50
	_build_ui()
	_panel.visible = false
	Events.device_disconnected.connect(_on_device_disconnected)
	Events.device_reconnected.connect(_on_device_reconnected)


func _physics_process(_delta: float) -> void:
	if _options.visible or is_instance_valid(_overlay):
		return
	for slot: PlayerSlot in PlayerManager.local_slots():
		var done: bool = _menu_tick(slot) if _is_open else _playing_tick(slot)
		if done:
			return


## Jugando: abrir la tabla, la guía o la pausa.
func _playing_tick(slot: PlayerSlot) -> bool:
	var input: PlayerInput = slot.input
	# Si ese jugador está en un menú (tienda, McoinIA, elegir mejora...), Esc / Start cierra el menú y no
	# pausa (antes se trababa: reportado por el grupo).
	if _in_menu(slot):
		return false
	if input.just_pressed(PlayerInput.Action.INVENTORY) and _player_of(slot) != null:
		open_inventory(slot)
	elif input.just_pressed(PlayerInput.Action.GUIDE) and _player_of(slot) != null:
		open_guide(slot)
	elif input.just_pressed(PlayerInput.Action.PAUSE):
		_pause()
	else:
		return false
	return true


## En pausa: cualquiera mueve la misma lista.
func _menu_tick(slot: PlayerSlot) -> bool:
	var input: PlayerInput = slot.input
	if input.just_pressed(PlayerInput.Action.PAUSE) or input.just_pressed(PlayerInput.Action.BACK):
		go_back()
	elif input.just_pressed(PlayerInput.Action.UP):
		_menu.move(-1)
	elif input.just_pressed(PlayerInput.Action.DOWN):
		_menu.move(1)
	elif input.just_pressed(PlayerInput.Action.CONFIRM) or input.just_pressed(PlayerInput.Action.INTERACT):
		_chooser = slot
		_menu.choose()
	else:
		return false
	return true


## B, Esc o Start: de la pregunta a la pausa, y de la pausa al juego.
func go_back() -> void:
	if _confirming:
		_confirming = false
		_consume_all()
		_refresh_text(MAIN.size() - 1)  # queda marcada la opción de donde venía
	else:
		_try_resume()


func _on_chosen(id: StringName, by_mouse: bool) -> void:
	_consume_all()
	match id:
		&"resume":
			_try_resume()
		&"options":
			open_options()
		&"guide":
			open_guide(_who(by_mouse))
		&"inventory":
			open_inventory(_who(by_mouse))
		&"exit":
			_ask_exit()
		&"stay":
			go_back()
		&"leave":
			_confirming = false
			_exit_to_join_screen()


## Con un clic fue el que juega con teclado y mouse.
func _who(by_mouse: bool) -> PlayerSlot:
	var slots: Array[PlayerSlot] = PlayerManager.local_slots()
	if not by_mouse and slots.has(_chooser):
		return _chooser
	for slot: PlayerSlot in slots:
		if slot.is_keyboard:
			return slot
	return slots[0]


## "¿Abandonar la partida?", con el "no" marcado.
func _ask_exit() -> void:
	_confirming = true
	_title.text = "¿Abandonar?"
	_message.text = "Se pierde todo lo de esta partida."
	if Net.is_host:
		_message.text = "Vos creaste la partida: si te vas, se termina para todos."
	elif Net.is_client:
		_message.text = "Los demás siguen sin vos, y no podés volver a entrar."
	_message.visible = true
	_menu.set_entries(CONFIRM)


## Tabla de lo que juntó ese jugador (Tab / Back). Pausa a todos mientras está abierta.
func open_inventory(slot: PlayerSlot) -> void:
	var inventory := InventoryPanel.new()
	add_child(inventory)
	inventory.open(slot)
	_hold_for(inventory)


## Guía del personaje (F1 / LB): solo pausa; online tu personaje se queda quieto y los demás siguen.
func open_guide(slot: PlayerSlot) -> void:
	var guide := CharacterGuide.new()
	add_child(guide)
	guide.open(slot)
	_hold_for(guide)


func _hold_for(overlay: CanvasLayer) -> void:
	_overlay = overlay
	_panel.visible = false
	if not _is_open:
		_hold(true)
		Events.pause_changed.emit(true)
	overlay.connect(&"closed", func() -> void:
		_consume_all()
		if _is_open:
			_panel.visible = true  # se abrió desde la pausa: vuelve ahí
			return
		_hold(false)
		Events.pause_changed.emit(false))


## Que el botón con el que se eligió algo no dispare nada más.
func _consume_all() -> void:
	for slot: PlayerSlot in PlayerManager.local_slots():
		slot.input.consume_all()


func _player_of(slot: PlayerSlot) -> PlayerCharacter:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerCharacter
		if player != null and player.slot == slot:
			return player
	return null


func open_options() -> void:
	_options.open()
	_content.visible = false


func _in_menu(slot: PlayerSlot) -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerCharacter
		if player != null and player.slot == slot and player.menu_locked:
			return true
	return false


func _pause() -> void:
	_is_open = true
	_confirming = false
	_hold(true)
	_panel.visible = true
	_content.visible = true
	_consume_all()
	_refresh_text()
	UiMotion.pop_in(_content)
	var material := _backdrop.material as ShaderMaterial
	material.set_shader_parameter("amount", 0.0)
	create_tween().tween_property(material, "shader_parameter/amount", 1.0, 0.18)
	Events.pause_changed.emit(true)


func _try_resume() -> void:
	_confirming = false
	if PlayerManager.any_disconnected():
		_refresh_text()
		return
	_is_open = false
	_hold(false)
	_panel.visible = false
	_consume_all()
	Events.pause_changed.emit(false)


## Frena el juego. Online no se puede frenar a los demás: solo se queda quieto tu personaje.
func _hold(value: bool) -> void:
	if not Net.online:
		get_tree().paused = value
		return
	var player: PlayerCharacter = Net.players.mine()
	if player != null:
		player.menu_locked = value


func _exit_to_join_screen() -> void:
	get_tree().paused = false
	_is_open = false
	RunState.end_run()
	if Net.online:
		Net.stop()
		get_tree().change_scene_to_file(MENU_SCENE)
		return
	PlayerManager.reset()
	get_tree().change_scene_to_file(JOIN_SCENE)


func _on_device_disconnected(_slot: PlayerSlot) -> void:
	# La tabla o la guía tapaban el aviso.
	if is_instance_valid(_overlay):
		_overlay.queue_free()
		_overlay = null
	_pause()


func _on_device_reconnected(_slot: PlayerSlot) -> void:
	if _is_open:
		_confirming = false
		_refresh_text()


## Dónde están: el mismo título que muestra el HUD.
func _place_text() -> String:
	var room: Node = get_tree().get_first_node_in_group(&"room_title")
	return room.room_title() if room != null else ""


func _refresh_text(first: int = 0) -> void:
	var missing: Array[String] = []
	for slot: PlayerSlot in PlayerManager.local_slots():
		if not slot.connected:
			missing.append(slot.label)
	_place.text = _place_text()
	_place.visible = _place.text != ""
	if missing.is_empty():
		_title.text = "Pausa"
		_message.text = "Online el juego no se frena: los demás siguen."
		_message.visible = Net.online
		_menu.set_entries(MAIN, first)
	else:
		_title.text = "¡Se desconectó un joystick!"
		_message.visible = true
		_message.text = "Falta el de %s. Reconectalo para seguir." % ", ".join(missing)
		_menu.set_entries(LOST)


func _process(_delta: float) -> void:
	if _panel.visible:
		_note.text = NOTES.get(_menu.selected_id(), "")
		if Net.online and _menu.selected_id() == &"exit":
			_note.text = "Volvés al menú"


func _build_ui() -> void:
	_panel = Control.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)
	_backdrop = ColorRect.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = BACKDROP
	_backdrop.material = material
	_panel.add_child(_backdrop)

	_content = Control.new()
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_content)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(column)
	# El título, en el pergamino de siempre (UiSkin).
	var scroll := PanelContainer.new()
	scroll.add_theme_stylebox_override("panel", UiSkin.box("cartel"))
	scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	scroll.custom_minimum_size = Vector2(500, 0)
	column.add_child(scroll)
	_title = _make_label(52, "title", UiSkin.INK, 0)
	scroll.add_child(_title)
	_place = _make_label(20, "body", UiSkin.TEXT_DIM, 5)
	column.add_child(_place)
	_message = _make_label(25, "body", UiSkin.TEXT, 6)
	column.add_child(_message)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	column.add_child(gap)
	_menu = WordMenu.new()
	_menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_menu.chosen.connect(_on_chosen)
	column.add_child(_menu)
	_note = _make_label(21, "body", UiSkin.BRONZE_LIGHT, 5)
	_note.custom_minimum_size = Vector2(0, 34)
	column.add_child(_note)

	var keys := _make_label(17, "body", UiSkin.TEXT_DIM, 4)
	keys.text = "Arriba y abajo para moverte  ·  A o Enter para elegir  ·  B o Esc para volver"
	keys.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	keys.offset_bottom = -34.0
	_content.add_child(keys)

	_options = OptionsMenu.new()
	_options.visible = false
	add_child(_options)
	_options.closed.connect(func() -> void: _content.visible = true)


func _make_label(font_size: int, kind: String, color: Color, outline: int) -> Label:
	var label: Label = UiSkin.label("", font_size, kind, color, outline)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label
