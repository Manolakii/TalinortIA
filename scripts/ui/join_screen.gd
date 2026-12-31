extends Control
## Selección de personaje (2026-12-31): hasta 4 jugadores, un teclado y mouse como máximo, cada uno con su
## color P1 a P4 y un personaje sin repetir. Los personajes elegidos esperan en 3D (LobbyStage) y cada
## jugador de esta compu tiene su panel con lo que hace el suyo (LobbyPanel): grande si es uno solo, o uno
## abajo de cada personaje si son varios.
##
## Controles (DECISIONES 2026-11-12 y 2026-12-31):
##   Enter o A: unirse / confirmar personaje
##   Izquierda y derecha (o clic en el retrato): elegir personaje
##   Arriba y abajo (o el mouse): ver cada habilidad; el personaje la hace
##   R o Y: ver la otra forma (la Furia, la Posesión)
##   B o Esc: desconfirmar, o salir si no había confirmado
##   Start (o Enter con todos listos): arrancar
##   E o X (cualquiera): cambiar la dificultad

const GAME_SCENE := "res://scenes/hub/birig_bamba.tscn"
## Lo que arranca el anfitrión online. Solo lo cambia la prueba del Stage 2, que al empezar lo devuelve.
static var game_scene: String = GAME_SCENE
const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const ONLINE_SCENE := "res://scenes/ui/online_screen.tscn"
const INTRO_SCENE := "res://scenes/ui/intro.tscn"
const Intro := preload("res://scripts/ui/intro.gd")

const MUTED_TEXT := Color(0.74, 0.74, 0.78)
## Dónde queda el centro de la parte libre cuando el panel grande ocupa la izquierda.
const SOLO_CENTER := 0.665
const COLUMN_STEP := 472.0


## El cartel de arriba de cada personaje.
class Tag:
	var box: VBoxContainer
	var title: Label
	var status: Label


var stage: LobbyStage
var _tags: Array[Tag] = []
var _panels: Dictionary[int, LobbyPanel] = {}
var _head: VBoxContainer
var _invite: Label
var _footer: Label
var _difficulty_label: Label
var _starting: bool = false
## Online: el código de la partida y lo que haya que avisar.
var _online_label: Label
var _note: String = ""
## Mi lugar (el que queda adelante cuando hay una sola persona en esta compu).
var _mine: int = 0
var _everyone: bool = false


func _ready() -> void:
	Sound.music("birig_bamba")
	if not Net.online:
		PlayerManager.reset()
	if not is_difficulty_unlocked(RunState.difficulty):
		RunState.difficulty = DifficultyConfig.Level.EASY
	_build_ui()
	if Net.online:
		Net.lobby_changed.connect(_refresh)
		Net.link.changed.connect(_refresh)
		Net.notice.connect(func(text: String) -> void:
			_note = text
			_refresh())
		Net.failed.connect(func(_text: String) -> void: get_tree().change_scene_to_file(ONLINE_SCENE))
	get_viewport().size_changed.connect(_place)
	_refresh()


func _input(event: InputEvent) -> void:
	if _starting:
		return
	var joy := event as InputEventJoypadButton
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT \
			and PlayerManager.local_slots().is_empty():
		_join(true, -1)
		get_viewport().set_input_as_handled()
		return
	if PlayerManager.local_slots().is_empty() and _is_back(event):
		_starting = true
		if Net.online:
			Net.stop()
			get_tree().change_scene_to_file(ONLINE_SCENE)
			return
		get_tree().change_scene_to_file(MENU_SCENE)
		return
	if joy != null and joy.pressed and joy.button_index == JOY_BUTTON_A:
		if PlayerManager.slot_for_joypad(joy.device) == null:
			_join(false, joy.device)
		return
	var key := event as InputEventKey
	if Net.is_host and key != null and key.pressed and not key.echo:
		if key.physical_keycode == KEY_C and Net.link.code != "":
			DisplayServer.clipboard_set(Net.link.code)
			_note = "Código copiado: pasáselo a tus amigos."
			_refresh()
		elif key.physical_keycode == KEY_V:
			_open_way_for_friend(DisplayServer.clipboard_get())
	if key != null and key.pressed and not key.echo \
			and (key.physical_keycode == KEY_ENTER or key.physical_keycode == KEY_KP_ENTER):
		if not PlayerManager.has_keyboard_player():
			_join(true, -1)


