class_name CharacterGuide
extends BigMenu
## Guía del personaje: qué hace cada habilidad, con su dibujo, su botón y sus números. Los textos están
## en data/texts/guia.json, y los números salen de los datos del kit ({campo} o {campo%}), así no
## quedan viejos cuando se cambia el balance.

const TEXTS := "res://data/texts/guia.json"
const KINDS: Array[String] = ["Golpe común", "Habilidad fuerte", "Esquiva", "Definitiva"]
const KEYBOARD: Array[String] = ["Clic izquierdo", "Clic derecho", "Espacio", "Q"]
const JOYPAD: Array[String] = ["RT / R2", "LT / L2", "A / Cruz", "RB / R1"]

var data: CharacterData
var _guide: Dictionary
var _form: int = 0
var _holder: HBoxContainer
var _tabs: Array[Label] = []


static func texts_for(character: StringName) -> Dictionary:
	var all: Variant = JSON.parse_string(FileAccess.get_file_as_string(TEXTS))
	return all.get(String(character), {}) if all is Dictionary else {}


func open_for(owner_slot: PlayerSlot) -> void:
	data = owner_slot.character
	_guide = texts_for(data.id)
	open(owner_slot, data.display_name, data.blurb, "%sF1, Esc o B: cerrar" % (
			"A / D o la cruceta: cambiar entre %s   ·   " % " y ".join(_guide["forms"].map(func(f: Dictionary) -> String: return f["name"]))
			if _guide["forms"].size() > 1 else ""))
	var row: HBoxContainer = new_row(30)
	row.add_child(_sidebar())
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 14)
	row.add_child(right)
	if _guide["forms"].size() > 1:
		right.add_child(_build_tabs())
	_holder = HBoxContainer.new()
	_holder.add_theme_constant_override("separation", 18)
	right.add_child(_holder)
	show_form(0)
	finish()


func show_form(index: int) -> void:
	_form = wrapi(index, 0, _guide["forms"].size())
	for child: Node in _holder.get_children():
		_holder.remove_child(child)
		child.queue_free()
	for i: int in _tabs.size():
		_tabs[i].modulate = Color.WHITE if i == _form else Color(1, 1, 1, 0.4)
	var form: Dictionary = _guide["forms"][_form]
	for i: int in form["abilities"].size():
		var ability: Dictionary = form["abilities"][i]
		var card := BigCard.new()
		card.setup({"name": ability["name"], "tag": KINDS[i].to_upper(), "text": fill(ability["text"], data.kit_data),
				"art": HudThemes.icon(form["art"], i), "color": UiSkin.BRONZE_LIGHT,
				"keys": KEYBOARD[i] if slot.is_keyboard else JOYPAD[i],
				"footer": fill(ability["facts"], data.kit_data)}, Vector2(290, 560), 210.0, slot.color, 19)
		_holder.add_child(card)


func select(index: int) -> void:
	# Acá no se elige nada: izquierda y derecha cambian de forma.
	if index != selected and _guide["forms"].size() > 1:
		Sound.play("ui_move", -6.0, 0.0)
		show_form(_form + 1)


## Reemplaza {campo} por el número del kit: 0.2 con % es "20%", 1.5 es "1,5" y una lista "34 / 34 / 52".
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


func _sidebar() -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiSkin.frame(slot.color, "panel"))
	panel.custom_minimum_size = Vector2(430, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	panel.add_child(margin)
	margin.add_child(box)
	var portrait := BigArt.new()
	portrait.custom_minimum_size = Vector2(170, 170)
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	portrait.texture = HudThemes.portrait(String(data.id))
	portrait.letters = data.initials
	portrait.color = slot.color
	box.add_child(portrait)
	for stat: Array in [["Vida", _number(data.max_health)], ["Velocidad", _number(data.move_speed) + " m/s"],
			["Crítico", "%s%% (daño x%s)" % [_number(data.crit_chance * 100.0), _number(data.crit_multiplier)]]]:
		var line := HBoxContainer.new()
		var title := UiSkin.label(stat[0], 20, "body", UiSkin.TEXT_DIM, 4)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(title)
		line.add_child(UiSkin.label(stat[1], 20, "number", UiSkin.TEXT, 4))
		box.add_child(line)
	box.add_child(UiSkin.label("SIEMPRE ACTIVA", 15, "number", UiSkin.BRONZE_LIGHT, 4))
	box.add_child(UiSkin.label(_guide["passive"]["name"], 24, "title", UiSkin.BRONZE_LIGHT, 4))
	var text := UiSkin.label(fill(_guide["passive"]["text"], data.kit_data), 18, "body", UiSkin.TEXT, 4)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(text)
	return panel


func _build_tabs() -> Control:
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 40)
	for form: Dictionary in _guide["forms"]:
		var tab := UiSkin.label(form["name"], 28, "title", UiSkin.TEXT, 5)
		tabs.add_child(tab)
		_tabs.append(tab)
	return tabs
