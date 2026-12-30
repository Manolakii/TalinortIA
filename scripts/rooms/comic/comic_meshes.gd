class_name ComicMeshes
## Mallas del estilo cómic (2026-12-29): piedras y bloques de caras planas, troncos,
## copas de hojas y matas de pasto. Todo se arma por código y con semilla, sin assets nuevos.
## Convención para comic_rock.gdshader: UV.x = distancia al filo (m), COLOR.r = tono de la cara,
## COLOR.g = altura relativa.


## Junta caras planas de muchas piezas en una sola malla (una sola llamada de dibujo).
class Builder:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	## Con color propio (comic_piece.gdshader): COLOR.rgb = `tint`, COLOR.a = tono, UV.y = altura.
	var painted: bool = false
	var tint := Color.WHITE

	func is_empty() -> bool:
		return vertices.is_empty()

	## Cara convexa: abanico desde el centro, para poder pintar el filo.
	func face(points: PackedVector3Array, normal: Vector3, tone: float, height: float) -> void:
		var center := Vector3.ZERO
		for p: Vector3 in points:
			center += p
		center /= points.size()
		for i: int in points.size():
			var a: Vector3 = points[i]
			var b: Vector3 = points[(i + 1) % points.size()]
			var edge: Vector3 = b - a
			if edge.length_squared() < 0.000001:
				continue
			# Godot dibuja las caras en sentido horario.
			if edge.cross(center - a).dot(normal) > 0.0:
				var swap: Vector3 = a
				a = b
				b = swap
			var inner: float = (center - a).cross(edge.normalized()).length()
			for v: Array in [[center, inner], [a, 0.0], [b, 0.0]]:
				var at: Vector3 = v[0]
				vertices.append(at)
				normals.append(normal)
				var high: float = clampf(at.y / maxf(height, 0.01), 0.0, 1.0)
				uvs.append(Vector2(v[1], high))
				colors.append(Color(tint.r, tint.g, tint.b, tone) if painted else Color(tone, high, 0.0))

	## Cuerpo convexo cortado por planos, movido a su lugar.
	func solid(planes: Array[Plane], at: Transform3D, height: float, rng: RandomNumberGenerator) -> void:
		var corners: PackedVector3Array = Geometry3D.compute_convex_mesh_points(planes)
		for plane: Plane in planes:
			var on_face := PackedVector3Array()
			for c: Vector3 in corners:
				if absf(plane.distance_to(c)) > 0.002:
					continue
				var repeated: bool = false
				for other: Vector3 in on_face:
					repeated = repeated or other.distance_squared_to(c) < 0.00001
				if not repeated:
					on_face.append(c)
			if on_face.size() < 3:
				continue
			var middle := Vector3.ZERO
			for c: Vector3 in on_face:
				middle += c
			middle /= on_face.size()
			var side: Vector3 = (on_face[0] - middle).normalized()
			var up: Vector3 = plane.normal.cross(side)
			var sorted: Array = Array(on_face)
			sorted.sort_custom(func(a: Vector3, b: Vector3) -> bool:
				return atan2((a - middle).dot(up), (a - middle).dot(side)) \
						< atan2((b - middle).dot(up), (b - middle).dot(side)))
			var placed := PackedVector3Array()
			for c: Vector3 in sorted:
				placed.append(at * c)
			face(placed, (at.basis * plane.normal).normalized(), rng.randf(), height)

	func commit() -> ArrayMesh:
		if vertices.is_empty():
			return ArrayMesh.new()  # un tramo de pared en el que no empieza ningún bloque
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = colors
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh


## Roca de caras marcadas: un elipsoide cortado por pocos planos, con una o dos piedras al pie.
static func rock(size: Vector3, rng: RandomNumberGenerator) -> ArrayMesh:
	var builder := Builder.new()
	builder.solid(_rock_planes(size, rng), Transform3D.IDENTITY, size.y, rng)
	for i: int in rng.randi_range(1, 2):
		var angle: float = rng.randf_range(0.15, 0.85) * PI + (PI if i == 1 else 0.0)
		var chip: Vector3 = size * rng.randf_range(0.28, 0.42)
		var at := Vector3(cos(angle) * size.x * 0.46, 0.0, sin(angle) * size.z * 0.46)
		builder.solid(_rock_planes(chip, rng, 3), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at), size.y, rng)
	return builder.commit()


