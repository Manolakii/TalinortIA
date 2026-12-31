class_name BigCard
extends Control
## Tarjeta de los menús grandes (2026-12-30: jugando solo u online). La usan elegir mejora u objeto y
## la tienda. El nodo queda quieto en su lugar y lo que se mueve es lo de adentro (`body`), así las
## animaciones no pelean con los contenedores y se pueden cortar en cualquier momento.
##
## `info`: {name, text} y, si hace falta, {tag, color, art (Texture2D), letters, footer, footer_color,
## level, max_level}.

signal hovered
signal clicked

## TALL: vertical, para elegir. POCKET: bolsillo del chaleco de Yole. BAR: baja y ancha, sin dibujo.
## LONG_POCKET: bolsillo alto, con lo de TALL adentro (Yole antes del boss).
enum Look { TALL, POCKET, BAR, LONG_POCKET }

const FOLLOW := 18.0
const COLORS: Dictionary = {
	Look.TALL: [Color(0.07, 0.057, 0.05), Color(0.42, 0.29, 0.15)],
	Look.POCKET: [Color(0.265, 0.17, 0.12), Color(0.13, 0.08, 0.055)],
	Look.BAR: [Color(0.13, 0.095, 0.075), Color(0.42, 0.29, 0.15)],
	Look.LONG_POCKET: [Color(0.265, 0.17, 0.12), Color(0.13, 0.08, 0.055)],
}

var accent: Color = UiSkin.BRONZE_LIGHT
var look: Look = Look.TALL
var selected: bool = false
var body: PanelContainer
var footer: Label
var _style: StyleBoxFlat
var _glow: Panel
var _content: VBoxContainer
var _stamp: Label
var _focus: float = 0.0
var _drawn_focus: float = -1.0
## 0 = afuera, 1 = en su lugar. Se anima al entrar y al salir.
var _intro: float = 1.0
var _drop: float = 0.0
var _fade: float = 1.0
var _kick: float = 0.0
var _shake: float = 0.0
var _tween: Tween


func setup(info: Dictionary, card_size: Vector2, accent_color: Color, card_look: Look = Look.TALL) -> BigCard:
	accent = accent_color
	look = card_look
	custom_minimum_size = card_size
	size = card_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	_glow = Panel.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.size = card_size
	var halo := StyleBoxFlat.new()
	halo.bg_color = Color(accent, 0.25)
	halo.set_corner_radius_all(12)
	halo.shadow_color = Color(accent, 0.45)
	halo.shadow_size = 22
	_glow.add_theme_stylebox_override("panel", halo)
	add_child(_glow)
	body = PanelContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.size = card_size
	_style = StyleBoxFlat.new()
	_style.bg_color = COLORS[look][0]
	_style.border_color = COLORS[look][1]
	_style.set_border_width_all(3)
	_style.set_corner_radius_all(8)
	_style.set_content_margin_all(16.0 if look == Look.TALL else 14.0)
	_style.anti_aliasing_size = 0.7
	if look in [Look.POCKET, Look.LONG_POCKET]:
		_style.corner_radius_bottom_left = 26
		_style.corner_radius_bottom_right = 26
	body.add_theme_stylebox_override("panel", _style)
	add_child(body)
	_content = VBoxContainer.new()
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_content)
	var color: Color = info.get("color", UiSkin.BRONZE_LIGHT)
	match look:
		Look.TALL: _build_tall(info, color)
		Look.POCKET: _build_pocket(info, color)
		Look.BAR: _build_bar(info, color)
		Look.LONG_POCKET: _build_long_pocket(info, color)
	_apply()
	return self


## Entra desde abajo, con un rebote cortito.
func enter(delay: float) -> void:
	_intro = 0.0
	_restart_tween()
	_tween.tween_property(self, "_intro", 1.0, 0.42).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Se va: la elegida crece y se apaga; las otras caen.
