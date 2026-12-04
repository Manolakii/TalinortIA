class_name RoomNav
## Navegación simple de los enemigos en las salas hechas a mano (2026-12-03, pedido del grupo):
## no se tiran solos al vacío, buscan el puente para cruzar el agua o un barranco y rodean las
## paredes en vez de quedarse empujando. No es un pathfinding completo: miran un poco hacia
## adelante y, si el camino choca con algo, corrigen la dirección.
## Los obstáculos (RoomZone de vacío o agua, RoomWall) están en el grupo GROUP y tienen
## avoid_direction(desde, dirección, lado_preferido) -> Vector3.

const GROUP := &"nav_obstacles"
## Distancias hacia adelante que se miran (metros).
const PROBES: Array[float] = [0.6, 1.3, 2.2]
## Cuánto se separan del borde (más o menos el radio del cuerpo).
const MARGIN := 0.55


## Corrige `dir` para no meterse en ningún obstáculo. `prefer` (+1 o -1) elige para qué lado
## rodear cuando da lo mismo (así no tiemblan frente a una pared).
static func adjust(body: Node3D, dir: Vector3, prefer: float) -> Vector3:
	if dir.length_squared() < 0.0001 or not body.is_inside_tree():
		return dir
	var out: Vector3 = dir
	# Primero las paredes y al final los agujeros: caerse es lo peor.
	var walls: Array[Node] = []
	var zones: Array[Node] = []
	for node: Node in body.get_tree().get_nodes_in_group(GROUP):
		if node is RoomZone:
			zones.append(node)
		else:
			walls.append(node)
	for node: Node in walls + zones:
		out = node.call(&"avoid_direction", body.global_position, out, prefer)
	return out


## ¿Choca el camino desde `from` hacia `dir`? `blocked` recibe un punto y dice si está tapado.
static func path_blocked(from: Vector3, dir: Vector3, blocked: Callable) -> bool:
	for distance: float in PROBES:
		if blocked.call(from + dir * distance):
			return true
	return false


## Rodea un círculo (un pozo o una laguna) por el costado.
static func around_circle(from: Vector3, dir: Vector3, center: Vector3, radius: float,
		prefer: float) -> Vector3:
	var radial := Vector3(from.x - center.x, 0.0, from.z - center.z)
	var distance: float = radial.length()
	radial = radial / distance if distance > 0.01 else -dir
	var tangent := Vector3(-radial.z, 0.0, radial.x)
	var along: float = tangent.dot(dir)
	if absf(along) < 0.3:
		along = prefer
	if along < 0.0:
		tangent = -tangent
	var push: float = clampf((radius + MARGIN + 0.8 - distance) / 0.8, 0.0, 1.5)
	return (tangent + radial * push).normalized()


## Rodea un rectángulo (en sus coordenadas: `half` es la mitad del tamaño, x y z): va hacia la
## esquina de la cara que tiene adelante que deja el camino más corto (así no cambia de idea y tiembla).
static func around_box(local_from: Vector2, local_dir: Vector2, half: Vector2, prefer: float) -> Vector2:
	var out_x: float = absf(local_from.x) - half.x
	var out_z: float = absf(local_from.y) - half.y
	var reach: Vector2 = half + Vector2.ONE * (MARGIN + 0.5)
	var normal: Vector2
	var gap: float
	var corner_a: Vector2
	var corner_b: Vector2
	if out_x > out_z:
		normal = Vector2(1.0 if local_from.x >= 0.0 else -1.0, 0.0)
		gap = out_x
		corner_a = Vector2(normal.x * reach.x, reach.y)
		corner_b = Vector2(normal.x * reach.x, -reach.y)
	else:
		normal = Vector2(0.0, 1.0 if local_from.y >= 0.0 else -1.0)
		gap = out_z
		corner_a = Vector2(reach.x, normal.y * reach.y)
		corner_b = Vector2(-reach.x, normal.y * reach.y)
	var goal: Vector2 = local_from + local_dir * 8.0
	var cost_a: float = local_from.distance_to(corner_a) + corner_a.distance_to(goal)
	var cost_b: float = local_from.distance_to(corner_b) + corner_b.distance_to(goal)
	var corner: Vector2
	if absf(cost_a - cost_b) < 0.3:
		corner = corner_a if prefer > 0.0 else corner_b
	else:
		corner = corner_a if cost_a < cost_b else corner_b
	var to_corner: Vector2 = corner - local_from
	if to_corner.length() < 0.6:
		# Llegó a la esquina: dobla y sigue pegado al costado de la pared.
		var outward := Vector2(signf(corner.x), 0.0) if normal.x == 0.0 else Vector2(0.0, signf(corner.y))
		return (-normal + outward * 0.4).normalized()
	var push: float = clampf((MARGIN + 0.3 - gap) / 0.5, 0.0, 1.5)
	return (to_corner.normalized() + normal * push).normalized()


## Para obstáculos con forma de caja (paredes, rocas): `half` es la mitad del ancho y del fondo.
static func avoid_box(node: Node3D, half: Vector2, from: Vector3, dir: Vector3, prefer: float) -> Vector3:
	var inverse: Transform3D = node.global_transform.affine_inverse()
	var blocked := func(point: Vector3) -> bool:
		var local: Vector3 = inverse * point
		return absf(local.x) <= half.x + MARGIN and absf(local.z) <= half.y + MARGIN
	if not path_blocked(from, dir, blocked):
		return dir
	var local_from: Vector3 = inverse * from
	var local_dir: Vector3 = inverse.basis * dir
	var slide: Vector2 = around_box(Vector2(local_from.x, local_from.z),
			Vector2(local_dir.x, local_dir.z), half, prefer)
	return (node.global_transform.basis * Vector3(slide.x, 0.0, slide.y)).normalized()
