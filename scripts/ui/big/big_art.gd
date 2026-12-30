class_name BigArt
extends Control
## El dibujo de una tarjeta o de un botón: la ilustración si hay, o un rombo tallado del color de la
## rareza con dos letras mientras no haya arte.
## Las ilustraciones nunca se agrandan más allá de sus píxeles (pedido del grupo, 2026-12-30: "se tienen
## que ver en Full HD, si no, no pongas imágenes"): en una pantalla más grande quedan más chicas, no borrosas.

var texture: Texture2D
var color: Color = Color(0.5, 0.5, 0.55)
var letters: String = ""
var _time: float = randf() * 6.0


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if texture == null and is_visible_in_tree():
		_time += delta
		queue_redraw()


## Cuánto puede medir `shown` (en unidades de la interfaz) sin que el dibujo se vea agrandado.
static func sharp_side(shown: float, pixels: float, screen_scale: float) -> float:
	return minf(shown, pixels / maxf(screen_scale, 0.01))


func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	draw_rect(area, Color(0.035, 0.03, 0.028))
	if texture != null:
		var pixels: Vector2 = texture.get_size() * 0.94
		var side: float = minf(pixels.x, pixels.y)
		var shown: float = sharp_side(minf(size.x, size.y), side, get_viewport().get_final_transform().get_scale().x)
		var source := Rect2((texture.get_size() - Vector2(side, side)) * 0.5, Vector2(side, side))
		draw_texture_rect_region(texture, Rect2((size - Vector2(shown, shown)) * 0.5, Vector2(shown, shown)), source)
	else:
		_draw_gem()
	draw_rect(area, Color(0, 0, 0, 0.85), false, 6.0)
	draw_rect(area.grow(-2.0), Color(color, 0.9), false, 2.0)


func _draw_gem() -> void:
	var center: Vector2 = size * 0.5 + Vector2(0, sin(_time * 1.8) * size.y * 0.018)
	var reach: float = minf(size.x, size.y) * 0.42
	for i: int in 3:
		draw_circle(center, reach * (1.35 - i * 0.25), Color(color, 0.05 + 0.015 * sin(_time * 1.8)), true, -1.0, true)
	var tips: Array[Vector2] = [Vector2(0, -reach), Vector2(reach * 0.8, 0), Vector2(0, reach), Vector2(-reach * 0.8, 0)]
	var shades: Array[float] = [0.18, -0.12, -0.35, 0.02]
	for i: int in 4:
		# Un brillo que va pasando de cara en cara.
		var glint: float = pow(maxf(sin(_time * 1.4 - i * PI * 0.5), 0.0), 6.0) * 0.22
		var shade: Color = color.lightened(shades[i]) if shades[i] > 0.0 else color.darkened(-shades[i])
		draw_colored_polygon([center, center + tips[i], center + tips[(i + 1) % 4]], shade.lightened(glint))
	draw_polyline(PackedVector2Array([center + tips[0], center + tips[1], center + tips[2], center + tips[3], center + tips[0]]),
			Color(0, 0, 0, 0.8), 3.0, true)
	var font: Font = UiSkin.font("title")
	var font_size: int = maxi(roundi(reach * 0.58), 8)
	var at := Vector2(0, center.y + font_size * 0.36)
	draw_string_outline(font, at, letters, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, 8, Color(0, 0, 0, 0.85))
	draw_string(font, at, letters, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Color.WHITE)
