class_name SkyVoid
extends RoomZone
## El vacío alrededor de las plataformas (prototipo del Stage 2): todo lo que no es piso. La caída es la
## de siempre (RoomZone): 15% de la vida, volver al borde, y los enemigos que caen se pierden.

## Para que un enemigo no camine por el borde, se miran también estos puntos alrededor.
const FEELERS: Array[Vector2] = [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]

## Piso firme: plataformas, cubierta, puente y lanchas (x, z, ancho, largo, en el mundo).
var floors: Array[Rect2] = []
## Contenedores y kioscos: los enemigos los rodean.
var blocks: Array[Rect2] = []


func _init() -> void:
	kind = &"void"
	name = "SkyVoid"


## Se ve la ciudad: no hay agujero que dibujar.
func _build() -> void:
	pass


func contains(point: Vector3) -> bool:
	return not _on_floor(Vector2(point.x, point.z))


func covers(point: Vector3) -> bool:
	return contains(point)


func _on_floor(spot: Vector2) -> bool:
	for rect: Rect2 in floors:
		if rect.has_point(spot):
			return true
	return false


func _nav_blocked(point: Vector3) -> bool:
	var spot := Vector2(point.x, point.z)
	for rect: Rect2 in blocks:
		if rect.grow(RoomNav.MARGIN).has_point(spot):
			return true
	for feeler: Vector2 in FEELERS:
		if not _on_floor(spot + feeler * RoomNav.MARGIN):
			return true
	return false


## Prueba girando de a poco para los dos lados. Si no hay salida, va hacia el piso más cercano.
func avoid_direction(from: Vector3, dir: Vector3, prefer: float) -> Vector3:
	if not RoomNav.path_blocked(from, dir, _nav_blocked):
		return dir
	for degrees: float in [30.0, 60.0, 90.0, 120.0]:
		for side: float in [prefer, -prefer]:
			var turned: Vector3 = dir.rotated(Vector3.UP, deg_to_rad(degrees) * side)
			if not RoomNav.path_blocked(from, turned, _nav_blocked):
				return turned
	var back: Vector3 = respawn_point(from) - from
	back.y = 0.0
	return back.normalized() if back.length_squared() > 0.01 else dir


## El lugar firme más cercano, un poco adentro del borde.
func respawn_point(from: Vector3) -> Vector3:
	var spot := Vector2(from.x, from.z)
	var best: Vector2 = spot
	var nearest: float = INF
	for rect: Rect2 in floors:
		var inside: Rect2 = rect.grow(-minf(RESPAWN_MARGIN, minf(rect.size.x, rect.size.y) * 0.45))
		var candidate := spot.clamp(inside.position, inside.end)
		if candidate.distance_to(spot) < nearest:
			nearest = candidate.distance_to(spot)
			best = candidate
	return Vector3(best.x, 0.0, best.y)
