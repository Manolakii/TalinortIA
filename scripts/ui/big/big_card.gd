class_name BigCard
extends PanelContainer
## Tarjeta grande (2026-12-30, pedido del grupo: jugando solo u online, los menús ocupan la pantalla).
## Arriba el dibujo, después qué es, el nombre y el texto. La usan las mejoras, la tienda y la guía.
##
## `info`: {name, text} y, si hace falta, {tag, color, art (Texture2D), letters, keys (botones), footer,
## footer_color, level, max_level, dim}.

signal hovered
signal clicked

var accent: Color = UiSkin.BRONZE_LIGHT
var selected: bool = false:
	set(value):
		if selected != value:
			selected = value
			_restyle()
var _tween: Tween


func setup(info: Dictionary, card_size: Vector2, art_height: float, accent_color: Color, text_size: int = 21) -> BigCard:
	accent = accent_color
	custom_minimum_size = card_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var color: Color = info.get("color", UiSkin.BRONZE_LIGHT)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	if art_height > 0.0:
		var art := BigArt.new()
		art.custom_minimum_size = Vector2(0, art_height)
		art.texture = info.get("art")
		art.color = color
		art.letters = info.get("letters", ItemIcon.letters_of(info["name"]))
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(art)
	if info.has("tag"):
		_line(box, info["tag"], text_size - 5, "number", color.darkened(0.1))
	_line(box, info["name"], text_size + 7, "title", color.lightened(0.15))
	if info.has("keys"):
		_line(box, info["keys"], text_size - 3, "number", UiSkin.BRONZE_LIGHT)
	if info.get("max_level", 1) > 1:
		_line(box, "Nivel " + "●".repeat(info["level"]) + "○".repeat(info["max_level"] - info["level"]),
				text_size - 3, "body", color)
	var rule := ColorRect.new()
	rule.color = Color(color, 0.35)
	rule.custom_minimum_size = Vector2(0, 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(rule)
	var text := _line(box, info["text"], text_size, "body", UiSkin.TEXT)
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	if info.has("footer"):
		_line(box, info["footer"], text_size + 5, "number", info.get("footer_color", UiSkin.GOLD))
	if info.get("dim", false):
		box.modulate = Color(1, 1, 1, 0.4)
	gui_input.connect(func(event: InputEvent) -> void:
		# Solo si el mouse se movió: quieto en el medio, no tiene que marcar una tarjeta al abrir.
		var motion := event as InputEventMouseMotion
		if motion != null and motion.relative != Vector2.ZERO and not selected:
			hovered.emit()
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			clicked.emit())
	_restyle()
	return self


func _line(box: VBoxContainer, text: String, font_size: int, kind: String, color: Color) -> Label:
	var label := UiSkin.label(text, font_size, kind, color, 4)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(label)
	return label


## La elegida se agranda apenas, con el borde y el brillo del color del jugador.
func _restyle() -> void:
	var style: StyleBoxFlat = UiSkin.card(selected, accent)
	style.set_border_width_all(5 if selected else 3)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(16)
	style.shadow_size = 22 if selected else 0
	add_theme_stylebox_override("panel", style)
	z_index = 1 if selected else 0
	if not is_inside_tree():
		return
	pivot_offset = size * 0.5
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE * (1.035 if selected else 1.0), 0.1).set_ease(Tween.EASE_OUT)