func _physics_process(_delta: float) -> void:
	if _starting:
		return
	var changed: bool = false
	for slot: PlayerSlot in PlayerManager.local_slots():
		var input: PlayerInput = slot.input
		if input.just_pressed(PlayerInput.Action.INTERACT) and not Net.is_client:
			_cycle_difficulty()
			changed = true
		if input.just_pressed(PlayerInput.Action.LEFT):
			PlayerManager.cycle_character(slot, -1)
			changed = true
		elif input.just_pressed(PlayerInput.Action.RIGHT):
			PlayerManager.cycle_character(slot, 1)
			changed = true
		var panel: LobbyPanel = _panels.get(slot.index)
		if panel != null:
			if input.just_pressed(PlayerInput.Action.UP):
				panel.select(panel.selected - 1)
			elif input.just_pressed(PlayerInput.Action.DOWN):
				panel.select(panel.selected + 1)
			if input.just_pressed(PlayerInput.Action.SWAP):
				panel.next_form()

		if input.just_pressed(PlayerInput.Action.CONFIRM):
			if _confirm(slot, slot.is_keyboard):
				return
			changed = true
		if not slot.is_keyboard and input.just_pressed(PlayerInput.Action.PAUSE) \
				and _can_start():
			_start_game()
			return

		if input.just_pressed(PlayerInput.Action.BACK):
			if slot.is_ready:
				PlayerManager.set_ready(slot, false)
			else:
				PlayerManager.leave(slot.index)
			changed = true
	if changed:
		_refresh()


## Confirma el personaje o, si ya estaban todos listos y `can_start`, arranca (y devuelve true).
func _confirm(slot: PlayerSlot, can_start: bool) -> bool:
	if not slot.is_ready:
		if PlayerManager.set_ready(slot, true):
			Sound.play("ui_confirm", -4.0, 0.0)
	elif can_start and _can_start():
		_start_game()
		return true
	return false


## Pasa a la siguiente dificultad desbloqueada (Fácil siempre; el resto con el flag de debug
## hasta que exista el progreso entre partidas).
func _cycle_difficulty() -> void:
	var count: int = Balance.difficulty.names.size()
	for step: int in range(1, count + 1):
		var candidate: int = (RunState.difficulty + step) % count
		if is_difficulty_unlocked(candidate):
			RunState.difficulty = candidate
			Net.share_difficulty()
			return


static func is_difficulty_unlocked(level: int) -> bool:
	return level == DifficultyConfig.Level.EASY or GameSettings.unlock_all_difficulties


func _join(keyboard: bool, device: int) -> void:
	var slot: PlayerSlot = PlayerManager.join(keyboard, device)
	if slot == null:
		return
	# El botón con el que se unió no tiene que confirmar el personaje en el mismo toque.
	slot.input.consume_all()
	_refresh()


## Online arranca el anfitrión, cuando están todos listos.
func _can_start() -> bool:
	return Net.is_host and Net.everyone_ready() if Net.online else PlayerManager.all_ready()


## Un amigo no pudo entrar y mandó SU código: con esto el router de acá lo deja pasar.
func _open_way_for_friend(text: String) -> void:
	var target: Dictionary = JoinCode.parse(text, Net.PORT)
	if target.is_empty():
		_note = "Lo que copiaste no es un código. Copiá el que te pasó tu amigo y apretá V."
	else:
		Net.link.punch(target["ip"], target["port"])
		_note = "Listo, abriendo el camino. Tu amigo tendría que entrar en unos segundos."
	_refresh()


func _start_game() -> void:
	_starting = true
	if Net.is_host:
		Net.start_game(game_scene)
		return
	PlayerManager.joining_open = false
	for slot: PlayerSlot in PlayerManager.active_slots():
		slot.input.consume_all()
	RunState.start_run()
	# La intro se ve la primera vez (GDD); después se va directo a Birig Bamba.
	get_tree().change_scene_to_file(GAME_SCENE if Intro.was_seen() else INTRO_SCENE)


# --- UI ---

## Esc o B (nadie unido todavía): volver al menú de inicio.
func _is_back(event: InputEvent) -> bool:
	var joy := event as InputEventJoypadButton
	if joy != null:
		return joy.pressed and joy.button_index == JOY_BUTTON_B
	var key := event as InputEventKey
	return key != null and key.pressed and not key.echo and key.physical_keycode == KEY_ESCAPE


