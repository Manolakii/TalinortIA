extends Control
## Pantalla de unión: hasta 4 jugadores, un teclado y mouse como máximo,
## cada uno con su color P1 a P4 y un personaje sin repetir.
##
## Controles (DECISIONES 2026-11-12):
##   Enter o A: unirse / confirmar personaje
##   Izquierda y derecha: elegir personaje
##   B o Esc: desconfirmar, o salir si no había confirmado
##   Start (o Enter con todos listos): arrancar
##   E o X (cualquiera): cambiar la dificultad

const GAME_SCENE := "res://scenes/hub/birig_bamba.tscn"
## Lo que arranca el anfitrión online. Solo lo cambia la prueba del Stage 2, que al empezar lo devuelve.
static var game_scene: String = GAME_SCENE
const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const ONLINE_SCENE := "res://scenes/ui/online_screen.tscn"
const BACKGROUND := "res://assets/ui/menu/fondo_menu.jpg"
## Máscara redonda para los retratos.
const CIRCLE_SHADER: Shader = preload("res://assets/shaders/circle_mask.gdshader")
const INTRO_SCENE := "res://scenes/ui/intro.tscn"
const Intro := preload("res://scripts/ui/intro.gd")

const BG_COLOR := Color(0.07, 0.07, 0.1)
const EMPTY_PANEL_COLOR := Color(0.13, 0.13, 0.17)
const JOINED_PANEL_COLOR := Color(0.16, 0.16, 0.21)
const MUTED_TEXT := Color(0.62, 0.62, 0.68)

## Una columna por lugar de jugador.
class SlotColumn:
	var panel: PanelContainer
	var header: Label
	var portrait: TextureRect
	var initials: Label
	var portrait_holder: Control
	var device: Label
	var character: Label
	var blurb: Label
	var status: Label

var _columns: Array[SlotColumn] = []
var _footer: Label
var _difficulty_label: Label
var _starting: bool = false
## Online: el código de la partida y lo que haya que avisar.
var _online_label: Label
var _note: String = ""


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
	_refresh()


func _input(event: InputEvent) -> void:
	if _starting:
		return
	var joy := event as InputEventJoypadButton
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

		if input.just_pressed(PlayerInput.Action.CONFIRM):
			if not slot.is_ready:
				PlayerManager.set_ready(slot, true)
				changed = true
			elif slot.is_keyboard and _can_start():
				_start_game()
				return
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
	var bg := ColorRect.new()
	bg.color = BG_COLOR
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# La misma ilustración del menú de inicio, bien oscurecida (UiSkin).
	if ResourceLoader.exists(BACKGROUND):
		var art := TextureRect.new()
		art.texture = load(BACKGROUND)
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.modulate = Color(0.32, 0.3, 0.28)
		add_child(art)

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 28)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 64)
	add_child(margin)
	margin.add_child(root)

	var scroll := PanelContainer.new()
	scroll.add_theme_stylebox_override("panel", UiSkin.box("cartel"))
	scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	scroll.custom_minimum_size = Vector2(560, 0)
	root.add_child(scroll)
	var title := UiSkin.label("¿Quiénes juegan?", 44, "title", UiSkin.INK, 0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scroll.add_child(title)

	_difficulty_label = _label("", 28, Color.WHITE)
	_difficulty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_difficulty_label)

	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 24)
	root.add_child(row)
	for i: int in Balance.player_slots.max_players:
		var column := _build_column()
		row.add_child(column.panel)
		_columns.append(column)

	_footer = _label("", 28, Color.WHITE)
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_footer)

	if Net.online:
		_online_label = _label("", 24, Color(1.0, 0.86, 0.5))
		_online_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		root.add_child(_online_label)
		root.move_child(_online_label, 1)

	if GameSettings.unlock_all_difficulties:
		var debug := _label("Versión de prueba: todas las dificultades desbloqueadas", 16, MUTED_TEXT)
		debug.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		root.add_child(debug)


