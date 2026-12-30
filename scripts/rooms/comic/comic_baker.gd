class_name ComicBaker
## Pasa al estilo cómic lo que el juego arma con cajas, cilindros y bolas (cercos, casas, empalizadas,
## puentes, huesos): cada pieza se talla en caras planas, en el mismo lugar y con el mismo tamaño, y
## todas quedan en una sola malla. No cambia colisiones: solo mira lo que se dibuja (2026-12-30).

## Más finito que esto, una caja o un palo no lleva mellas.
const CHIP_FROM := 0.22

## Color de lo que usa el material de roca del juego, que no tiene un color solo.
static var stone_color := Color(0.62, 0.62, 0.57)


## ¿Se puede tallar? Lo transparente, lo que brilla y los modelos importados, no.
static func can_bake(mesh: GeometryInstance3D) -> bool:
	var instance := mesh as MeshInstance3D
	if instance == null or not instance.mesh is PrimitiveMesh or not instance.visible:
		return false
	var material: Material = material_of(instance)
	if material is StandardMaterial3D:
		var standard := material as StandardMaterial3D
		return standard.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not standard.emission_enabled
	return material != null and material.resource_path.ends_with("rock_material.tres")


static func material_of(instance: MeshInstance3D) -> Material:
	if instance.material_override != null:
		return instance.material_override
	var primitive := instance.mesh as PrimitiveMesh
	return primitive.material if primitive != null else null


static func color_of(material: Material) -> Color:
	var standard := material as StandardMaterial3D
	if standard == null:
		return stone_color
	var texture := standard.albedo_texture as NoiseTexture2D
	if texture != null and texture.color_ramp != null:
		# Los materiales de Deco van entre un tono oscuro y uno claro del mismo color.
		var ramp: Gradient = texture.color_ramp
		return ramp.get_color(0).lerp(ramp.get_color(ramp.get_point_count() - 1), 0.55)
	return standard.albedo_color


static func painted_builder() -> ComicMeshes.Builder:
	var builder := ComicMeshes.Builder.new()
	builder.painted = true
	return builder


## Agrega la pieza a `builder`. `at` es dónde va, en las coordenadas de la malla nueva, y `height` el
## alto de todo el conjunto (para oscurecer el pie).
static func add(builder: ComicMeshes.Builder, instance: MeshInstance3D, at: Transform3D, height: float,
		rng: RandomNumberGenerator) -> void:
	builder.tint = color_of(material_of(instance))
	var shape: Mesh = instance.mesh
	if shape is BoxMesh:
		_add_box(builder, (shape as BoxMesh).size, at, height, rng)
	elif shape is CylinderMesh:
		var cylinder := shape as CylinderMesh
		_add_frustum(builder, cylinder.bottom_radius, cylinder.top_radius, cylinder.height, at, height, rng)
	elif shape is SphereMesh:
		var sphere := shape as SphereMesh
		_add_ball(builder, sphere.radius, sphere.height * (1.0 if sphere.is_hemisphere else 0.5),
				sphere.is_hemisphere, at, height, rng)
	else:
		_add_triangles(builder, shape, at, height, rng)


static func _add_box(builder: ComicMeshes.Builder, size: Vector3, at: Transform3D, height: float,
		rng: RandomNumberGenerator) -> void:
	size *= at.basis.get_scale()
	var place := Transform3D(at.basis.orthonormalized(), at.origin)
	if minf(size.x, minf(size.y, size.z)) >= CHIP_FROM and size.y < 6.0:
		builder.solid(ComicMeshes._block_planes(size, rng), place.translated_local(Vector3.DOWN * size.y * 0.5), height, rng)
		return
	var h: Vector3 = size * 0.5
	var tone: float = rng.randf()
	for axis: int in 3:
		var u := Vector3.ZERO
		var v := Vector3.ZERO
		var n := Vector3.ZERO
		n[axis] = 1.0
		u[(axis + 1) % 3] = h[(axis + 1) % 3]
		v[(axis + 2) % 3] = h[(axis + 2) % 3]
		for s: float in [-1.0, 1.0]:
			var normal: Vector3 = place.basis * (n * s)
			# Lo que mira al piso no se ve nunca.
			if normal.y < -0.9:
				continue
			var c: Vector3 = n * s * h[axis]
			builder.face(PackedVector3Array([place * (c - u - v), place * (c + u - v), place * (c + u + v), place * (c - u + v)]),
					normal, clampf(tone + rng.randf_range(-0.15, 0.15), 0.0, 1.0), height)


