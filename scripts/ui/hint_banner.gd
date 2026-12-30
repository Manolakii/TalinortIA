class_name HintBanner
extends CanvasLayer
## Cartelito de consejo (Hints): arriba a la derecha, sin tapar la
## pelea ni frenar el juego. Si llegan varios juntos, salen de a uno.

const SHOW_TIME := 7.0
const FADE := 0.35
## Mientras haya una pantalla completa de este grupo (Yole, la guía), el consejo espera.
const WAIT_GROUP := &"cover_screen"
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
	# Arriba de elegir mejora (36), que oscurece todo; abajo del inventario y la pausa.
	layer = 38
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiSkin.frame())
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
	_panel.offset_top = 24.0
	var box := VBoxContainer.new()
	_panel.add_child(box)
	var title := Label.new()
	title.text = "Consejo"
	UiSkin.style_label(title, 17, "title", GOLD)
	box.add_child(title)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(440, 0)
	UiSkin.style_label(_text, 19, "body", UiSkin.TEXT, 4)
	box.add_child(_text)


func push(message: String) -> void:
	_queue.append(message)


func current() -> String:
	return _text.text if _time_left > 0.0 else ""


func _process(delta: float) -> void:
	if get_tree().get_first_node_in_group(WAIT_GROUP) != null:
		_panel.modulate.a = 0.0
		return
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
