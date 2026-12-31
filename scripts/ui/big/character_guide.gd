class_name CharacterGuide
extends CanvasLayer
## Guía de tu personaje (2026-12-30, pedido del grupo): F1 o LB (L1) en plena partida. A la izquierda está
## tu personaje en 3D haciendo la habilidad que mirás; a la derecha, qué hace, con qué botón y sus números.
##
## Los textos están en data/texts/guia.json y los números salen de los datos del kit ({campo} o {campo%}),
## así no quedan viejos cuando se cambia el balance.

signal closed

const TEXTS := "res://data/texts/guia.json"
const KINDS: Array[String] = ["SIEMPRE ACTIVA", "GOLPE COMÚN", "HABILIDAD FUERTE", "ESQUIVA", "DEFINITIVA"]
const KEYBOARD: Array[String] = ["", "Clic izquierdo", "Clic derecho", "Espacio", "Q"]
const JOYPAD: Array[String] = ["", "RT (R2)", "LT (L2)", "A (Cruz)", "RB (R1)"]
const SHORT_KEYS: Array[String] = ["", "Clic izq.", "Clic der.", "Espacio", "Q"]
const PANEL := Vector2(1090, 545)
const ICON := 104.0
const ICON_GAP := 22.0

static var _all: Dictionary = {}

var slot: PlayerSlot
var data: CharacterData
var stage: ActorStage
var selected: int = 0
var form: int = 0
var _guide: Dictionary
var _color: Color
var _root: Control
var _icons: Array[GuideIcon] = []
var _tabs: Array[Label] = []
var _mark: ColorRect
var _detail: Control
var _kind: Label
var _title: Label
var _key: Label
var _key_box: PanelContainer
var _facts: HFlowContainer
var _text: Label
var _detail_tween: Tween
var _wait: float = 0.2
var _closing: bool = false


static func texts_for(character: StringName) -> Dictionary:
	if _all.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(TEXTS))
		_all = parsed if parsed is Dictionary else {}
	return _all.get(String(character), {})


## Dibujo de la habilidad que nombra `text` (una mejora, una reliquia), o el retrato. Null si no hay arte.
static func art_for(character: StringName, text: String) -> Texture2D:
	var fallback: String = ""
	for one: Dictionary in texts_for(character).get("forms", []):
		if one["art"] == "":
			continue
		if fallback == "" or text.contains(one["name"]):
			fallback = one["art"]
		for i: int in one["abilities"].size():
			for word: String in one["abilities"][i]["words"]:
				if text.contains(word) and HudThemes.icon(one["art"], i) != null:
					return HudThemes.icon(one["art"], i)
	return HudThemes.portrait(fallback) if fallback != "" else null


## Reemplaza {campo} por el número del kit: 0.2 con % es "20%", 1.5 es "1,5" y una lista, "34 / 34 / 52".
static func fill(text: String, numbers: Resource) -> String:
	var regex := RegEx.create_from_string("\\{(\\w+)(%?)\\}")
	for found: RegExMatch in regex.search_all(text):
		var value: Variant = numbers.get(found.get_string(1))
		var shown: String = " / ".join(Array(value).map(_number)) if value is Array \
				else _number(value * 100.0) + "%" if found.get_string(2) == "%" else _number(value)
		text = text.replace(found.get_string(), shown)
	return text


static func _number(value: Variant) -> String:
	return String.num(float(value), 2).trim_suffix(".0").replace(".", ",")


func open(owner_slot: PlayerSlot) -> void:
	slot = owner_slot
	data = slot.character
	_color = slot.color
	_guide = texts_for(data.id)
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 46
	add_to_group(HintBanner.WAIT_GROUP)
	slot.input.consume_all()
	_build()
	_show_form(0)
	Sound.play("ui_confirm", -8.0, 0.0)


func close() -> void:
	if _closing:
		return
	_closing = true
	slot.input.consume_all()
	closed.emit()
	var tween: Tween = create_tween()
	tween.tween_property(_root, "modulate:a", 0.0, 0.12)
	tween.tween_callback(queue_free)


func select(index: int) -> void:
	index = wrapi(index, 0, _icons.size())
	if index == selected:
		return
	selected = index
	Sound.play("ui_move", -6.0, 0.0)
	_show_ability()


func next_form(step: int) -> void:
	if _guide["forms"].size() < 2:
		return
	Sound.play("ui_move", -4.0, 0.0)
	_show_form(wrapi(form + step, 0, _guide["forms"].size()))


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or _closing:
		return
	var input: PlayerInput = slot.input
	if input.just_pressed(PlayerInput.Action.GUIDE) or input.just_pressed(PlayerInput.Action.BACK) \
			or input.just_pressed(PlayerInput.Action.PAUSE):
		close()
		return
	var direction: Vector2 = BigMenu.pressed_direction(input)
	if direction.x != 0.0:
		select(selected + int(direction.x))
	elif direction.y != 0.0:
		next_form(int(direction.y))