static func _rock_planes(size: Vector3, rng: RandomNumberGenerator, cuts: int = 5) -> Array[Plane]:
	var planes: Array[Plane] = [Plane(Vector3.DOWN, 0.15)]
	var half := Vector3(size.x * 0.5, size.y, size.z * 0.5)
	# Tapa inclinada, hombros y costados: tres anillos de cortes, corridos entre sí.
	var directions: Array[Vector3] = [Vector3(rng.randf_range(-0.3, 0.3), 1.0, rng.randf_range(-0.15, 0.35))]
	for ring: Array in [[cuts, 0.75], [cuts + 1, 0.12]]:
		var count: int = ring[0]
		var phase: float = rng.randf() * TAU
		for i: int in count:
			var a: float = phase + TAU * (i + rng.randf_range(-0.22, 0.22)) / count
			directions.append(Vector3(cos(a), float(ring[1]) * rng.randf_range(0.7, 1.3), sin(a)))
	for d: Vector3 in directions:
		var n: Vector3 = d.normalized()
		planes.append(Plane(n, (n * half).length() * rng.randf_range(0.8, 0.97)))
	return planes


## Pared de bloques tallados, centrada en x y apoyada en y = 0. Mismas medidas que la del juego.
## Viene en tramos de `section` metros, cortados por las juntas de los bloques, para poder
## transparentar uno solo.
## `course` es el alto de las hiladas. `broken`: muro en ruinas, sin remate y con piedras que faltan
## arriba (las colisiones no cambian).
static func block_wall(size: Vector3, section: float, rng: RandomNumberGenerator, course: float = 0.87,
		broken: bool = false) -> Array[ArrayMesh]:
	var builders: Array[Builder] = []
	for i: int in ceili(size.x / section):
		builders.append(Builder.new())
	var cap: float = 0.0 if broken else minf(0.38, size.y * 0.3)
	# Hiladas de unos 87 cm: la pared baja del sur tiene una y la del norte, tres.
	var rows: int = maxi(roundi((size.y - cap) / course), 1)
	var row_height: float = (size.y - cap) / rows
	for row: int in rows + (0 if broken else 1):
		var is_cap: bool = row == rows
		var h: float = cap if is_cap else row_height
		var x: float = -size.x * 0.5 - (rng.randf_range(0.3, 0.9))
		while x < size.x * 0.5:
			var w: float = rng.randf_range(1.5, 2.5) if is_cap else rng.randf_range(1.25, 2.5) * course
			if broken or size.x < 8.0:
				# En los muros cortos los bloques terminan justo en la punta.
				x = maxf(x, -size.x * 0.5)
				w = minf(w, size.x * 0.5 - x)
				if size.x * 0.5 - x - w < 0.35:
					w = size.x * 0.5 - x
			# A la hilada de arriba le falta alguna piedra; a un muro roto, varias.
			var missing: float = 0.12 if is_cap else 0.0
			if broken and row > 0:
				missing = [0.55, 0.2][rows - 1 - row] if rows - 1 - row < 2 else 0.0
			if not (missing > 0.0 and rng.randf() < missing):
				var depth: float = size.z * (1.16 if is_cap else rng.randf_range(0.94, 1.04))
				var block := Vector3(w - 0.05, h - 0.04, depth)
				var at := Vector3(x + w * 0.5, row * row_height, rng.randf_range(-0.04, 0.04))
				var turn := Basis(Vector3.UP, rng.randf_range(-0.025, 0.025))
				var index: int = clampi(int((at.x + size.x * 0.5) / section), 0, builders.size() - 1)
				builders[index].solid(_block_planes(block, rng), Transform3D(turn, at), size.y, rng)
			x += w
	var meshes: Array[ArrayMesh] = []
	for builder: Builder in builders:
		meshes.append(builder.commit())
	return meshes


