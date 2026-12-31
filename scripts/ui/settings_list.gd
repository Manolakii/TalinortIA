class_name SettingsList
extends WordMenu
## La lista de la pausa, con un valor al lado de cada opción (menú de opciones). Las cantidades se ven como
## gemas prendidas; lo demás, como una palabra entre dos flechas. Las opciones sin valor ("Volver") van en
## el medio, como en la pausa.
##
## Con el mouse: clic en la flecha o en la mitad izquierda del valor lo baja, en la derecha lo sube.

## Pidieron cambiar la opción marcada con el mouse (-1 o 1).
signal nudged(step: int)

const WIDTH := 1100.0
const NAME_X := 74.0
## El valor va entre las dos flechas; el número de las cantidades, a la derecha.
const ARROW_LEFT := 628.0
const ARROW_RIGHT := 896.0
const NUMBER_X := 922.0
const VALUE_SIZE := 30
const PIP_ON := Color(1.0, 0.74, 0.16)
const PIP_OFF := Color(0.32, 0.27, 0.22)

var _values: Array[Dictionary] = []
var _nudge: float = 0.0
var _nudge_step: int = 1


func _init() -> void:
	font_size = 34
	row_height = 56.0


func set_entries(entries: Array, first: int = 0) -> void:
	super.set_entries(entries, first)
	_values.resize(entries.size())
	custom_minimum_size = Vector2(WIDTH, row_height * entries.size())


## `value`: {text} y, si es una cantidad, {steps, lit}. `first` y `last` apagan la flecha que no hace nada.
func set_value(row: int, value: Dictionary) -> void:
	_values[row] = value
	queue_redraw()


## Saltito de la flecha al cambiar el valor.
func nudge(step: int) -> void:
	_nudge = 1.0
	_nudge_step = step


func _process(delta: float) -> void:
	_nudge = move_toward(_nudge, 0.0, delta * 5.0)
	super._process(delta)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null:
		super._gui_input(event)
		return
	var row: int = _row_at(click.position)
	if not click.pressed or row < 0 or not click.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		return
	accept_event()
	_select(row)
	if _values[row].is_empty():
		choose(true)
		return
	var at: float = click.position.x
	var down: bool = click.button_index == MOUSE_BUTTON_RIGHT \
			or (at > ARROW_LEFT - 34.0 and at < (ARROW_LEFT + ARROW_RIGHT) * 0.5)
	nudged.emit(-1 if down else 1)


func _draw_row(row: int) -> void:
	if _values[row].is_empty():
		super._draw_row(row)
		return
	var font: Font = UiSkin.font("title")
	var arrive: float = _arrival(row)
	var zoom: float = _scale() * (1.0 + 0.06 * _glow[row])
	var middle := Vector2(size.x * 0.5, (row + 0.5) * row_height + (1.0 - arrive) * 26.0)
	var baseline: float = (font.get_ascent(DRAWN_SIZE) - font.get_descent(DRAWN_SIZE)) * 0.5 * zoom
	if _glow[row] > 0.0:
		_draw_band(middle, WIDTH - 200.0, _glow[row] * arrive)
		_draw_gems(middle, WIDTH * 0.5 - 30.0, row, arrive)
	_draw_word(row, NAME_X, middle.y + baseline, zoom, arrive)
	_draw_value(row, middle.y, arrive)


func _draw_value(row: int, y: float, arrive: float) -> void:
	var value: Dictionary = _values[row]
	var ink: Color = IDLE.lerp(PICKED, _glow[row])
	var kick: float = sin(_nudge * PI) * 7.0 if row == selected else 0.0
	for side: int in [-1, 1]:
		var stuck: bool = value.get("first" if side < 0 else "last", false)
		var tip := Vector2(ARROW_LEFT if side < 0 else ARROW_RIGHT, y)
		tip.x += side * (kick if side == _nudge_step else 0.0)
		var alpha: float = lerpf(0.3, 1.0, _glow[row]) * (0.25 if stuck else 1.0) * arrive
		var arrow := PackedVector2Array([tip + Vector2(side * 9.0, 0), tip + Vector2(-side * 6.0, -10), tip + Vector2(-side * 6.0, 10)])
		var under := PackedVector2Array([tip + Vector2(side * 14.0, 0), tip + Vector2(-side * 9.0, -16), tip + Vector2(-side * 9.0, 16)])
		draw_colored_polygon(under, Color(OUTLINE, OUTLINE.a * alpha))
		draw_colored_polygon(arrow, Color(ink, alpha))
	var font: Font = UiSkin.font("number")
	var base: float = y + (font.get_ascent(VALUE_SIZE) - font.get_descent(VALUE_SIZE)) * 0.5
	var steps: int = value.get("steps", 0)
	if steps == 0:
		var word: Color = Color(ink, arrive * (0.6 if value.get("off", false) and row != selected else 1.0))
		_draw_text(font, Vector2(ARROW_LEFT, base), value["text"], ARROW_RIGHT - ARROW_LEFT, HORIZONTAL_ALIGNMENT_CENTER, word)
		return
	var room: float = ARROW_RIGHT - ARROW_LEFT - 52.0
	var gap: float = room / steps
	for i: int in steps:
		var at := Vector2(ARROW_LEFT + 26.0 + gap * (i + 0.5), y)
		var lit: bool = i < int(value["lit"])
		# La última que se prendió da un saltito.
		var reach: float = 9.0 + (kick * 0.6 if lit and i == int(value["lit"]) - 1 else 0.0)
		_draw_pip(at, reach, gap, (PIP_ON.lerp(PICKED, _glow[row]) if lit else PIP_OFF), arrive * (1.0 if lit else 0.85))
	_draw_text(font, Vector2(NUMBER_X, base), value["text"], 90.0, HORIZONTAL_ALIGNMENT_LEFT, Color(ink, arrive))


## Gema en rombo; con pocos pasos son más anchas.
func _draw_pip(at: Vector2, reach: float, gap: float, color: Color, alpha: float) -> void:
	var wide: float = clampf(gap * 0.5 - 3.0, 6.0, 24.0) * reach / 9.0
	var edge: float = minf(wide, 8.0)
	var shape := func(grow: float) -> PackedVector2Array:
		var w: float = wide + grow
		var h: float = reach + grow
		return PackedVector2Array([at + Vector2(-w, 0), at + Vector2(-w + edge, -h), at + Vector2(w - edge, -h),
				at + Vector2(w, 0), at + Vector2(w - edge, h), at + Vector2(-w + edge, h)])
	draw_colored_polygon(shape.call(3.0), Color(OUTLINE, OUTLINE.a * alpha))
	draw_colored_polygon(shape.call(0.0), Color(color, alpha))
	draw_colored_polygon(PackedVector2Array([at + Vector2(-wide, 0), at + Vector2(-wide + edge, -reach),
			at + Vector2(wide - edge, -reach), at + Vector2(wide, 0)]), Color(color.lightened(0.25), alpha * 0.7))


func _draw_text(font: Font, at: Vector2, text: String, width: float, align: HorizontalAlignment, color: Color) -> void:
	draw_string_outline(font, at, text, align, width, VALUE_SIZE, 8, Color(OUTLINE, OUTLINE.a * color.a))
	draw_string(font, at, text, align, width, VALUE_SIZE, color)
