class_name LobbyPanel
extends Control
## El panel de un jugador en la selección de personaje (2026-12-31): los seis retratos para elegir y qué
## hace el que está mirando, con los mismos textos y números que la guía (F1).
##
## Hay dos formas: ancho (una persona en esta compu: todas las habilidades explicadas) y angosto (varios en
## la misma compu: los íconos, y la explicación del que se está mirando).

signal character_picked(character: CharacterData)
signal ability_changed
signal form_changed
signal ready_pressed

const WIDE := Vector2(640, 1000)
const NARROW := Vector2(452, 436)

var slot: PlayerSlot
var wide: bool
## 0 = la pasiva; de 1 a 4, las habilidades.
var selected: int = 0
var form: int = 0
var _guide: Dictionary = {}
var _shown: CharacterData
var _faces: Array[Face] = []
var _box: VBoxContainer
var _info: VBoxContainer
var _rows: Array[Row] = []
var _icons: Array[CharacterGuide.GuideIcon] = []
var _detail_name: Label
var _detail_facts: Label
var _detail_text: Label
var _ready_button: Button


func setup(owner_slot: PlayerSlot, is_wide: bool) -> void:
	slot = owner_slot
	wide = is_wide
	size = WIDE if wide else NARROW
	# Con el mouse, solo el que juega con teclado y mouse.
	mouse_filter = Control.MOUSE_FILTER_STOP if slot.is_keyboard else Control.MOUSE_FILTER_IGNORE
	var back := PanelContainer.new()
	back.add_theme_stylebox_override("panel", _back_style())
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10 if wide else 5)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(_box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10 if wide else 7)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(row)
	for character: CharacterData in Balance.roster.characters:
		var face := Face.new()
		face.setup(character, 84.0 if wide else 60.0, slot.is_keyboard)
		face.clicked.connect(func() -> void: character_picked.emit(character))
		row.add_child(face)
		_faces.append(face)
	_info = VBoxContainer.new()
	_info.add_theme_constant_override("separation", 6 if wide else 3)
	_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_info)
	_build_ready()
	refresh(false)


func _back_style() -> StyleBox:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.04, 0.045, 0.84)
	style.border_color = slot.color
	style.border_width_top = 4
	style.set_corner_radius_all(8)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 14
	style.content_margin_left = 26 if wide else 15
	style.content_margin_right = 26 if wide else 15
	style.content_margin_top = 20 if wide else 12
	style.content_margin_bottom = 18 if wide else 10
	return style


func _build_ready() -> void:
	_ready_button = Button.new()
	_ready_button.focus_mode = Control.FOCUS_NONE
	_ready_button.custom_minimum_size.y = 58 if wide else 36
	_ready_button.mouse_filter = Control.MOUSE_FILTER_STOP if slot.is_keyboard else Control.MOUSE_FILTER_IGNORE
	_ready_button.add_theme_font_override("font", UiSkin.font("title"))
	_ready_button.add_theme_font_size_override("font_size", 25 if wide else 17)
	_ready_button.pressed.connect(func() -> void: ready_pressed.emit())
	_box.add_child(_ready_button)


## Qué habilidad se está mostrando ({name, anim, facts, text}).
func ability(index: int = selected) -> Dictionary:
	return _guide["passive"] if index == 0 else _guide["forms"][form]["abilities"][index - 1]


func variant() -> StringName:
	return StringName(_guide["forms"][form]["variant"])


func select(index: int) -> void:
	index = wrapi(index, 0, CharacterGuide.KINDS.size())
	if index == selected:
		return
	selected = index
	Sound.play("ui_move", -8.0, 0.0)
	_mark()
	ability_changed.emit()


func next_form() -> void:
	if _guide["forms"].size() < 2:
		return
	form = wrapi(form + 1, 0, _guide["forms"].size())
	Sound.play("ui_confirm", -8.0, 0.0)
	_fill()
	form_changed.emit()


## Pone al día el panel. `can_start`: están todos listos y este jugador puede arrancar.
func refresh(can_start: bool) -> void:
	for face: Face in _faces:
		face.show_state(slot, face.character == slot.character)
	if slot.character != _shown:
		_shown = slot.character
		_guide = CharacterGuide.texts_for(_shown.id)
		form = 0
		selected = 0
		_fill()
	var key: String = "Enter" if slot.is_keyboard else "A"
	var text: String = "¡Listo!  (%s)" % key
	var color: Color = slot.color
	if slot.is_ready:
		text = "Esperando a los demás  ·  %s para cambiar" % ("Esc" if slot.is_keyboard else "B")
		color = Color(0.3, 0.29, 0.3)
		if can_start:
			text = "¡A jugar!  (%s)" % ("Enter" if slot.is_keyboard else "Start")
			color = slot.color
	_ready_button.text = text
	_ready_button.add_theme_font_size_override("font_size",
			(25 if wide else 17) if not slot.is_ready or can_start else (19 if wide else 14))
	_paint_button(color)