func leave(picked: bool) -> void:
	_restart_tween()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if picked:
		_kick = 1.0
		_tween.tween_property(self, "_fade", 0.0, 0.22).set_delay(0.3)
	else:
		_tween.set_parallel(true)
		_tween.tween_property(self, "_drop", 1.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_tween.tween_property(self, "_fade", 0.0, 0.24)


## Golpecito al elegirla o comprarla.
func kick() -> void:
	_kick = 1.0


## Que no con la cabeza (no alcanza la plata).
func deny() -> void:
	_shake = 1.0


func set_sold(animate: bool) -> void:
	if _stamp != null:
		return
	_stamp = UiSkin.label("VENDIDO", 38, "title", Color(0.93, 0.86, 0.72), 10)
	_stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stamp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stamp.position = -Vector2.ONE * _style.content_margin_left
	_stamp.size = custom_minimum_size
	_stamp.pivot_offset = custom_minimum_size * 0.5
	_stamp.rotation = deg_to_rad(-9.0)
	# En un Control suelto: puesto directo en el panel, se endereza solo.
	var hook := Control.new()
	hook.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(hook)
	hook.add_child(_stamp)
	_content.modulate = Color(0.5, 0.5, 0.5, 0.45)
	if animate:
		_stamp.scale = Vector2.ONE * 2.2
		_stamp.modulate.a = 0.0
		var tween: Tween = create_tween().set_parallel(true)
		tween.tween_property(_stamp, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(_stamp, "modulate:a", 1.0, 0.1)


func _process(delta: float) -> void:
	var follow: float = 1.0 - exp(-delta * FOLLOW)
	_focus = lerpf(_focus, 1.0 if selected else 0.0, follow)
	_kick = move_toward(_kick, 0.0, delta * 3.5)
	_shake = move_toward(_shake, 0.0, delta * 2.6)
	_apply()


func _apply() -> void:
	var grow: float = 0.03 if look != Look.BAR else 0.015
	var at := Vector2(sin(_shake * 30.0) * _shake * 9.0, (1.0 - _intro) * 90.0 - _focus * 7.0 + _drop * 120.0)
	var turn: float = (1.0 - _intro) * 0.06 - _drop * 0.05
	var zoom: Vector2 = Vector2.ONE * (lerpf(0.88, 1.0, _intro) * (1.0 + grow * _focus + 0.07 * sin(_kick * PI)))
	for node: Control in [_glow, body]:
		node.pivot_offset = custom_minimum_size * 0.5
		node.position = at
		node.rotation = turn
		node.scale = zoom
	body.modulate.a = clampf(_intro * 1.6, 0.0, 1.0) * _fade
	_glow.modulate.a = _focus * _fade * clampf(_intro, 0.0, 1.0)
	z_index = 1 if selected else 0
	if absf(_focus - _drawn_focus) > 0.004:
		_drawn_focus = _focus
		_style.border_color = (COLORS[look][1] as Color).lerp(accent, _focus)
		_style.bg_color = (COLORS[look][0] as Color).lightened(0.07 * _focus)


func _gui_input(event: InputEvent) -> void:
	# Solo si el mouse se movió: quieto en el medio, no tiene que marcar una tarjeta al abrir.
	var motion := event as InputEventMouseMotion
	if motion != null and motion.relative != Vector2.ZERO and not selected:
		hovered.emit()
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		clicked.emit()


func _restart_tween() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()


# --- Armado ---

## Los textos largos van en letra un poco más chica, para que la tarjeta no crezca.
func _text_size(text: String, normal: int) -> int:
	if text.length() > 170:
		return normal - 4
	return normal - 1 if text.length() > 60 else normal


func _build_tall(info: Dictionary, color: Color) -> void:
	_content.add_theme_constant_override("separation", 6)
	var art := _art(info, color, 96.0 if String(info["text"]).length() > 170 else 128.0)
	art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_content.add_child(art)
	if info.has("tag"):
		_line(info["tag"], 14, "number", color.darkened(0.08))
	_line(info["name"], 24, "title", color.lightened(0.2))
	if info.get("max_level", 1) > 1:
		_line("Nivel " + "●".repeat(info["level"]) + "○".repeat(info["max_level"] - info["level"]), 16, "body", color)
	_rule(color)
	var text := _line(info["text"], _text_size(info["text"], 20), "body", UiSkin.TEXT)
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if info.get("footer", "") != "":
		footer = _line(info["footer"], 16, "body", info.get("footer_color", UiSkin.TEXT_DIM))


func _build_pocket(info: Dictionary, color: Color) -> void:
	_content.add_theme_constant_override("separation", 7)
	var stitches := PocketStitches.new()
	stitches.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.add_child(stitches)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 12)
	_content.add_child(top)
	top.add_child(_art(info, color, 72.0))
	var names := VBoxContainer.new()
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.add_theme_constant_override("separation", 0)
	top.add_child(names)
	for line: Array in [[info.get("tag", ""), 13, "number", color.lightened(0.1)], [info["name"], 21, "title", color.lightened(0.35)]]:
		if line[0] != "":
			var label := UiSkin.label(line[0], line[1], line[2], line[3], 5)
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			label.add_theme_constant_override("line_spacing", -4)
			names.add_child(label)
	var long: bool = String(info["text"]).length() > 150
	var text := _line(info["text"], 15 if long else 18, "body", UiSkin.TEXT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text.add_theme_constant_override("line_spacing", -1)
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	footer = _line(info.get("footer", ""), 22, "number", info.get("footer_color", UiSkin.GOLD))


func _build_long_pocket(info: Dictionary, color: Color) -> void:
	var stitches := PocketStitches.new()
	stitches.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.add_child(stitches)
	_build_tall(info, color)
	if footer != null:
		footer.add_theme_font_override("font", UiSkin.font("number"))
		footer.add_theme_font_size_override("font_size", 24)


func _build_bar(info: Dictionary, color: Color) -> void:
	_content.add_theme_constant_override("separation", 0)
	_content.alignment = BoxContainer.ALIGNMENT_CENTER
	_line(info["name"], 21, "title", color.lightened(0.2))
	if info.get("text", "") != "":
		_line(info["text"], 15, "body", UiSkin.TEXT_DIM)
	if info.get("footer", "") != "":
		footer = _line(info["footer"], 19, "number", info.get("footer_color", UiSkin.GOLD))


func _art(info: Dictionary, color: Color, side: float) -> BigArt:
	var art := BigArt.new()
	art.custom_minimum_size = Vector2(side, side)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	art.texture = info.get("art")
	art.color = color
	art.letters = info.get("letters", "")
	if art.letters == "":
		art.letters = ItemIcon.letters_of(info["name"])
	return art


func _line(text: String, font_size: int, kind: String, color: Color) -> Label:
	var label := UiSkin.label(text, font_size, kind, color, 5)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(label)
	return label


func _rule(color: Color) -> void:
	var rule := ColorRect.new()
	rule.color = Color(color, 0.35)
	rule.custom_minimum_size = Vector2(0, 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(rule)


## La costura del bolsillo.
class PocketStitches extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		show_behind_parent = false

	func _draw() -> void:
		var area := Rect2(Vector2.ZERO, size).grow(5.0)
		var thread := Color(0.72, 0.52, 0.27, 0.65)
		draw_dashed_line(area.position + Vector2(4, 0), Vector2(area.end.x - 4, area.position.y), thread, 1.6, 8.0, true, true)
		draw_dashed_line(area.position + Vector2(0, 4), Vector2(area.position.x, area.end.y - 20), thread, 1.6, 8.0, true, true)
		draw_dashed_line(Vector2(area.end.x, area.position.y + 4), Vector2(area.end.x, area.end.y - 20), thread, 1.6, 8.0, true, true)
		draw_dashed_line(Vector2(area.position.x + 20, area.end.y), Vector2(area.end.x - 20, area.end.y), thread, 1.6, 8.0, true, true)