static func _block_planes(size: Vector3, rng: RandomNumberGenerator) -> Array[Plane]:
	var planes: Array[Plane] = [
		Plane(Vector3.DOWN, 0.0),
		Plane(Vector3(rng.randf_range(-0.03, 0.03), 1, 0.04).normalized(), size.y),
		Plane(Vector3.RIGHT, size.x * 0.5), Plane(Vector3.LEFT, size.x * 0.5),
		Plane(Vector3(0, 0.05, 1).normalized(), size.z * 0.5), Plane(Vector3.FORWARD, size.z * 0.5),
	]
	# Esquinas melladas: cortes en diagonal en las puntas que ve la cámara.
	var half := Vector3(size.x * 0.5, size.y, size.z * 0.5)
	for sx: float in [-1.0, 1.0]:
		var n := Vector3(sx * rng.randf_range(0.5, 1.0), rng.randf_range(0.3, 1.0), rng.randf_range(0.4, 1.0)).normalized()
		var corner := Vector3(sx * half.x, half.y, half.z)
		planes.append(Plane(n, n.dot(corner) - rng.randf_range(0.04, 0.16)))
	# Filo de arriba, siempre un poco gastado.
	var top_edge := Vector3(0, 1, 1).normalized()
	planes.append(Plane(top_edge, top_edge.dot(half) - rng.randf_range(0.03, 0.08)))
	return planes


## Tronco facetado con raíces abiertas al pie.
static func trunk(size: Vector3, rng: RandomNumberGenerator) -> ArrayMesh:
	var builder := Builder.new()
	var r: float = size.x * 0.4
	var lean := Vector3(rng.randf_range(-0.25, 0.25), 0.0, rng.randf_range(-0.1, 0.2))
	_tube(builder, [Vector3.ZERO, lean * 0.3 + Vector3.UP * size.y * 0.35, lean + Vector3.UP * size.y],
			[r * 1.15, r * 0.8, r * 0.62], 7, size.y, rng)
	for i: int in 5:
		var angle: float = TAU * i / 5.0 + rng.randf_range(-0.25, 0.25)
		var out := Vector3(cos(angle), 0, sin(angle))
		_tube(builder, [out * r * 0.4 + Vector3.UP * size.y * 0.24, out * (r + 0.2) + Vector3.UP * 0.2,
				out * (r + rng.randf_range(0.65, 0.95)) + Vector3.DOWN * 0.06],
				[r * 0.5, r * 0.36, r * 0.1], 5, size.y, rng)
	return builder.commit()


## Tronco simple para los pinos: casi todo queda adentro de la copa.
static func post(height: float, radius: float, rng: RandomNumberGenerator) -> ArrayMesh:
	var builder := Builder.new()
	_tube(builder, [Vector3.DOWN * 0.1, Vector3.UP * height], [radius * 1.25, radius * 0.8], 6, height, rng)
	return builder.commit()


static func _tube(builder: Builder, points: Array, radii: Array, sides: int, height: float,
		rng: RandomNumberGenerator) -> void:
	var rings: Array[PackedVector3Array] = []
	for k: int in points.size():
		var before: Vector3 = points[maxi(k - 1, 0)]
		var after: Vector3 = points[mini(k + 1, points.size() - 1)]
		var forward: Vector3 = (after - before).normalized()
		var side: Vector3 = forward.cross(Vector3(0.13, 0.31, 0.94)).normalized()
		var up: Vector3 = side.cross(forward)
		var ring := PackedVector3Array()
		for i: int in sides:
			var a: float = TAU * i / sides
			ring.append(points[k] + (side * cos(a) + up * sin(a)) * float(radii[k]) * rng.randf_range(0.9, 1.1))
		rings.append(ring)
	for k: int in rings.size() - 1:
		for i: int in sides:
			var j: int = (i + 1) % sides
			var quad := PackedVector3Array([rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i]])
			var middle: Vector3 = (quad[0] + quad[1] + quad[2] + quad[3]) * 0.25
			var axis: Vector3 = (points[k] + points[k + 1]) * 0.5
			var normal: Vector3 = (quad[2] - quad[0]).cross(quad[3] - quad[1]).normalized()
			if normal.dot(middle - axis) < 0.0:
				normal = -normal
			builder.face(quad, normal, rng.randf(), height)


## Bolas que forman la copa: [centro, radio]. Mismo tamaño y lugar que la copa actual (Deco.tree).
static func crown_masses(size: Vector3, rng: RandomNumberGenerator) -> Array[Vector4]:
	var crown_y: float = size.y + size.x * 0.3
	var masses: Array[Vector4] = [Vector4(0, crown_y + 0.35, 0, size.x * 0.95)]
	for i: int in 6:
		var angle: float = TAU * i / 6.0 + rng.randf_range(-0.35, 0.35)
		var out: float = size.x * rng.randf_range(0.75, 1.05)
		masses.append(Vector4(cos(angle) * out, crown_y + rng.randf_range(-0.45, 0.2), sin(angle) * out,
				size.x * rng.randf_range(0.55, 0.75)))
	return masses