func _build_column() -> SlotColumn:
	var column := SlotColumn.new()
	column.panel = PanelContainer.new()
	column.panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	column.panel.add_child(box)
	column.header = _label("", 52, Color.WHITE)
	column.device = _label("", 20, MUTED_TEXT)
	# Retrato: el arte del grupo dentro del aro de bronce (o las iniciales).
	column.portrait_holder = Control.new()
	column.portrait_holder.custom_minimum_size = Vector2(170, 170)
	column.portrait_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var disc := Panel.new()
	disc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "top"]:
		disc.set("offset_" + side, 22.0)
	for side: String in ["right", "bottom"]:
		disc.set("offset_" + side, -22.0)
	var disc_style := StyleBoxFlat.new()
	disc_style.bg_color = Color(0.08, 0.06, 0.05)
	disc_style.set_corner_radius_all(90)
	disc.add_theme_stylebox_override("panel", disc_style)
	column.portrait_holder.add_child(disc)
	column.initials = UiSkin.label("", 52, "title", UiSkin.TEXT)
	column.initials.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.initials.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.initials.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	column.portrait_holder.add_child(column.initials)
	column.portrait = TextureRect.new()
	column.portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "top"]:
		column.portrait.set("offset_" + side, 22.0)
	for side: String in ["right", "bottom"]:
		column.portrait.set("offset_" + side, -22.0)
	column.portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	column.portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var mask := ShaderMaterial.new()
	mask.shader = CIRCLE_SHADER
	column.portrait.material = mask
	column.portrait_holder.add_child(column.portrait)
	var ring := TextureRect.new()
	ring.texture = UiSkin.texture("aro_retrato")
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	column.portrait_holder.add_child(ring)
	column.character = _label("", 36, Color.WHITE)
	column.blurb = _label("", 20, MUTED_TEXT)
	column.blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.blurb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.status = _label("", 24, Color.WHITE)
	column.status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for node: Control in [column.header, column.device, column.portrait_holder, column.character, column.blurb,
			column.status]:
		if node is Label:
			(node as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(node)
	return column


func _refresh() -> void:
	for i: int in _columns.size():
		var column: SlotColumn = _columns[i]
		var slot: PlayerSlot = PlayerManager.slots[i]
		var slot_color: Color = Balance.player_slots.colors[i]
		column.header.text = Balance.player_slots.labels[i]
		if slot == null:
			column.panel.add_theme_stylebox_override("panel", UiSkin.frame(Color(0, 0, 0, 0), "panel"))
			column.panel.self_modulate = Color(0.6, 0.6, 0.6)
			column.portrait_holder.visible = false
			column.header.add_theme_color_override("font_color", slot_color.darkened(0.4))
			column.device.text = ""
			column.character.text = ""
			column.blurb.text = ""
			column.status.text = "Apretá Enter o A\npara unirte"
			if Net.online and i != Net.my_index:
				column.status.text = "Está entrando..." if Net.members.has(i) else "Lugar libre"
			column.status.add_theme_color_override("font_color", MUTED_TEXT)
			continue
		column.panel.add_theme_stylebox_override("panel", UiSkin.frame(slot_color, "panel"))
		column.panel.self_modulate = Color.WHITE
		column.header.add_theme_color_override("font_color", slot_color)
		column.portrait_holder.visible = true
		var art: Texture2D = HudThemes.portrait(String(slot.character.id))
		column.portrait.texture = art
		column.portrait.visible = art != null
		column.initials.visible = art == null
		column.initials.text = slot.character.initials if slot.character.initials != "" \
				else slot.character.display_name.left(1)
		column.initials.add_theme_color_override("font_color", slot_color.lightened(0.4))
		column.device.text = "En su compu" if slot.remote else slot.device_name()
		column.character.text = slot.character.display_name if slot.is_ready \
				else "<  %s  >" % slot.character.display_name
		column.blurb.text = slot.character.blurb
		if slot.is_ready:
			column.status.text = "¡Listo!"
			column.status.add_theme_color_override("font_color", slot_color)
		else:
			column.status.text = "Está eligiendo..." if slot.remote \
					else "Elegí con izquierda/derecha\ny confirmá con A o Enter"
			column.status.add_theme_color_override("font_color", Color.WHITE)

	var names: Array[String] = Balance.difficulty.names
	_difficulty_label.text = "Dificultad: %s   (E o X para cambiar)" % names[RunState.difficulty]

	if Net.online:
		_refresh_online()
	elif PlayerManager.all_ready():
		_footer.text = "¡Todos listos! Start (o Enter) para arrancar"
	elif PlayerManager.player_count() == 0:
		_footer.text = "De 1 a 4 jugadores. Uno solo puede usar teclado y mouse."
	else:
		_footer.text = "B o Esc para volver atrás. Se arranca cuando están todos listos."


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


func _label(text: String, font_size: int, color: Color) -> Label:
	return UiSkin.label(text, font_size, "title" if font_size >= 34 else "body", color, 5)
