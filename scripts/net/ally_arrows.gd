class_name AllyArrows
extends Control
## Online cada uno tiene su cámara: cuando un amigo queda fuera de la pantalla, una flecha de su color
## en el borde muestra para dónde está. Si se cayó, late y lo dice.

const MARGIN := Vector2(70.0, 90.0)
## Abajo está el HUD: ahí las flechas van más arriba.
const BOTTOM := 320.0
const SIZE := 20.0

var _time: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta
	visible = Net.online and Net.in_game
	if visible:
		queue_redraw()


func _draw() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var me: PlayerCharacter = Net.players.mine()
	if camera == null or me == null or Net.room.changing or get_tree().paused:
		return
	var inside := Rect2(MARGIN, size - MARGIN - Vector2(MARGIN.x, BOTTOM))
	for index: int in Net.members:
		var ally: PlayerCharacter = Net.players.find(index) if index != Net.my_index else null
		if ally == null or ally.is_out():
			continue
		var at: Vector3 = ally.global_position + Vector3.UP
		if not camera.is_position_behind(at) and Rect2(Vector2.ZERO, size).grow(-20.0).has_point(camera.unproject_position(at)):
			continue
		var way := Vector2(at.x - me.global_position.x, at.z - me.global_position.z).normalized()
		_arrow(border_point(inside, way), way, ally.slot, ally.is_downed())


## Dónde corta el borde de `area` una línea que sale del centro para ese lado.
static func border_point(area: Rect2, way: Vector2) -> Vector2:
	var half: Vector2 = area.size * 0.5
	var reach: float = minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001))
	return area.get_center() + way * reach


func _arrow(at: Vector2, way: Vector2, slot: PlayerSlot, is_down: bool) -> void:
	var grow: float = 1.0 + (0.25 * absf(sin(_time * 5.0)) if is_down else 0.0)
	var side: Vector2 = way.orthogonal()
	var tip: Vector2 = at + way * SIZE * 1.5 * grow
	var points := PackedVector2Array([tip, at + side * SIZE * grow, at + way * SIZE * 0.3, at - side * SIZE * grow])
	draw_colored_polygon(points, slot.color)
	points.append(tip)
	draw_polyline(points, Color(0, 0, 0, 0.85), 4.0, true)
	var font: Font = UiSkin.font("title")
	var text: String = slot.label + (" ¡caído!" if is_down else "")
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	var where: Vector2 = at - way * 34.0 + Vector2(-width * 0.5, 8.0)
	where.x = clampf(where.x, 12.0, size.x - width - 12.0)
	draw_string_outline(font, where, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 8, Color(0, 0, 0, 0.9))
	draw_string(font, where, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, slot.color.lightened(0.35))
