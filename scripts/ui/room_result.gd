extends CanvasLayer
## Cartel de fin de sala: ganaron o perdieron. Cualquiera puede elegir:
##   Enter o A: partida nueva (desde Birig Bamba) · E o X: volver a la pantalla de unión.

const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const JOIN_SCENE := "res://scenes/ui/join_screen.tscn"
## "Jugar de nuevo" arranca una partida nueva desde Birig Bamba.
const HUB_SCENE := "res://scenes/hub/birig_bamba.tscn"
const WIN_TITLE := "¡Sala superada!"
const WIN_LINES: Array[String] = [
	"Talinorthland, donde la supervivencia es un éxito.",
	"Ni un rasguño. Bueno, algunos.",
]
const LOSE_TITLE := "Los cegaron a todos..."
const LOSE_LINES: Array[String] = [
	"Talinorthland, donde la supervivencia es un éxito. Hoy no fue un éxito.",
	"El Croco dice que esto no se lo cobra a nadie.",
]

var _panel: Control
var _title: Label
var _line: Label
var _hint: Label
var _stats_holder: VBoxContainer
var _active: bool = false
var _wait: float = 0.0
## Si está, "seguir" llama a esto en vez de empezar una partida nueva (ganaron el stage).
var _on_continue: Callable
var _outer: VBoxContainer


func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel = Control.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	add_child(_panel)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(center)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", -14)
	center.add_child(outer)
	_outer = outer
	var scroll := PanelContainer.new()
	scroll.add_theme_stylebox_override("panel", UiSkin.box("cartel"))
	scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	scroll.custom_minimum_size = Vector2(560, 0)
	scroll.z_index = 1
	outer.add_child(scroll)
	_title = _make_label(44)
	UiSkin.style_label(_title, 44, "title", UiSkin.INK, 0)
	scroll.add_child(_title)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiSkin.box("panel"))
	outer.add_child(frame)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	frame.add_child(box)
	_line = _make_label(24)
	_hint = _make_label(22)
	UiSkin.style_label(_line, 24, "body", UiSkin.TEXT, 5)
	UiSkin.style_label(_hint, 21, "body", UiSkin.TEXT_DIM, 4)
	# Estadísticas de la partida (pedido del grupo).
	_stats_holder = VBoxContainer.new()
	box.add_child(Control.new())
	for node: Control in [_line, _stats_holder, _hint]:
		box.add_child(node)


## `on_continue`: si se pasa, la partida sigue (por ejemplo, ganaron el stage y vuelven a
## Birig Bamba) y todavía no se cobra la McoinIA.
func show_result(won: bool, title: String = "", line: String = "", on_continue: Callable = Callable()) -> void:
	_on_continue = on_continue
	_active = true
	_wait = 1.0  # que nadie lo saltee sin querer apretando ataque
	_title.text = title if title != "" else (WIN_TITLE if won else LOSE_TITLE)
	var lines: Array[String] = WIN_LINES if won else LOSE_LINES
	_line.text = line if line != "" else lines[randi() % lines.size()]
	if _on_continue.is_valid():
		_hint.text = "Enter o A: volver a Birig Bamba  ·  pasá el mouse por un objeto para ver qué hace"
	else:
		_hint.text = "Enter o A: jugar de nuevo  ·  E o X: volver a elegir personajes"
		if Net.is_client:
			_hint.text = "Si el anfitrión arranca otra, van todos juntos  ·  E o X: irte al menú"
		elif Net.is_host:
			_hint.text = "Enter o A: otra partida con todos  ·  E o X: cortar e irte al menú"
		elif Net.host_gone:
			_hint.text = "Enter, A, E o X: volver al menú"
		# Ganes o pierdas, cobrás McoinIA (GDD).
		var earned: int = RunState.award_mcoinia(won)
		if RunState.mcoinia_awarded:
			_line.text += "\n\n+%d McoinIA  ·  total: %d (se gasta en Birig Bamba)" % [earned, MetaProgress.get_balance()]
	if RunState.run_log.last_path != "":
		_line.text += "\n(Registro de la partida guardado para el balance: tools/resumen_registros.py)"
	for child: Node in _stats_holder.get_children():
		child.queue_free()
	_stats_holder.add_child(RunStatsPanel.new())
	_panel.visible = true
	UiMotion.pop_in(_outer, 0.3)


func _physics_process(delta: float) -> void:
	if not _active:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	for slot: PlayerSlot in PlayerManager.local_slots():
		if _on_continue.is_valid():
			if slot.input.just_pressed(PlayerInput.Action.CONFIRM):
				_active = false
				_panel.visible = false
				_on_continue.call()
				return
			continue
		if slot.input.just_pressed(PlayerInput.Action.CONFIRM) and not Net.is_client:
			_active = false
			if Net.host_gone:
				_leave_online()
				return
			if Net.is_host:
				Net.start_game(HUB_SCENE)
				return
			RunState.start_run()
			get_tree().change_scene_to_file(HUB_SCENE)
			return
		if slot.input.just_pressed(PlayerInput.Action.INTERACT):
			_active = false
			if Net.online or Net.host_gone:
				_leave_online()
				return
			RunState.end_run()
			PlayerManager.reset()
			get_tree().change_scene_to_file(JOIN_SCENE)
			return


func _leave_online() -> void:
	RunState.end_run()
	Net.stop()
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)


func _make_label(font_size: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	return label
