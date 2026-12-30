class_name BigArt
extends Control
## El dibujo de arriba de una tarjeta grande: la ilustración si hay, o un rombo del color de la
## rareza con dos letras mientras no haya arte.

var texture: Texture2D
var color: Color = Color(0.5, 0.5, 0.55)
var letters: String = ""


func _init() -> void:
	clip_contents = true


func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	draw_rect(area, Color(0.035, 0.03, 0.028))
	if texture != null:
		# Recortada para llenar el cuadro, sin deformarse.
		var full: Vector2 = texture.get_size() * 0.94
		var source: Vector2 = full if full.aspect() == size.aspect() else \
				(Vector2(full.x, full.x / size.aspect()) if full.aspect() < size.aspect() else Vector2(full.y * size.aspect(), full.y))
		draw_texture_rect_region(texture, area, Rect2((texture.get_size() - source) * 0.5, source))
	else:
		_draw_gem()
	draw_rect(area, Color(0, 0, 0, 0.85), false, 6.0)
	draw_rect(area.grow(-2.0), Color(color, 0.9), false, 2.0)


func _draw_gem() -> void:
	var center: Vector2 = size * 0.5
	var reach: float = minf(size.x, size.y) * 0.4
	for i: int in 4:
		draw_circle(center, reach * (1.5 - i * 0.22), Color(color, 0.05))
	var tips: Array[Vector2] = [Vector2(0, -reach), Vector2(reach * 0.8, 0), Vector2(0, reach), Vector2(-reach * 0.8, 0)]
	var shades: Array[float] = [0.18, -0.12, -0.35, 0.02]
	for i: int in 4:
		var shade: Color = color.lightened(shades[i]) if shades[i] > 0.0 else color.darkened(-shades[i])
		draw_colored_polygon([center, center + tips[i], center + tips[(i + 1) % 4]], shade)
	var outline := PackedVector2Array([center + tips[0], center + tips[1], center + tips[2], center + tips[3], center + tips[0]])
	draw_polyline(outline, Color(0, 0, 0, 0.8), 4.0, true)
	var font: Font = UiSkin.font("title")
	var font_size: int = roundi(reach * 0.55)
	var at := Vector2(0, center.y + font_size * 0.36)
	draw_string_outline(font, at, letters, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, 10, Color(0, 0, 0, 0.85))
	draw_string(font, at, letters, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Color.WHITE)
