class_name NetOverlay
extends CanvasLayer
## Lo que se muestra encima de todo jugando online: los avisos ("P2 se desconectó"), "esperando a los
## demás" y la demora de la conexión.

const NOTICE_TIME := 5.0
## Recién se muestra si la espera se nota.
const WAIT_DELAY := 0.6

var _notice: Label
var _wait: Label
var _ping: Label
var _waiting: float = -1.0
var _ping_timer: float = 0.0


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(AllyArrows.new())
	_notice = _label(26, Control.PRESET_CENTER_TOP)
	_notice.offset_top = 150.0
	_wait = _label(28, Control.PRESET_CENTER_BOTTOM)
	_wait.offset_bottom = -250.0
	_wait.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_wait.text = "Esperando a los demás..."
	_wait.visible = false
	_ping = _label(15, Control.PRESET_BOTTOM_RIGHT)
	_ping.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_ping.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_ping.offset_right = -12.0
	_ping.offset_bottom = -6.0
	Net.notice.connect(_on_notice)
	Net.room.waiting_changed.connect(func(value: bool) -> void:
		_waiting = 0.0 if value else -1.0
		_wait.visible = false)


func _process(delta: float) -> void:
	if _waiting >= 0.0:
		_waiting += delta
		_wait.visible = _waiting > WAIT_DELAY
	_ping_timer -= delta
	if _ping_timer > 0.0:
		return
	_ping_timer = 0.5
	_ping.visible = Net.online and Net.in_game
	if _ping.visible:
		var ms: int = roundi(Net.worst_ping() * 1000.0)
		_ping.text = "%d ms" % ms
		_ping.modulate = Color(1.0, 0.6, 0.5) if ms > 180 else Color(1, 1, 1, 0.6)


func _on_notice(text: String) -> void:
	_notice.text = text
	_notice.modulate.a = 1.0
	var fade: Tween = _notice.create_tween()
	fade.tween_interval(NOTICE_TIME)
	fade.tween_property(_notice, "modulate:a", 0.0, 0.6)


func _label(size: int, preset: Control.LayoutPreset) -> Label:
	var label := Label.new()
	label.set_anchors_and_offsets_preset(preset)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("outline_size", 8)
	add_child(label)
	return label