func _paint_button(color: Color) -> void:
	var dark: Color = color.lerp(Color(0.05, 0.05, 0.06), 0.45)
	for state: Array in [["normal", dark], ["hover", dark.lightened(0.14)], ["pressed", dark.darkened(0.2)]]:
		var style := StyleBoxFlat.new()
		style.bg_color = state[1]
		style.border_color = color.lightened(0.25)
		style.set_border_width_all(2)
		style.set_corner_radius_all(6)
		_ready_button.add_theme_stylebox_override(state[0], style)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		_ready_button.add_theme_color_override(state, Color.WHITE)
	_ready_button.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_ready_button.add_theme_constant_override("outline_size", 5)


# --- Lo que hace el personaje ---

func _fill() -> void:
	for child: Node in _info.get_children():
		_info.remove_child(child)
		child.queue_free()
	_rows.clear()
	_icons.clear()
	_add_head()
	if wide:
		for i: int in CharacterGuide.KINDS.size():
			var row := Row.new()
			row.setup(slot, i, ability(i), _art(i), _shown.kit_data)
			row.touched.connect(func() -> void: select(i))
			_info.add_child(row)
			_rows.append(row)
	else:
		_build_icons()
	_mark()
	_info.modulate.a = 0.0
	create_tween().tween_property(_info, "modulate:a", 1.0, 0.18)


func _add_head() -> void:
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.add_child(head)
	var title := UiSkin.label(_shown.display_name, 38 if wide else 23, "title", UiSkin.BRONZE_LIGHT, 6)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	for stat: Array in [["Vida", CharacterGuide._number(_shown.max_health)], ["Vel.", CharacterGuide._number(_shown.move_speed)]]:
		var label := UiSkin.label("%s %s" % stat, 19 if wide else 15, "number", UiSkin.TEXT, 4)
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(label)
		if stat[0] == "Vida":
			head.add_child(_gap(14.0 if wide else 8.0))
	if wide:
		var blurb := UiSkin.label(_shown.blurb, 17, "body", UiSkin.TEXT_DIM, 4)
		blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_info.add_child(blurb)
	if _guide["forms"].size() > 1:
		var other: String = _guide["forms"][(form + 1) % _guide["forms"].size()]["name"]
		var button := UiSkin.label("%s   ·   %s: ver en %s" % [_guide["forms"][form]["name"],
				"R" if slot.is_keyboard else "Y", other], 17 if wide else 14, "number", slot.color.lightened(0.35), 4)
		if slot.is_keyboard:
			button.mouse_filter = Control.MOUSE_FILTER_STOP
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			button.gui_input.connect(func(event: InputEvent) -> void:
				if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
					next_form())
		_info.add_child(button)


func _gap(width: float) -> Control:
	var gap := Control.new()
	gap.custom_minimum_size.x = width
	return gap


func _art(index: int) -> Texture2D:
	var art: String = _guide["forms"][form]["art"]
	if art == "":
		return null
	return HudThemes.portrait(art) if index == 0 else HudThemes.icon(art, index - 1)


func _build_icons() -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.add_child(row)
	for i: int in CharacterGuide.KINDS.size():
		var icon := CharacterGuide.GuideIcon.new()
		icon.setup(slot.color, CharacterGuide.SHORT_KEYS[i] if slot.is_keyboard
				else CharacterGuide.JOYPAD[i].get_slice(" ", 0), 64.0)
		if not slot.is_keyboard:
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.show_art(_art(i), ItemIcon.letters_of(ability(i)["name"]))
		icon.touched.connect(func() -> void: select(i))
		row.add_child(icon)
		_icons.append(icon)
	_detail_name = UiSkin.label("", 18, "title", UiSkin.TEXT, 5)
	_detail_facts = UiSkin.label("", 14, "number", UiSkin.GOLD, 4)
	_detail_text = UiSkin.label("", 14, "body", UiSkin.TEXT, 4)
	for label: Label in [_detail_name, _detail_facts, _detail_text]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_info.add_child(label)


func _mark() -> void:
	for i: int in _rows.size():
		_rows[i].set_selected(i == selected)
	for i: int in _icons.size():
		_icons[i].selected = i == selected
	if not wide:
		var one: Dictionary = ability()
		_detail_name.text = one["name"]
		_detail_facts.text = CharacterGuide.fill(one["facts"], _shown.kit_data)
		_detail_text.text = CharacterGuide.fill(one["text"], _shown.kit_data)


