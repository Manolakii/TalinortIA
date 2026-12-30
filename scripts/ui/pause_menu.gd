extends CanvasLayer
## Pausa compartida: cualquier jugador pausa con Start o Esc, y la pausa es para todos.
## Si se desconecta un joystick en plena partida, se pausa sola hasta que vuelva.
##
## En pausa: Start o Esc para seguir; X (joystick) o E (teclado) abre las Opciones;
## B (joystick) o Retroceso (teclado) para volver a la pantalla de unión, con confirmación:
## "¿Abandonar la partida?" A / Enter sí, B / Esc no (pedido del grupo, 2026-11-20: con dos
## botones sin querer se perdía una partida entera).

const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const JOIN_SCENE := "res://scenes/ui/join_screen.tscn"

var _is_open: bool = false
var _panel: Control
var _title: Label
var _message: Label
var _hint: Label
var _options: OptionsMenu
## Preguntando si de verdad quieren abandonar la partida.
var _confirming: bool = false
## Lo que está abierto arriba del juego en pausa: la tabla de lo que juntaste o la guía.
var _overlay: CanvasLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 50
	_build_ui()
	_panel.visible = false
	Events.device_disconnected.connect(_on_device_disconnected)
	Events.device_reconnected.connect(_on_device_reconnected)


func _physics_process(_delta: float) -> void:
	if _options != null and _options.visible:
		return
	if _confirming:
		_confirm_tick()
		return
	if is_instance_valid(_overlay):
		return
	for slot: PlayerSlot in PlayerManager.local_slots():
		var input: PlayerInput = slot.input
		if not _is_open and input.just_pressed(PlayerInput.Action.INVENTORY) 				and not _in_menu(slot) and _player_of(slot) != null:
			open_inventory(slot)
			return
		if not _is_open and input.just_pressed(PlayerInput.Action.GUIDE) and not _in_menu(slot) \
				and _player_of(slot) != null:
			open_guide(slot)
			return
		if input.just_pressed(PlayerInput.Action.PAUSE):
			# Si ese jugador está en un menú (tienda, McoinIA, elegir mejora...), Esc / Start
			# cierra el menú y no pausa (antes se trababa: reportado por el grupo).
			if not _is_open and _in_menu(slot):
				continue
			if _is_open:
				_try_resume()
			else:
				_pause()
			return
		if _is_open and _panel.visible and not PlayerManager.any_disconnected() \
				and slot.input.just_pressed(PlayerInput.Action.INTERACT):
			open_options()
			return
		if _is_open and _panel.visible and _wants_exit(slot):
			_ask_exit()
			return


## "¿Abandonar la partida?": A / Enter confirma; B / Esc / Start vuelve a la pausa.
func _ask_exit() -> void:
	_confirming = true
	_title.text = "¿Abandonar la partida?"
	_message.text = "Se pierde todo lo de esta partida."
	if Net.is_host:
		_message.text = "Vos creaste la partida: si te vas, se termina para todos."
	elif Net.is_client:
		_message.text = "Los demás siguen sin vos, y no podés volver a entrar."
	_message.visible = true
	_hint.text = "A o Enter: sí, abandonar
B o Esc: no, volver"
	for slot: PlayerSlot in PlayerManager.local_slots():
		slot.input.consume_all()


func _confirm_tick() -> void:
	for slot: PlayerSlot in PlayerManager.local_slots():
		var input: PlayerInput = slot.input
		if input.just_pressed(PlayerInput.Action.CONFIRM):
			_confirming = false
			_exit_to_join_screen()
			return
		if input.just_pressed(PlayerInput.Action.BACK) or input.just_pressed(PlayerInput.Action.PAUSE):
			_confirming = false
			input.consume_all()
			_refresh_text()
			return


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
	_hold(true)
	Events.pause_changed.emit(true)
	overlay.connect(&"closed", func() -> void:
		_hold(false)
		for other: PlayerSlot in PlayerManager.local_slots():
			other.input.consume_all()
		Events.pause_changed.emit(false))


func _player_of(slot: PlayerSlot) -> PlayerCharacter:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerCharacter
		if player != null and player.slot == slot:
			return player
	return null


func open_options() -> void:
	_options.open()
	_panel.visible = false


func _in_menu(slot: PlayerSlot) -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerCharacter
		if player != null and player.slot == slot and player.menu_locked:
			return true
	return false


func _wants_exit(slot: PlayerSlot) -> bool:
	if slot.is_keyboard:
		return Input.is_physical_key_pressed(KEY_BACKSPACE)
	return slot.input.just_pressed(PlayerInput.Action.BACK)


func _pause() -> void:
	_is_open = true
	_hold(true)
	_panel.visible = true
	UiMotion.pop_in(_panel.get_child(1))
	_refresh_text()
	Events.pause_changed.emit(true)


func _try_resume() -> void:
	_confirming = false
	if PlayerManager.any_disconnected():
		_refresh_text()
		return
	_is_open = false
	_hold(false)
	_panel.visible = false
	# Que el botón con el que se despausó no dispare nada en el juego.
	for slot: PlayerSlot in PlayerManager.local_slots():
		slot.input.consume_all()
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
	_pause()


func _on_device_reconnected(_slot: PlayerSlot) -> void:
	_refresh_text()


func _refresh_text() -> void:
	var missing: Array[String] = []
	for slot: PlayerSlot in PlayerManager.local_slots():
		if not slot.connected:
			missing.append(slot.label)
	if missing.is_empty():
		_title.text = "Pausa"
		_message.text = "Online el juego no se frena: los demás siguen." if Net.online else ""
		_message.visible = Net.online
		_hint.text = "Start o Esc para seguir\nX o E: Opciones\nF1 o LB, jugando: la guía de tu personaje\nB o Retroceso para volver a la pantalla de unión"
	else:
		_title.text = "¡Se desconectó un joystick!"
		_message.visible = true
		_message.text = "Falta el de %s. Reconectalo para seguir." % ", ".join(missing)
		_hint.text = "B o Retroceso para volver a la pantalla de unión"


func _build_ui() -> void:
	_panel = Control.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(dim)

	# Cartel de pergamino con el título y panel de bronce con el resto (UiSkin).
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", -14)
	center.add_child(outer)
	var scroll := PanelContainer.new()
	scroll.add_theme_stylebox_override("panel", UiSkin.box("cartel"))
	scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	scroll.custom_minimum_size = Vector2(420, 0)
	scroll.z_index = 1
	outer.add_child(scroll)
	_title = _make_label(40)
	UiSkin.style_label(_title, 40, "title", UiSkin.INK, 0)
	scroll.add_child(_title)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiSkin.box("panel"))
	frame.custom_minimum_size = Vector2(620, 0)
	outer.add_child(frame)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	frame.add_child(box)
	_message = _make_label(28)
	_hint = _make_label(22)
	UiSkin.style_label(_message, 26, "body", UiSkin.TEXT, 5)
	UiSkin.style_label(_hint, 22, "body", UiSkin.TEXT_DIM, 4)
	box.add_child(Control.new())
	for label: Label in [_message, _hint]:
		box.add_child(label)
	_options = OptionsMenu.new()
	_options.visible = false
	add_child(_options)
	_options.closed.connect(func() -> void:
		_panel.visible = _is_open
		_refresh_text())


func _make_label(font_size: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	return label
