class_name RoomGround
## Tierra firme (2026-12-31, reportado por el grupo: vasijas en el aire y el Agucci tenebroso parado en el
## medio del vacío). Todo lo que aparece en una sala pasa por acá: si el lugar cae en el vacío o en el agua
## honda, o adentro de una roca, se corre al lugar libre más cercano.
##
## Las cuentas salen de la forma de la sala, sin azar: online, todas las compus llegan al mismo lugar.

## Hasta dónde se puede poner algo, contando desde el medio de la sala.
const HALF := Vector2(21.5, 13.0)
const RING := 0.75
const RINGS := 26
const SPOKES := 16
const OBSTACLES := 1 | 512


## ¿Está sobre el vacío o el agua honda, o a menos de `margin` del borde? (Los puentes son firmes.)
static func over_hazard(tree: SceneTree, point: Vector3, margin: float = 0.5) -> bool:
	for node: Node in tree.get_nodes_in_group(RoomNav.GROUP):
		var zone := node as RoomZone
		if zone != null and not zone.is_queued_for_deletion() and zone.is_hazard_near(point, margin):
			return true
	return false


## El lugar firme más cercano a `point`. `avoid`: cosas de las que hay que separarse `gap` metros.
## `radius` > 0 mira además que no haya una roca o pared (eso necesita que la sala ya esté armada).
static func nearest(from: Node3D, point: Vector3, margin: float = 0.5, radius: float = 0.0,
		avoid: Array[Vector3] = [], gap: float = 1.5) -> Vector3:
	if not from.is_inside_tree() or _is_good(from, point, margin, radius, avoid, gap):
		return point
	for ring: int in range(1, RINGS + 1):
		for spoke: int in SPOKES:
			var angle: float = TAU * spoke / SPOKES
			var spot: Vector3 = point + Vector3(cos(angle), 0.0, sin(angle)) * RING * ring
			if absf(spot.x) <= HALF.x and absf(spot.z) <= HALF.y and _is_good(from, spot, margin, radius, avoid, gap):
				return spot
	return point


static func _is_good(from: Node3D, point: Vector3, margin: float, radius: float, avoid: Array[Vector3],
		gap: float) -> bool:
	if over_hazard(from.get_tree(), point, margin):
		return false
	for other: Vector3 in avoid:
		if Vector2(point.x - other.x, point.z - other.z).length() < gap:
			return false
	return radius <= 0.0 or not _hits_something(from, point, radius)


static func _hits_something(from: Node3D, point: Vector3, radius: float) -> bool:
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, Vector3(point.x, radius + 0.15, point.z))
	query.collision_mask = OBSTACLES
	return not from.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()