## Un retrato de la fila de arriba. El elegido lleva el aro del jugador; el que ya tiene otro, su color
## y apagado.
class Face extends Control:
	signal clicked

	var character: CharacterData
	var _art: Texture2D
	var _ring: Color = UiSkin.card_line
	var _owner_label: String = ""
	var _mine: bool = false
	var _hover: bool = false

	func setup(data: CharacterData, side: float, with_mouse: bool) -> void:
		character = data
		custom_minimum_size = Vector2(side, side)
		_art = HudThemes.portrait(String(data.id))
		mouse_filter = Control.MOUSE_FILTER_STOP if with_mouse else Control.MOUSE_FILTER_IGNORE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(func() -> void: _set_hover(true))
		mouse_exited.connect(func() -> void: _set_hover(false))
		tooltip_text = data.display_name

	func show_state(viewer: PlayerSlot, mine: bool) -> void:
		_mine = mine
		_owner_label = ""
		_ring = UiSkin.card_line
		for other: PlayerSlot in PlayerManager.active_slots():
			if other.character == character:
				_ring = other.color
				_owner_label = "" if other == viewer else other.label
		queue_redraw()

	func _set_hover(value: bool) -> void:
		_hover = value
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			clicked.emit()

	func _draw() -> void:
		var area := Rect2(Vector2.ZERO, size)
		var taken: bool = _owner_label != ""
		draw_rect(area, Color(_ring, 0.22) if _mine else Color(0.09, 0.08, 0.08))
		if _art != null:
			draw_texture_rect(_art, area.grow(-3.0), false, Color(0.32, 0.32, 0.34) if taken else
					(Color.WHITE if _mine or _hover else Color(0.72, 0.72, 0.72)))
		draw_rect(area.grow(-1.0), _ring if _mine or taken or not _hover else UiSkin.BRONZE_LIGHT, false, 4.0 if _mine else 2.0)
		if taken:
			var font: Font = UiSkin.font("number")
			var font_size: int = roundi(size.y * 0.34)
			var at := Vector2(0, size.y * 0.5 + font_size * 0.36)
			draw_string_outline(font, at, _owner_label, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, 7, Color(0, 0, 0, 0.9))
			draw_string(font, at, _owner_label, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, _ring.lightened(0.2))


## Una habilidad del panel ancho: el dibujo, el nombre, el botón, los números y qué hace.
class Row extends PanelContainer:
	signal touched

	const ICON_SIDE := 84.0

	var _slot: PlayerSlot
	var _is_selected: bool = false

	func setup(slot: PlayerSlot, index: int, info: Dictionary, art: Texture2D, numbers: Resource) -> void:
		_slot = slot
		mouse_filter = Control.MOUSE_FILTER_STOP if slot.is_keyboard else Control.MOUSE_FILTER_IGNORE
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 14)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(line)
		var icon := BigArt.new()
		icon.custom_minimum_size = Vector2(ICON_SIDE, ICON_SIDE)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.texture = art
		icon.letters = ItemIcon.letters_of(info["name"])
		icon.color = slot.color
		line.add_child(icon)
		var texts := VBoxContainer.new()
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		texts.add_theme_constant_override("separation", 0)
		texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(texts)
		var head := HBoxContainer.new()
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texts.add_child(head)
		var title := UiSkin.label(info["name"], 21, "title", UiSkin.TEXT, 5)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(title)
		var key: String = "Pasiva" if index == 0 else (CharacterGuide.KEYBOARD[index] if slot.is_keyboard else CharacterGuide.JOYPAD[index])
		head.add_child(UiSkin.label(key, 15, "number", slot.color.lightened(0.4), 4))
		for text: Array in [[CharacterGuide.fill(info["facts"], numbers), 16, "number", UiSkin.GOLD],
				[CharacterGuide.fill(info["text"], numbers), 16, "body", UiSkin.TEXT]]:
			var label := UiSkin.label(text[0], text[1], text[2], text[3], 4)
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			texts.add_child(label)
		set_selected(false)

	func set_selected(value: bool) -> void:
		_is_selected = value
		var style := StyleBoxFlat.new()
		style.bg_color = Color(_slot.color.lerp(Color.BLACK, 0.55), 0.42) if value else Color(1, 1, 1, 0.03)
		style.border_color = _slot.color
		style.border_width_left = 4 if value else 0
		style.set_corner_radius_all(5)
		style.content_margin_left = 12 if value else 8
		style.content_margin_right = 12
		style.content_margin_top = 7
		style.content_margin_bottom = 7
		add_theme_stylebox_override("panel", style)

	func _gui_input(event: InputEvent) -> void:
		var motion := event as InputEventMouseMotion
		if not _is_selected and motion != null and motion.relative != Vector2.ZERO:
			touched.emit()