## Pisos de un pino como los de KayKit, de abajo para arriba: [altura de abajo, de arriba, radio],
## en partes del alto y del radio del pino entero.
const PINE_TIERS: Array[Array] = [[0.14, 0.6, 1.0], [0.38, 0.82, 0.78], [0.62, 1.0, 0.54]]


## Copa de pino en una sola malla: conos encimados, con hileras de hojas que cuelgan como tejas.
## Misma convención que crown(). `height` y `radius` son las medidas del pino entero.
static func pine(height: float, radius: float, rng: RandomNumberGenerator) -> ArrayMesh:
	var builder := LeafBuilder.new()
	# Hojas a la medida del árbol: en los chiquitos, las de los árboles grandes quedaban como escamas.
	var leaf: float = clampf(radius * 0.8, 0.4, 1.0)
	for tier: Array in PINE_TIERS:
		var low: float = height * float(tier[0])
		var high: float = height * float(tier[1])
		var wide: float = radius * float(tier[2]) * 0.86
		var slant := Vector2(wide, high - low)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = wide * 0.92
		cone.height = (high - low) * 0.94
		cone.radial_segments = 10
		cone.rings = 1
		builder.add_mesh(cone, Vector3(0, low + cone.height * 0.5, 0))
		var rows: int = maxi(roundi(slant.length() / (0.3 * leaf)), 3)
		for row: int in rows:
			var up: float = (row + 0.15) / rows
			var around: float = wide * (1.0 - up)
			var count: int = maxi(roundi(TAU * around / (0.23 * leaf)), 4)
			for i: int in count:
				var a: float = TAU * (i + 0.5 * (row % 2) + rng.randf_range(-0.25, 0.25)) / count
				var out := Vector3(cos(a), 0, sin(a))
				var n: Vector3 = (out * slant.y + Vector3.UP * slant.x).normalized()
				var down: Vector3 = (out * slant.x - Vector3.UP * slant.y).normalized()
				down = down.rotated(n, rng.randf_range(-0.35, 0.35))
				# Las de la hilera de abajo se abren más: el borde de cada piso queda en puntas.
				var open: float = rng.randf_range(0.1, 0.25) + (0.25 if row == 0 else 0.0)
				var at: Vector3 = out * around + Vector3.UP * lerpf(low, high, up)
				builder.leaf(at, n, (down + n * open).normalized(), leaf * rng.randf_range(0.9, 1.3), rng.randf())
	return builder.commit()


## Elipsoides que cubren la copa de un pino, para saber a quién tapa: [centro, radio, medio alto].
static func pine_volumes(height: float, radius: float) -> Array[Array]:
	var volumes: Array[Array] = []
	for tier: Array in PINE_TIERS:
		var low: float = height * float(tier[0])
		var high: float = height * float(tier[1])
		volumes.append([Vector3(0, lerpf(low, high, 0.35), 0), radius * float(tier[2]), (high - low) * 0.6])
	return volumes


## Junta bolas o conos con hojas sueltas en una sola malla.
class LeafBuilder:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	func add_mesh(shape: PrimitiveMesh, center: Vector3) -> void:
		var arrays: Array = shape.get_mesh_arrays()
		var first: int = vertices.size()
		for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			vertices.append(center + v)
			colors.append(Color.BLACK)
		normals.append_array(arrays[Mesh.ARRAY_NORMAL])
		for i: int in arrays[Mesh.ARRAY_INDEX]:
			indices.append(first + i)

	## Hoja en punta. `tip` es hacia dónde apunta y `normal` la de la copa en ese lugar.
	func leaf(at: Vector3, normal: Vector3, tip: Vector3, scale: float, tone: float) -> void:
		var side: Vector3 = tip.cross(normal).normalized()
		var lift: Vector3 = side.cross(tip)
		var first: int = vertices.size()
		vertices.append_array([at - tip * 0.16 * scale, at + (side * 0.15 + lift * 0.03 + tip * 0.02) * scale,
				at + (side * -0.15 + lift * 0.03 + tip * 0.02) * scale, at + tip * 0.32 * scale])
		for k: int in 4:
			normals.append(normal)
			colors.append(Color(tone, 0, 0))
		for k: int in [0, 2, 1, 1, 2, 3]:
			indices.append(first + k)

	func commit() -> ArrayMesh:
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh


