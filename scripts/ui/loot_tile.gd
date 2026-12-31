class_name LootTile
extends Control
## Una cosa que juntaste, dibujada para reconocerla de un vistazo (2026-12-31):
##   la forma dice qué es (cuadrado = objeto, rombo = reliquia, círculo = mejora de tu personaje),
##   el borde dice la rareza, el dibujo dice qué hace, y las gemitas de abajo, el nivel.

signal hovered

## ICON: solo el ícono. TILE: con el nombre abajo.
enum Look { ICON, TILE }

const PICKED := WordMenu.PICKED
const OUTLINE := Color(0.05, 0.03, 0.015, 0.95)
const UPGRADE_RIM := Color(0.93, 0.7, 0.4)

var entry: Dictionary = {}
var look: Look = Look.ICON
var icon_side: float = 64.0
var name_size: int = 21
## El dibujo de la habilidad (mejoras). Sin dibujo, usa el símbolo.
var art: Texture2D
var selected: bool = false:
	set(value):
		if value and not selected:
			_picked_for = 0.0
		selected = value
## Espera su turno para entrar.
var delay: float = 0.0
var _age: float = 0.0
var _glow: float = 0.0
var _picked_for: float = 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_entered.connect(func() -> void: hovered.emit())


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_age += delta
	_picked_for += delta
	_glow = move_toward(_glow, 1.0 if selected else 0.0, delta / 0.12)
	queue_redraw()


func is_cursed() -> bool:
	return String(entry["tag"]).contains("maldita")


func _draw() -> void:
	var t: float = clampf((_age - delay) / 0.26, 0.0, 1.0)
	if t <= 0.0:
		return
	# Entra creciendo, pasándose apenas.
	var grow: float = 1.0 + 2.2 * pow(t - 1.0, 3.0) + 1.2 * pow(t - 1.0, 2.0)
	modulate.a = minf(t * 2.0, 1.0)
	var half: float = icon_side * 0.5
	var center: Vector2 = size * 0.5 if look == Look.ICON else Vector2(size.x * 0.5, half + 8.0)
	var hop: float = sin(clampf(_picked_for / 0.22, 0.0, 1.0) * PI) * 7.0 if selected else 0.0
	draw_set_transform(center - Vector2(0, hop), 0.0, Vector2.ONE * grow * (1.0 + 0.1 * _glow))
	_draw_icon(half)
	draw_set_transform(Vector2.ZERO)
	_draw_words(half)


# --- Ícono (alrededor del 0,0) ---

func _draw_icon(half: float) -> void:
	var kind: StringName = entry["kind"]
	var rim: Color = UPGRADE_RIM if kind == &"upgrade" else entry["color"]
	var shape: PackedVector2Array = _shape(kind, half)
	if _glow > 0.0:
		for i: int in 3:
			draw_colored_polygon(_shape(kind, half + 5.0 + i * 5.0), Color(PICKED, 0.13 * _glow))
	draw_colored_polygon(_shape(kind, half + 3.0), OUTLINE)
	# Más claro arriba que abajo, con el tono de la rareza.
	var top: Color = rim.darkened(0.5)
	var low: Color = rim.darkened(0.82)
	var fill := PackedColorArray()
	for point: Vector2 in shape:
		fill.append(top.lerp(low, clampf(point.y / half * 0.5 + 0.5, 0.0, 1.0)))
	draw_polygon(shape, fill)
	if art != null:
		var uvs := PackedVector2Array()
		for point: Vector2 in shape:
			uvs.append(point / half * 0.46 + Vector2(0.5, 0.5))
		draw_colored_polygon(shape, Color.WHITE, uvs, art)
	else:
		var key: String = entry["symbol"]
		var side: float = half * (1.0 if kind == &"relic" else 1.2)
		var area := Rect2(-Vector2.ONE * side * 0.5, Vector2.ONE * side)
		var symbol: Texture2D = LootSymbols.texture(key)
		draw_texture_rect(symbol, Rect2(area.position + Vector2(0, 2.5), area.size), false, Color(0, 0, 0, 0.6))
		draw_texture_rect(symbol, area, false, Color(1.0, 0.36, 0.3) if is_cursed() else LootSymbols.COLORS[key])
	var line: PackedVector2Array = shape.duplicate()
	line.append(shape[0])
	draw_polyline(line, rim.lerp(PICKED, _glow), maxf(half * 0.085, 2.5), true)
	_draw_pips(half)


func _shape(kind: StringName, half: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	if kind == &"relic":
		var reach: float = half * 1.12
		return PackedVector2Array([Vector2(0, -reach), Vector2(reach, 0), Vector2(0, reach), Vector2(-reach, 0)])
	if kind == &"upgrade":
		for i: int in 40:
			points.append(Vector2.from_angle(TAU * i / 40.0) * half)
		return points
	var side: float = half * 0.92
	var bend: float = half * 0.26
	for corner: int in 4:
		var middle: Vector2 = Vector2(side - bend, side - bend).rotated(PI * 0.5 * corner)
		for i: int in 7:
			points.append(middle + Vector2.from_angle(PI * 0.5 * (corner + i / 6.0)) * bend)
	return points


## Una gemita por nivel; las que faltan, apagadas.
func _draw_pips(half: float) -> void:
	var count: int = entry["max_level"]
	if count <= 1:
		return
	var reach: float = clampf(half * 0.15, 4.5, 7.0)
	var gap: float = reach * 2.35
	for i: int in count:
		var at := Vector2((i - (count - 1) * 0.5) * gap, half * 0.98)
		for ring: Array in [[reach + 2.5, OUTLINE], [reach, PICKED if i < entry["level"] else Color(0.3, 0.26, 0.21)]]:
			var r: float = ring[0]
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), ring[1])


# --- Letras ---

func _draw_words(half: float) -> void:
	if look == Look.ICON:
		return
	var color: Color = (UPGRADE_RIM if entry["kind"] == &"upgrade" else entry["color"] as Color).lightened(0.25).lerp(PICKED, _glow)
	var font: Font = UiSkin.font("number")
	_paragraph(font, Vector2(0, half * 2.0 + 20.0), entry["name"], size.x, name_size, 2, color)


func _paragraph(font: Font, at: Vector2, text: String, width: float, letter: int, lines: int, color: Color) -> void:
	var paragraph := TextParagraph.new()
	paragraph.width = width
	paragraph.max_lines_visible = lines
	paragraph.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	paragraph.add_string(text, font, letter)
	# De a un renglón: el contorno no respeta max_lines_visible y dejaba una sombra de lo que no entra.
	for i: int in mini(lines, paragraph.get_line_count()):
		var spare: float = maxf(width - paragraph.get_line_width(i), 0.0)
		var from := at + Vector2(spare * 0.5, 0.0)
		paragraph.draw_line_outline(get_canvas_item(), from, i, 5, OUTLINE)
		paragraph.draw_line(get_canvas_item(), from, i, color)
		at.y += paragraph.get_line_size(i).y