func _build_ui() -> void:
	stage = LobbyStage.new()
	add_child(stage)
	_build_shade()

	_head = VBoxContainer.new()
	_head.add_theme_constant_override("separation", 6)
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_head)
	BigMenu.plate(_head, "cartel", UiSkin.label("¿Quiénes juegan?", 34, "title", UiSkin.INK, 0), 460.0)
	_difficulty_label = _centered("", 23, Color.WHITE)
	_difficulty_label.mouse_filter = Control.MOUSE_FILTER_STOP
	_difficulty_label.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and not Net.is_client \
				and not PlayerManager.local_slots().is_empty():
			_cycle_difficulty()
			_refresh())
	_head.add_child(_difficulty_label)
	if GameSettings.unlock_all_difficulties:
		var note: Label = _centered("Versión de prueba: todas las dificultades desbloqueadas", 14, MUTED_TEXT)
		note.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
		add_child(note)
	if Net.online:
		_online_label = _centered("", 19, Color(1.0, 0.86, 0.5))
		_online_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		add_child(_online_label)

	for i: int in Balance.player_slots.max_players:
		_tags.append(_build_tag())
	_invite = _centered("Apretá Enter o A para entrar", 38, Color.WHITE)
	add_child(_invite)
	_footer = _centered("", 21, Color.WHITE)
	add_child(_footer)


## Los bordes un poco más oscuros: los textos se leen y la vista va a los personajes.
func _build_shade() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.2, 0.72, 1.0])
	gradient.colors = PackedColorArray([Color(0, 0, 0, 0.55), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.6)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_to = Vector2(0, 1)
	texture.width = 8
	texture.height = 256
	var shade := TextureRect.new()
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)


func _build_tag() -> Tag:
	var tag := Tag.new()
	tag.box = VBoxContainer.new()
	tag.box.add_theme_constant_override("separation", -3)
	tag.box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.title = _centered("", 24, Color.WHITE)
	tag.status = _centered("", 18, Color.WHITE)
	tag.box.add_child(tag.title)
	tag.box.add_child(tag.status)
	add_child(tag.box)
	return tag


func _process(_delta: float) -> void:
	# Los carteles siguen a los personajes mientras se acomodan.
	for i: int in _tags.size():
		var box: VBoxContainer = _tags[i].box
		var wanted: Vector2 = box.get_combined_minimum_size()
		var at: Vector2 = stage.head_on_screen(i)
		box.size = wanted
		box.position = Vector2(at.x - wanted.x * 0.5, at.y - wanted.y).round()


## Un panel por cada persona de esta compu.
func _update_panels(locals: Array[PlayerSlot]) -> void:
	var wide: bool = locals.size() == 1
	for index: int in _panels.keys():
		var panel: LobbyPanel = _panels[index]
		if not locals.has(panel.slot) or panel.wide != wide:
			_panels.erase(index)
			panel.queue_free()
	for slot: PlayerSlot in locals:
		if _panels.has(slot.index):
			continue
		var panel := LobbyPanel.new()
		add_child(panel)
		panel.setup(slot, wide)
		var index: int = slot.index
		panel.character_picked.connect(func(character: CharacterData) -> void:
			if PlayerManager.choose_character(slot, character):
				_refresh())
		panel.ability_changed.connect(func() -> void: stage.perform(index, panel.ability()["anim"]))
		panel.form_changed.connect(func() -> void:
			_show_on_stage(index)
			stage.perform(index, panel.ability()["anim"]))
		panel.ready_pressed.connect(func() -> void:
			if not _starting and not _confirm(slot, true):
				_refresh())
		_panels[index] = panel
		UiMotion.pop_in(panel)
	_place()


func _place() -> void:
	var screen: Vector2 = get_viewport_rect().size
	var middle: float = screen.x * (SOLO_CENTER if stage.layout == LobbyStage.Layout.SOLO else 0.5)
	for index: int in _panels:
		var panel: LobbyPanel = _panels[index]
		if panel.wide:
			panel.position = Vector2(36, (screen.y - panel.size.y) * 0.5)
		else:
			panel.position = Vector2(middle + (index - 1.5) * COLUMN_STEP - panel.size.x * 0.5, screen.y - panel.size.y - 22)
	var width: float = 1180.0
	_head.size = Vector2(width, 0)
	_head.position = Vector2(middle - width * 0.5, 20)
	_invite.size = Vector2(width, 60)
	_invite.position = Vector2(middle - width * 0.5, screen.y * 0.8)
	_footer.size = Vector2(width, 32)
	_footer.position = Vector2(middle - width * 0.5, screen.y - 52)
	if _online_label != null:
		_online_label.size = Vector2(width, 110)
		_online_label.position = Vector2(middle - width * 0.5, screen.y - 168)


