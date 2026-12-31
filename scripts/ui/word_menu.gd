class_name WordMenu
extends Control
## Lista de opciones con letras grandes (pedido del grupo, 2026-12-31: como en los juegos de LEGO). Uno se
## desliza entre las opciones: la elegida se pone amarilla letra por letra, con un saltito, y queda
## moviéndose apenas. Al lado, dos gemas de bronce.
##
## No lee el teclado ni los joysticks: quien la usa llama a move() y choose(). El mouse sí anda solo.

## `by_mouse`: la eligieron con un clic (no se sabe qué jugador fue).
signal chosen(id: StringName, by_mouse: bool)
## Cambió la opción marcada.
signal moved

const IDLE := Color(0.93, 0.88, 0.78)
const PICKED := Color(1.0, 0.84, 0.16)
const PICKED_LOW := Color(1.0, 0.62, 0.1)
const GEM := Color(0.95, 0.6, 0.22)
const OUTLINE := Color(0.07, 0.04, 0.02, 0.95)
## Las letras se dibujan achicadas desde este tamaño: al agrandarse no pierden definición.
const DRAWN_SIZE := 64
const LETTER_DELAY := 0.022
const HOP_TIME := 0.2
const HOP := 13.0

@export var font_size: int = 44
@export var row_height: float = 72.0

var selected: int = 0
var _ids: Array[StringName] = []
var _texts: Array[String] = []
## Dónde empieza cada letra, por opción (al tamaño DRAWN_SIZE), y el ancho total al final.
var _starts: Array[PackedFloat32Array] = []
## Cuánto hace que se eligió la opción marcada, y cuánto de amarillo le queda a cada una (0 a 1).
var _time: float = 0.0
var _glow: Array[float] = []
var _entered: float = 0.0
var _gem: Texture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_gem = UiSkin.texture("gema")


## `entries`: [[id, texto], ...]. Empieza marcada la opción `first`.
func set_entries(entries: Array, first: int = 0) -> void:
	_ids.clear()
	_texts.clear()
	_starts.clear()
	_glow.clear()
	var font: Font = UiSkin.font("title")
	var widest: float = 0.0
	for entry: Array in entries:
		var text: String = entry[1]
		_ids.append(entry[0])
		_texts.append(text)
		_glow.append(0.0)
		var starts := PackedFloat32Array()
		for i: int in text.length() + 1:
			starts.append(font.get_string_size(text.left(i), HORIZONTAL_ALIGNMENT_LEFT, -1, DRAWN_SIZE).x)
		_starts.append(starts)
		widest = maxf(widest, starts[text.length()])
	selected = clampi(first, 0, maxi(_ids.size() - 1, 0))
	_time = 0.0
	_entered = 0.0
	custom_minimum_size = Vector2(widest * _scale() * 1.1 + 150.0, row_height * _ids.size())
	queue_redraw()


func selected_id() -> StringName:
	return _ids[selected] if not _ids.is_empty() else &""


func entry_ids() -> Array[StringName]:
	return _ids


func move(step: int) -> void:
	if _ids.size() > 1:
		_select(wrapi(selected + step, 0, _ids.size()))


func choose(by_mouse: bool = false) -> void:
	if _ids.is_empty():
		return
	Sound.play("ui_confirm", -6.0, 0.0)
	chosen.emit(_ids[selected], by_mouse)


func _select(index: int) -> void:
	if index == selected:
		return
	selected = index
	_time = 0.0
	Sound.play("ui_move", -6.0, 0.0)
	moved.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var over: int = _row_at((event as InputEventMouseMotion).position)
		if over >= 0:
			_select(over)
	elif event is InputEventMouseButton:
		var click := event as InputEventMouseButton
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			var row: int = _row_at(click.position)
			if row >= 0:
				_select(row)
				choose(true)


func _row_at(at: Vector2) -> int:
	var row: int = floori(at.y / row_height)
	return row if row >= 0 and row < _ids.size() else -1


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_entered += delta
	for i: int in _glow.size():
		_glow[i] = move_toward(_glow[i], 1.0 if i == selected else 0.0, delta / (0.1 if i == selected else 0.18))
	queue_redraw()


func _scale() -> float:
	return float(font_size) / DRAWN_SIZE


func _draw() -> void:
	for row: int in _texts.size():
		_draw_row(row)
	draw_set_transform(Vector2.ZERO)