static func _add_frustum(builder: ComicMeshes.Builder, bottom: float, top: float, length: float, at: Transform3D,
		height: float, rng: RandomNumberGenerator) -> void:
	var widest: float = maxf(bottom, top) * at.basis.x.length()
	# Discos chatos (ruedas, tapas) más redondos; los palitos, de cinco caras.
	var sides: int = 5 if widest < 0.1 else (12 if length * at.basis.y.length() < widest else 7)
	var rough: float = 0.09 if widest > 0.12 and sides == 7 else 0.02
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	var turn: float = rng.randf() * TAU
	for i: int in sides:
		var a: float = turn + TAU * i / sides
		var out := Vector3(cos(a), 0, sin(a)) * rng.randf_range(1.0 - rough, 1.0 + rough)
		low.append(at * (out * bottom + Vector3.DOWN * length * 0.5))
		high.append(at * (out * top + Vector3.UP * length * 0.5))
	for i: int in sides:
		var j: int = (i + 1) % sides
		_outward(builder, PackedVector3Array([low[i], low[j], high[j], high[i]]), at.origin, height, rng)
	var up: Vector3 = at.basis.y.normalized()
	if top > 0.01 and up.y > -0.9:
		builder.face(high, up, rng.randf_range(0.6, 1.0), height)
	if bottom > 0.01 and up.y < 0.9:
		builder.face(low, -up, rng.randf_range(0.6, 1.0), height)


## Bola facetada (`up` = medio alto, o el alto entero si es media bola).
static func _add_ball(builder: ComicMeshes.Builder, radius: float, up: float, half: bool, at: Transform3D,
		height: float, rng: RandomNumberGenerator) -> void:
	var widest: float = radius * at.basis.x.length()
	var sides: int = 6 if widest < 0.3 else (8 if widest < 1.2 else 20)
	var steps: int = 3 if widest < 0.3 else (5 if widest < 1.2 else 9)
	var rings: Array[PackedVector3Array] = []
	var from: float = 0.0 if half else -PI * 0.5
	for k: int in steps + 1:
		var lat: float = lerpf(from, PI * 0.5, float(k) / steps)
		var ring := PackedVector3Array()
		for i: int in sides:
			var a: float = TAU * (i + 0.5 * (k % 2)) / sides
			var rough: float = rng.randf_range(0.94, 1.05)
			ring.append(at * (Vector3(cos(a) * cos(lat) * radius, sin(lat) * up, sin(a) * cos(lat) * radius) * rough))
		if absf(cos(lat)) < 0.01:
			for i: int in sides:
				ring[i] = at * Vector3(0, sin(lat) * up, 0)
		rings.append(ring)
	for k: int in steps:
		for i: int in sides:
			# Cada anillo va corrido medio lado: dos triángulos por tramo.
			var j: int = (i + 1) % sides
			var a: Vector3 = rings[k][i]
			var b: Vector3 = rings[k][j]
			var c: Vector3 = rings[k + 1][i]
			var d: Vector3 = rings[k + 1][j]
			var first: Array = [a, b, c] if k % 2 == 0 else [a, d, c]
			var second: Array = [b, d, c] if k % 2 == 0 else [a, b, d]
			_outward(builder, PackedVector3Array(first), at.origin, height, rng)
			_outward(builder, PackedVector3Array(second), at.origin, height, rng)


## Lo que no es caja, cilindro ni bola (prismas, cápsulas, aros): sus triángulos, tal cual.
static func _add_triangles(builder: ComicMeshes.Builder, shape: Mesh, at: Transform3D, height: float,
		rng: RandomNumberGenerator) -> void:
	var faces: PackedVector3Array = shape.get_faces()
	var tone: float = rng.randf()
	for i: int in range(0, faces.size(), 3):
		var a: Vector3 = at * faces[i]
		var b: Vector3 = at * faces[i + 1]
		var c: Vector3 = at * faces[i + 2]
		# Godot arma las caras en sentido horario.
		var normal: Vector3 = (c - a).cross(b - a).normalized()
		if normal == Vector3.ZERO:
			continue
		for vertex: Vector3 in [a, b, c]:
			var high: float = clampf(vertex.y / maxf(height, 0.01), 0.0, 1.0)
			builder.vertices.append(vertex)
			builder.normals.append(normal)
			builder.uvs.append(Vector2(1.0, high))
			builder.colors.append(Color(builder.tint.r, builder.tint.g, builder.tint.b, tone))


static func _outward(builder: ComicMeshes.Builder, points: PackedVector3Array, inside: Vector3, height: float,
		rng: RandomNumberGenerator) -> void:
	var first: int = builder.uvs.size()
	var normal: Vector3 = (points[1] - points[0]).cross(points[points.size() - 1] - points[0])
	if normal.length_squared() < 0.0000001:
		normal = (points[2] - points[1]).cross(points[0] - points[1])
		if normal.length_squared() < 0.0000001:
			return
	normal = normal.normalized()
	if normal.dot(points[0] + points[1] - inside * 2.0) < 0.0:
		normal = -normal
	builder.face(points, normal, rng.randf(), height)
	# Sin filo claro: en lo redondeado (raíces, huesos, troncos) marcaba cada junta.
	for i: int in range(first, builder.uvs.size()):
		builder.uvs[i].x = 1.0
