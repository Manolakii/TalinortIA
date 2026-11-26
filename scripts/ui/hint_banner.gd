class_name HintBanner
extends CanvasLayer
## Cartelito de consejo (Hints): arriba a la derecha, sin tapar la
## pelea ni frenar el juego. Si llegan varios juntos, salen de a uno.

const SHOW_TIME := 7.0
const FADE := 0.35
const GOLD := Color(1.0, 0.82, 0.3)

var _queue: Array[String] = []
var _panel: PanelContainer
var _text: Label
var _time_left: float = 0.0

static var _instance: HintBanner


static func get_or_create(root: Node) -> HintBanner:
	if is_instance_valid(_instance):
		return _instance
	var banner := HintBanner.new()
	_instance = banner
	banner.name = "HintBanner"
	root.add_child.call_deferred(banner)
	return banner


func _init() -> void:
	layer = 30
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.07, 0.09, 0.9)
	style.border_color = GOLD
	style.border_width_left = 4
	style.set_corner_radius_all(8)
	style.set_content_margin_all(12)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.custom_minimum_size = Vector2(440, 0)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.modulate.a = 0.0
	# Arriba a la derecha: a la izquierda está la info de prueba (F4) y al centro, el título y el boss.
	var corner := Control.new()
	corner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(corner)
	corner.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_panel.offset_right = -24.0
	_panel.offset_top = 70.0
	var box := VBoxContainer.new()
	_panel.add_child(box)
	var title := Label.new()
	title.text = "Consejo"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", GOLD)
	box.add_child(title)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(440, 0)
	_text.add_theme_font_size_override("font_size", 20)
	_text.add_theme_color_override("font_color", Color(0.92, 0.92, 0.95))
	box.add_child(_text)


func push(message: String) -> void:
	_queue.append(message)


func current() -> String:
	return _text.text if _time_left > 0.0 else ""


func _process(delta: float) -> void:
	if _time_left > 0.0:
		_time_left -= delta
		var shown: float = SHOW_TIME - _time_left
		_panel.modulate.a = clampf(minf(shown, _time_left) / FADE, 0.0, 1.0)
		return
	_panel.modulate.a = 0.0
	if _queue.is_empty():
		return
	_text.text = _queue.pop_front()
	_time_left = SHOW_TIME
	Sound.play("ui_move", -4.0, 0.0)