## Entran de a una, desde abajo (0 = todavía no, 1 = en su lugar).
func _arrival(row: int) -> float:
	return 1.0 - pow(1.0 - clampf((_entered - row * 0.045) / 0.22, 0.0, 1.0), 3.0)


func _draw_row(row: int) -> void:
	var font: Font = UiSkin.font("title")
	var arrive: float = _arrival(row)
	var zoom: float = _scale() * (1.0 + 0.1 * _glow[row])
	var starts: PackedFloat32Array = _starts[row]
	var width: float = starts[starts.size() - 1] * zoom
	var middle := Vector2(size.x * 0.5, (row + 0.5) * row_height + (1.0 - arrive) * 26.0)
	var baseline: float = (font.get_ascent(DRAWN_SIZE) - font.get_descent(DRAWN_SIZE)) * 0.5 * zoom
	if _glow[row] > 0.0:
		_draw_band(middle, width, _glow[row] * arrive)
	_draw_word(row, middle.x - width * 0.5, middle.y + baseline, zoom, arrive)
	if _glow[row] > 0.0:
		_draw_gems(middle, width * 0.5 + 40.0, row, arrive)


## Las letras de una opción, desde `left`. Las de la elegida saltan de a una y quedan flotando apenas.
func _draw_word(row: int, left: float, baseline: float, zoom: float, arrive: float) -> void:
	var font: Font = UiSkin.font("title")
	var on: bool = row == selected
	var starts: PackedFloat32Array = _starts[row]
	for pass_index: int in 2:  # primero todos los contornos, así ninguno pisa a la letra de al lado
		for i: int in _texts[row].length():
			var age: float = _time - i * LETTER_DELAY if on else 0.0
			var lit: float = clampf(age / 0.07, 0.0, 1.0) if on else _glow[row]
			var lift: float = 0.0
			if on and age > 0.0:
				lift = sin(minf(age / HOP_TIME, 1.0) * PI) * HOP
				lift += sin(_time * 3.2 - i * 0.45) * 1.6 * clampf((age - HOP_TIME) * 3.0, 0.0, 1.0)
			var at := Vector2(left + starts[i] * zoom, baseline - lift)
			draw_set_transform(at, 0.0, Vector2.ONE * zoom)
			var letter: String = _texts[row][i]
			if pass_index == 0:
				draw_char_outline(font, Vector2(0, 5), letter, DRAWN_SIZE, 14, Color(OUTLINE, OUTLINE.a * 0.55 * arrive))
				draw_char_outline(font, Vector2.ZERO, letter, DRAWN_SIZE, 14, Color(OUTLINE, OUTLINE.a * arrive))
			else:
				draw_char(font, Vector2.ZERO, letter, DRAWN_SIZE, Color(IDLE.lerp(PICKED, lit), arrive))
	draw_set_transform(Vector2.ZERO)


## Las dos gemas de bronce, a `reach` del medio.
func _draw_gems(middle: Vector2, reach: float, row: int, arrive: float) -> void:
	if _gem == null:
		return
	var side: float = 30.0 * (0.6 + 0.4 * _glow[row]) + sin(_time * 4.0) * 1.5
	var off: float = reach + (1.0 - _glow[row]) * 26.0
	for s: float in [-1.0, 1.0]:
		draw_texture_rect(_gem, Rect2(middle + Vector2(s * off, 0) - Vector2.ONE * side * 0.5, Vector2.ONE * side),
				false, Color(GEM, _glow[row] * arrive))


## Una luz dorada atrás de la elegida, que se pierde hacia los costados.
func _draw_band(middle: Vector2, width: float, alpha: float) -> void:
	var half := Vector2(width * 0.5 + 120.0, row_height * 0.44)
	var core := Color(PICKED_LOW, 0.2 * alpha)
	var none := Color(PICKED_LOW, 0.0)
	for s: float in [-1.0, 1.0]:
		var edge := Vector2(s * half.x, 0.0)
		draw_polygon(PackedVector2Array([middle - Vector2(0, half.y), middle + edge - Vector2(0, half.y),
				middle + edge + Vector2(0, half.y), middle + Vector2(0, half.y)]), PackedColorArray([core, none, none, core]))
		for y: float in [-half.y, half.y]:
			var line := Color(PICKED, 0.75 * alpha)
			draw_polygon(PackedVector2Array([middle + Vector2(0, y - 1), middle + edge + Vector2(0, y - 1),
					middle + edge + Vector2(0, y + 1), middle + Vector2(0, y + 1)]),
					PackedColorArray([line, none, none, line]))