## Copa entera en una sola malla: las bolas de adentro y las hojas pegadas a la superficie. La
## normal es la de la bola, así se ilumina por masas. COLOR.r = tono de cada hoja (0 en las bolas).
static func crown(masses: Array[Vector4], per_square_meter: float, rng: RandomNumberGenerator) -> ArrayMesh:
	var builder := LeafBuilder.new()
	for mass: Vector4 in masses:
		var center := Vector3(mass.x, mass.y, mass.z)
		var ball := SphereMesh.new()
		ball.radius = mass.w * 0.95
		ball.height = mass.w * 1.9 * 0.85
		ball.radial_segments = 16
		ball.rings = 8
		builder.add_mesh(ball, center)
		var count: int = int(4.0 * PI * mass.w * mass.w * per_square_meter)
		for i: int in count:
			# Reparto parejo sobre la esfera (espiral de Fibonacci), con un poco de azar.
			var y: float = 1.0 - 2.0 * (i + 0.5) / count
			var a: float = i * 2.39996 + rng.randf_range(-0.3, 0.3)
			var n := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			if n.y < -0.55:
				continue
			# La punta cuelga hacia afuera y abajo, como tejas.
			var down: Vector3 = (Vector3.DOWN - n * Vector3.DOWN.dot(n))
			if down.length_squared() < 0.02:
				down = Vector3(cos(a), 0, sin(a))
			down = down.normalized().rotated(n, rng.randf_range(-0.7, 0.7))
			var lift: Vector3 = (n + down * rng.randf_range(0.15, 0.5)).normalized()
			var tip: Vector3 = (down - lift * down.dot(lift)).normalized()
			builder.leaf(center + n * Vector3(1, 0.85, 1) * mass.w, n, tip, rng.randf_range(0.8, 1.25), rng.randf())
	return builder.commit()


## Columna del juego (un cilindro) en tambores de piedra apilados, un poco corridos. Apoyada en y = 0.
static func column(shape: CylinderMesh, rng: RandomNumberGenerator) -> ArrayMesh:
	var builder := Builder.new()
	var drums: int = maxi(roundi(shape.height / 0.95), 1)
	var h: float = shape.height / drums
	for k: int in drums:
		var r: float = lerpf(shape.bottom_radius, shape.top_radius, (k + 0.5) / drums) * rng.randf_range(0.95, 1.04)
		var planes: Array[Plane] = [Plane(Vector3.DOWN, 0.0),
				Plane(Vector3(rng.randf_range(-0.04, 0.04), 1, rng.randf_range(-0.04, 0.04)).normalized(), h - 0.05)]
		var phase: float = rng.randf() * TAU
		for i: int in 9:
			var a: float = phase + TAU * i / 9.0
			planes.append(Plane(Vector3(cos(a), 0, sin(a)), r * 0.97))
		for i: int in 2:
			var a: float = rng.randf() * TAU
			var n := Vector3(cos(a), rng.randf_range(0.6, 1.2), sin(a)).normalized()
			planes.append(Plane(n, n.dot(Vector3(cos(a) * r, h, sin(a) * r)) - rng.randf_range(0.08, 0.24)))
		var at := Vector3(rng.randf_range(-0.05, 0.05), k * h, rng.randf_range(-0.05, 0.05))
		builder.solid(planes, Transform3D(Basis.IDENTITY, at), shape.height, rng)
	return builder.commit()


## Tocón: tronco cortado con raíces. `size` = ancho y alto.
static func stump(size: Vector3, rng: RandomNumberGenerator) -> ArrayMesh:
	var builder := Builder.new()
	var r: float = size.x * 0.36
	_tube(builder, [Vector3.ZERO, Vector3.UP * size.y], [r * 1.15, r * 0.9], 7, size.y, rng)
	var top := PackedVector3Array()
	for i: int in 7:
		top.append(Vector3(cos(TAU * i / 7.0) * r * 0.95, size.y, sin(TAU * i / 7.0) * r * 0.95))
	builder.face(top, Vector3.UP, 1.0, size.y)
	for i: int in 4:
		var angle: float = TAU * i / 4.0 + rng.randf_range(-0.3, 0.3)
		var out := Vector3(cos(angle), 0, sin(angle))
		_tube(builder, [out * r * 0.6 + Vector3.UP * size.y * 0.35, out * (r + size.x * 0.2) + Vector3.DOWN * 0.04],
				[r * 0.42, r * 0.12], 5, size.y, rng)
	return builder.commit()