func _process(delta: float) -> void:
	if _icons.is_empty() or _closing:
		return
	# La marca de abajo se desliza hasta el ícono elegido.
	var target: float = _icons[selected].position.x
	_mark.position.x = lerpf(_mark.position.x, target, 1.0 - exp(-delta * 16.0))


func _show_form(index: int) -> void:
	form = index
	var one: Dictionary = _guide["forms"][form]
	for i: int in _tabs.size():
		_tabs[i].modulate = Color.WHITE if i == form else Color(1, 1, 1, 0.38)
	for i: int in _icons.size():
		var art: Texture2D = null
		if one["art"] != "":
			art = HudThemes.portrait(one["art"]) if i == 0 else HudThemes.icon(one["art"], i - 1)
		var ability_name: String = _guide["passive"]["name"] if i == 0 else one["abilities"][i - 1]["name"]
		_icons[i].show_art(art, ItemIcon.letters_of(ability_name))
	stage.show_character(data, StringName(one["variant"]), _color)
	_show_ability()


func _show_ability() -> void:
	var one: Dictionary = _guide["passive"] if selected == 0 else _guide["forms"][form]["abilities"][selected - 1]
	for i: int in _icons.size():
		_icons[i].selected = i == selected
	_kind.text = KINDS[selected]
	_title.text = one["name"]
	_key.text = KEYBOARD[selected] if slot.is_keyboard else JOYPAD[selected]
	_key_box.visible = _key.text != ""
	for child: Node in _facts.get_children():
		_facts.remove_child(child)
		child.queue_free()
	for fact: String in fill(one["facts"], data.kit_data).split(" · "):
		_facts.add_child(_chip(fact))
	_text.text = fill(one["text"], data.kit_data)
	stage.perform(one["anim"])
	# El texto entra corrido y se acomoda.
	if _detail_tween != null:
		_detail_tween.kill()
	_detail.modulate.a = 0.0
	_detail.position.x = 26.0
	_detail_tween = create_tween().set_parallel(true)
	_detail_tween.tween_property(_detail, "modulate:a", 1.0, 0.16)
	_detail_tween.tween_property(_detail, "position:x", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


# --- Armado ---

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = BigMenu.DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.14)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)
	var holder := Control.new()
	holder.custom_minimum_size = PANEL
	center.add_child(holder)
	var panel := Panel.new()
	panel.size = PANEL
	panel.add_theme_stylebox_override("panel", UiSkin.frame(_color, "panel"))
	holder.add_child(panel)
	_build_left(holder)
	_build_right(holder)
	var plate := BigMenu.plate(holder, "cartel", UiSkin.label(data.display_name, 32, "title", UiSkin.INK, 0), 420.0)
	plate.position = Vector2((PANEL.x - plate.get_combined_minimum_size().x) * 0.5, -36)
	var hint := UiSkin.label("Habilidad: A / D, cruceta o mouse%s   ·   Cerrar: F1 o Esc (LB o B)" % (
			"   ·   %s: W / S" % " o ".join(_guide["forms"].map(func(f: Dictionary) -> String: return f["name"]))
			if _guide["forms"].size() > 1 else ""), 18, "body", UiSkin.TEXT_DIM, 5)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.position = Vector2(0, PANEL.y + 14)
	hint.size = Vector2(PANEL.x, 26)
	holder.add_child(hint)
	UiMotion.pop_in(holder)


func _build_left(holder: Control) -> void:
	var back := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.045, 0.045, 0.75)
	style.set_corner_radius_all(6)
	style.border_color = Color(_color, 0.55)
	style.border_width_bottom = 4
	back.add_theme_stylebox_override("panel", style)
	back.position = Vector2(34, 44)
	back.size = Vector2(330, 346)
	holder.add_child(back)
	stage = ActorStage.new()
	# Más ancho que el recuadro: las armas y los saltos no se cortan.
	stage.position = Vector2(4, 8)
	stage.size = Vector2(390, 382)
	holder.add_child(stage)
	stage.frame(Vector3(0, 1.45, 5.4), Vector3(0, 1.12, 0), 29.0)
	var blurb := UiSkin.label(data.blurb, 15, "body", UiSkin.TEXT_DIM, 4)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	blurb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	blurb.position = Vector2(34, 396)
	blurb.size = Vector2(330, 66)
	holder.add_child(blurb)
	var stats := HBoxContainer.new()
	stats.position = Vector2(34, 466)
	stats.size = Vector2(330, 50)
	holder.add_child(stats)
	for stat: Array in [["Vida", _number(data.max_health)], ["Velocidad", _number(data.move_speed)],
			["Crítico", _number(data.crit_chance * 100.0) + "%"]]:
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", -4)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for line: Array in [[stat[1], 24, "number", UiSkin.TEXT], [stat[0], 15, "body", UiSkin.TEXT_DIM]]:
			var label := UiSkin.label(line[0], line[1], line[2], line[3], 4)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(label)
		stats.add_child(box)