func _show_on_stage(index: int) -> void:
	var slot: PlayerSlot = PlayerManager.slots[index]
	if slot == null:
		stage.show_player(index, null, Color.WHITE, false)
		return
	var panel: LobbyPanel = _panels.get(index)
	stage.show_player(index, slot.character, slot.color, slot.is_ready, panel.variant() if panel != null else &"")


func _refresh() -> void:
	var locals: Array[PlayerSlot] = PlayerManager.local_slots()
	var layout: LobbyStage.Layout = LobbyStage.Layout.GROUP
	if locals.size() < 2:
		layout = LobbyStage.Layout.SOLO if locals.size() == 1 else LobbyStage.Layout.NOBODY
	var mine: int = locals[0].index if not locals.is_empty() else 0
	var everyone: bool = PlayerManager.player_count() == Balance.player_slots.max_players
	if layout != stage.layout or mine != _mine or everyone != _everyone:
		_mine = mine
		_everyone = everyone
		stage.arrange(layout, mine, everyone)
	_update_panels(locals)
	for i: int in _tags.size():
		var slot: PlayerSlot = PlayerManager.slots[i]
		if _panels.has(i):
			_panels[i].refresh(_can_start())
		_show_on_stage(i)
		_refresh_tag(i, slot)
	_invite.visible = locals.is_empty()

	var names: Array[String] = Balance.difficulty.names
	_difficulty_label.text = "Dificultad: %s   (E o X para cambiar)" % names[RunState.difficulty]
	_footer.visible = layout != LobbyStage.Layout.GROUP
	if Net.online:
		_refresh_online()
	elif PlayerManager.all_ready():
		_footer.text = "¡Todos listos! Start (o Enter) para arrancar"
	elif PlayerManager.player_count() == 0:
		_footer.text = "De 1 a 4 jugadores. Uno solo puede usar teclado y mouse.   ·   Esc o B: volver"
	else:
		_footer.text = "Personaje: izquierda / derecha   ·   Habilidades: arriba / abajo   ·   Volver: Esc o B"


func _refresh_tag(index: int, slot: PlayerSlot) -> void:
	var tag: Tag = _tags[index]
	var color: Color = Balance.player_slots.colors[index]
	if slot == null:
		tag.title.text = ""
		tag.status.text = "%s · Enter o A" % Balance.player_slots.labels[index] if not PlayerManager.has_keyboard_player() \
				else "%s · A para sumarse" % Balance.player_slots.labels[index]
		if Net.online:
			tag.status.text = "Está entrando..." if Net.members.has(index) and index != Net.my_index else "Lugar libre"
		tag.status.add_theme_color_override("font_color", Color(color.lerp(Color.WHITE, 0.45), 0.8))
		return
	tag.title.text = "%s · %s" % [slot.label, slot.character.display_name]
	tag.title.add_theme_color_override("font_color", color.lightened(0.25))
	tag.status.text = "¡Listo!" if slot.is_ready else ("Está eligiendo..." if slot.remote else slot.device_name())
	tag.status.add_theme_color_override("font_color", Color.WHITE if slot.is_ready else MUTED_TEXT)


func _refresh_online() -> void:
	if Net.is_client:
		_difficulty_label.text = "Dificultad: %s   (la elige el que creó la partida)" % Balance.difficulty.names[RunState.difficulty]
	var lines: Array[String] = []
	if Net.is_host:
		var link: NetLink = Net.link
		if link.code != "":
			lines.append("Código: %s   (C para copiarlo)" % link.code)
			if link.searching_internet:
				lines.append("Probando abrir el router...")
			elif not link.port_open:
				lines.append("Si a alguien no le entra, que te pase su código: lo copiás y apretás V.")
		elif link.searching_internet:
			lines.append("Buscando el código para internet...")
		else:
			lines.append("Sin código para internet. En esta misma red pueden entrar igual (%s)." % NetLink.local_ip())
	if Net.different_files():
		lines.append("Ojo: alguien tiene otra versión del juego. Puede andar mal: actualicen todos.")
	if _note != "":
		lines.append(_note)
	_online_label.text = "\n".join(lines)
	if Net.is_client:
		_footer.text = "Arranca el que creó la partida, cuando estén todos listos."
	elif Net.everyone_ready():
		_footer.text = "¡Todos listos! Start (o Enter) para arrancar"
	else:
		_footer.text = "Arrancás vos, cuando estén todos listos. Cada uno juega en su compu."


func _centered(text: String, font_size: int, color: Color) -> Label:
	var label := UiSkin.label(text, font_size, "title" if font_size >= 34 else "body", color, 6)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