## Junta varias mallas en una (la sombra de una pared entera, que no va por tramos).
static func merge(meshes: Array[ArrayMesh]) -> ArrayMesh:
	var tool := SurfaceTool.new()
	for mesh: ArrayMesh in meshes:
		if mesh.get_surface_count() > 0:
			tool.append_from(mesh, 0, Transform3D.IDENTITY)
	return tool.commit()


## Las matas: [briznas, alto mínimo, alto máximo, medio ancho, cuánto se abre].
## abanico, pasto alto y finito, roseta bajita de hojas anchas, y brote chico. Después, los juncos de
## las orillas y el pasto alto que esconde enemigos.
const TUFTS: Array[Array] = [
	[6, 0.26, 0.42, 0.05, 0.65],
	[5, 0.45, 0.72, 0.035, 0.3],
	[8, 0.12, 0.2, 0.075, 1.6],
	[3, 0.14, 0.24, 0.045, 0.5],
	[7, 0.6, 1.15, 0.045, 0.22],
	[7, 0.85, 1.3, 0.075, 0.3],
]


static func tuft(kind: int, rng: RandomNumberGenerator) -> ArrayMesh:
	var shape: Array = TUFTS[kind]
	var blades: int = shape[0]
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for i: int in blades:
		var angle: float = TAU * i / blades + rng.randf_range(-0.45, 0.45)
		var out := Vector3(cos(angle), 0, sin(angle))
		var side := Vector3(-out.z, 0, out.x)
		var h: float = rng.randf_range(shape[1], shape[2])
		var half: float = float(shape[3]) * rng.randf_range(0.8, 1.2)
		var open: float = h * float(shape[4])
		var root: Vector3 = out * rng.randf_range(0.02, 0.09)
		var mid: Vector3 = root + out * open * 0.35 + Vector3.UP * h * 0.62
		var tip: Vector3 = root + out * open + Vector3.UP * h
		var first: int = vertices.size()
		vertices.append_array([root - side * half * 0.7, root + side * half * 0.7, mid - side * half, mid + side * half, tip])
		uvs.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 0.6), Vector2(1, 0.6), Vector2(0.5, 1)])
		for k: int in 5:
			normals.append(Vector3.UP)
		for k: int in [0, 2, 1, 1, 2, 3, 2, 4, 3]:
			indices.append(first + k)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Piedrita suelta, bien bajita para no esconder los pies de nadie.
static func pebble(rng: RandomNumberGenerator) -> ArrayMesh:
	var size := Vector3(rng.randf_range(0.26, 0.34), rng.randf_range(0.09, 0.13), rng.randf_range(0.2, 0.28))
	var builder := Builder.new()
	builder.solid(_rock_planes(size, rng, 3), Transform3D.IDENTITY, size.y, rng)
	return builder.commit()


## Flor de cinco pétalos con su tallo. UV.x = 1 en el centro, UV.y = 1 en el tallo.
static func flower() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var add := func(points: Array, uv: Vector2) -> void:
		for p: Vector3 in points:
			vertices.append(p)
			uvs.append(uv)
	var top := Vector3(0, 0.2, 0)
	add.call([Vector3(-0.012, 0, 0), Vector3(0.012, 0, 0), top], Vector2(0, 1))
	for i: int in 5:
		var a: float = TAU * i / 5.0
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x) * 0.045
		var middle: Vector3 = top + out * 0.07 + Vector3.UP * 0.02
		var tip: Vector3 = top + out * 0.115 + Vector3.UP * 0.01
		add.call([top, middle - side, middle + side], Vector2.ZERO)
		add.call([middle - side, tip, middle + side], Vector2.ZERO)
		var b: float = TAU * (i + 1) / 5.0
		var lift := Vector3.UP * 0.025
		add.call([top + lift, top + lift + out * 0.035, top + lift + Vector3(cos(b), 0, sin(b)) * 0.035], Vector2(1, 0))
	var normals := PackedVector3Array()
	for v: Vector3 in vertices:
		normals.append(Vector3.UP)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