func _build_right(holder: Control) -> void:
	var right := Control.new()
	right.position = Vector2(400, 44)
	right.size = Vector2(PANEL.x - 400 - 40, PANEL.y - 80)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(right)
	var top: float = 0.0
	if _guide["forms"].size() > 1:
		var tabs := HBoxContainer.new()
		tabs.add_theme_constant_override("separation", 30)
		tabs.position = Vector2(2, -4)
		right.add_child(tabs)
		for i: int in _guide["forms"].size():
			var tab := UiSkin.label(_guide["forms"][i]["name"], 23, "title", UiSkin.BRONZE_LIGHT, 5)
			tab.mouse_filter = Control.MOUSE_FILTER_STOP
			tab.gui_input.connect(func(event: InputEvent) -> void:
				if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and i != form:
					next_form(i - form))
			tabs.add_child(tab)
			_tabs.append(tab)
		top = 40.0
	for i: int in KINDS.size():
		var icon := GuideIcon.new()
		icon.setup(_color, SHORT_KEYS[i] if slot.is_keyboard else JOYPAD[i].get_slice(" ", 0))
		icon.position = Vector2(i * (ICON + ICON_GAP), top)
		icon.touched.connect(func() -> void: select(i))
		right.add_child(icon)
		_icons.append(icon)
	_mark = ColorRect.new()
	_mark.color = _color
	_mark.position = Vector2(0, top + ICON + 30)
	_mark.size = Vector2(ICON, 4)
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(_mark)
	var clip := Control.new()
	clip.position = Vector2(0, top + ICON + 48)
	clip.size = Vector2(right.size.x, right.size.y - clip.position.y)
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(clip)
	var detail := VBoxContainer.new()
	detail.size = clip.size
	detail.add_theme_constant_override("separation", 10)
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(detail)
	_detail = detail
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	detail.add_child(head)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", -2)
	head.add_child(names)
	_kind = UiSkin.label("", 14, "number", _color.lightened(0.35), 4)
	_title = UiSkin.label("", 30, "title", UiSkin.BRONZE_LIGHT, 6)
	names.add_child(_kind)
	names.add_child(_title)
	_key = UiSkin.label("", 18, "number", UiSkin.TEXT, 4)
	_key_box = _boxed(_key, Color(0.2, 0.19, 0.2), Color(0.55, 0.52, 0.5))
	_key_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_key_box)
	_facts = HFlowContainer.new()
	_facts.add_theme_constant_override("h_separation", 10)
	_facts.add_theme_constant_override("v_separation", 8)
	detail.add_child(_facts)
	_text = UiSkin.label("", 21, "body", UiSkin.TEXT, 5)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(_text)


func _chip(text: String) -> Control:
	return _boxed(UiSkin.label(text, 17, "number", UiSkin.GOLD, 4), Color(0.1, 0.08, 0.06, 0.9), UiSkin.card_line)


func _boxed(label: Label, fill_color: Color, border: Color) -> PanelContainer:
	var box := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = fill_color
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 4
	style.content_margin_bottom = 5
	box.add_theme_stylebox_override("panel", style)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(label)
	return box


## Un ícono de la fila: el dibujo de la habilidad y su botón abajo. El elegido crece.
class GuideIcon extends Control:
	signal touched

	var selected: bool = false
	var _art := BigArt.new()
	var _caption: Label
	var _accent: Color
	var _focus: float = 0.0

	func setup(accent: Color, caption: String, side: float = ICON) -> void:
		_accent = accent
		custom_minimum_size = Vector2(side, side + 28)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_STOP
		_art.size = Vector2(side, side)
		_art.pivot_offset = _art.size * 0.5
		add_child(_art)
		_caption = UiSkin.label(caption if caption != "" else "Pasiva", 15, "body", UiSkin.TEXT_DIM, 4)
		_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_caption.position = Vector2(-10, side + 4)
		_caption.size = Vector2(side + 20, 22)
		_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_caption)

	func show_art(texture: Texture2D, letters: String) -> void:
		_art.texture = texture
		_art.letters = letters
		_art.queue_redraw()

	func _process(delta: float) -> void:
		var last: float = _focus
		_focus = lerpf(_focus, 1.0 if selected else 0.0, 1.0 - exp(-delta * 16.0))
		_art.scale = Vector2.ONE * lerpf(0.9, 1.0, _focus)
		_art.modulate = Color(0.62, 0.62, 0.62).lerp(Color.WHITE, _focus)
		_art.color = (UiSkin.card_line as Color).lerp(_accent, _focus)
		_caption.modulate = Color(1, 1, 1, lerpf(0.75, 1.0, _focus))
		if absf(last - _focus) > 0.002:
			_art.queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		var motion := event as InputEventMouseMotion
		if (motion != null and motion.relative != Vector2.ZERO) \
				or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed):
			if not selected:
				touched.emit()
