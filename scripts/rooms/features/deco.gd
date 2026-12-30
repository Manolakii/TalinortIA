class_name Deco
## Piezas de decoración armadas por código para las salas hechas a mano (2026-12-09, pedido del
## grupo: que cada cosa se reconozca a la vista). Materiales con un poco de ruido (corteza, piedra,
## revoque) en vez de colores lisos, y formas compuestas: ladrillos, troncos, raíces, copas.
## Todo es placeholder hasta que lleguen los modelos de Blender, pero ya se lee qué es cada cosa.

static var _materials: Dictionary = {}


## Material con textura de ruido (sin costuras, proyectada en 3D) entre `color` oscurecido y aclarado.
static func material(color: Color, roughness: float = 0.9, contrast: float = 0.18, scale: float = 1.2) -> StandardMaterial3D:
	var key: String = "%s|%.2f|%.2f|%.2f" % [color.to_html(), roughness, contrast, scale]
	if _materials.has(key):
		return _materials[key]
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.035
	noise.fractal_octaves = 4
	var texture := NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.noise = noise
	var ramp := Gradient.new()
	ramp.set_color(0, color.darkened(contrast))
	ramp.set_color(1, color.lightened(contrast * 0.8))
	texture.color_ramp = ramp
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = texture
	mat.roughness = roughness
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * scale
	_materials[key] = mat
	return mat


static func box(parent: Node3D, size: Vector3, at: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	mesh.material_override = mat
	mesh.position = at
	mesh.rotation = rot
	parent.add_child(mesh)
	return mesh


static func cylinder(parent: Node3D, top: float, bottom: float, height: float, at: Vector3, mat: Material,
		rot: Vector3 = Vector3.ZERO, sides: int = 10) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = top
	shape.bottom_radius = bottom
	shape.height = height
	shape.radial_segments = sides
	shape.rings = 1
	mesh.mesh = shape
	mesh.material_override = mat
	mesh.position = at
	mesh.rotation = rot
	parent.add_child(mesh)
	return mesh


static func blob(parent: Node3D, radius: float, squash: float, at: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2.0 * squash
	shape.radial_segments = 14
	shape.rings = 7
	mesh.mesh = shape
	mesh.material_override = mat
	mesh.position = at
	parent.add_child(mesh)
	return mesh


## Un tramo entre dos puntos (para raíces torcidas y travesaños).
static func segment(parent: Node3D, from: Vector3, to: Vector3, r_from: float, r_to: float, mat: Material) -> MeshInstance3D:
	var mid: Vector3 = (from + to) * 0.5
	var length: float = from.distance_to(to)
	var mesh := cylinder(parent, r_to, r_from, length, mid, mat, Vector3.ZERO, 8)
	var up: Vector3 = (to - from).normalized()
	var side: Vector3 = up.cross(Vector3.FORWARD)
	if side.length_squared() < 0.001:
		side = up.cross(Vector3.RIGHT)
	side = side.normalized()
	mesh.basis = Basis(side, up, side.cross(up)).orthonormalized()
	return mesh


# --- Piezas ---

## Empalizada: troncos parados con punta, de alturas distintas, atados con dos travesaños atrás.
static func palisade(parent: Node3D, size: Vector3, rng: RandomNumberGenerator) -> void:
	var bark := material(Color(0.4, 0.27, 0.15), 0.95, 0.22, 1.6)
	var cut := material(Color(0.66, 0.5, 0.32), 0.9, 0.1)
	var along_x: bool = size.x >= size.z
	var length: float = size.x if along_x else size.z
	var count: int = maxi(int(length / 0.42), 1)
	for i: int in count:
		var t: float = -length * 0.5 + (i + 0.5) * length / count
		var h: float = size.y * rng.randf_range(0.82, 1.08)
		var r: float = rng.randf_range(0.17, 0.23)
		var base := Vector3(t, 0, rng.randf_range(-0.05, 0.05)) if along_x else Vector3(rng.randf_range(-0.05, 0.05), 0, t)
		var tilt := Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.05, 0.05))
		var log := Node3D.new()
		log.position = base
		log.rotation = tilt
		parent.add_child(log)
		cylinder(log, r, r * 1.05, h, Vector3(0, h * 0.5, 0), bark)
		cylinder(log, 0.0, r, r * 2.2, Vector3(0, h + r * 1.1, 0), cut)
	# Travesaños (del lado de adentro del campamento, que da al norte).
	for y: float in [size.y * 0.3, size.y * 0.72]:
		var beam_size := Vector3(length, 0.16, 0.16) if along_x else Vector3(0.16, 0.16, length)
		var offset := Vector3(0, y, -0.26) if along_x else Vector3(-0.26, y, 0)
		box(parent, beam_size, offset, bark)


## Muro de piedra: hiladas de bloques con juntas, algunos que faltan arriba, musgo y escombros al pie.
static func stone_wall(parent: Node3D, size: Vector3, rng: RandomNumberGenerator, broken: bool) -> void:
	var stones: Array[Material] = [material(Color(0.5, 0.48, 0.44), 0.95, 0.22, 2.0),
			material(Color(0.46, 0.44, 0.41), 0.95, 0.22, 2.0), material(Color(0.54, 0.51, 0.47), 0.95, 0.22, 2.0)]
	var moss := material(Color(0.38, 0.42, 0.28), 1.0, 0.25, 2.0)
	var along_x: bool = size.x >= size.z
	var length: float = size.x if along_x else size.z
	var depth: float = size.z if along_x else size.x
	var course: float = 0.34
	var rows: int = maxi(int(round(size.y / course)), 1)
	for row: int in rows:
		var y: float = row * size.y / rows
		var h: float = size.y / rows - 0.04
		var a: float = -length * 0.5 + (0.0 if row % 2 == 0 else -0.3)
		while a < length * 0.5:
			var w: float = rng.randf_range(0.55, 0.95)
			var start: float = maxf(a, -length * 0.5)
			var end: float = minf(a + w, length * 0.5)
			a += w + 0.04
			if end - start < 0.15:
				continue
			# Arriba de un muro roto faltan bloques.
			if broken and row >= rows - 2 and rng.randf() < 0.35:
				continue
			var mid: float = (start + end) * 0.5
			var block_size := Vector3(end - start, h, depth * rng.randf_range(0.94, 1.0))
			var at := Vector3(mid, y + h * 0.5, rng.randf_range(-0.03, 0.03))
			if not along_x:
				block_size = Vector3(block_size.z, block_size.y, block_size.x)
				at = Vector3(at.z, at.y, at.x)
			var mat: Material = stones[rng.randi() % stones.size()]
			if row == rows - 1 and rng.randf() < 0.15:
				mat = moss
			box(parent, block_size, at, mat, Vector3(0, rng.randf_range(-0.02, 0.02), 0))
	# Escombros al pie.
	var rubble: int = int(length / 1.5) if broken else 0
	for i: int in rubble:
		var t: float = rng.randf_range(-length * 0.5, length * 0.5)
		var side: float = (depth * 0.5 + rng.randf_range(0.15, 0.5)) * (1.0 if rng.randf() < 0.5 else -1.0)
		var at := Vector3(t, 0.1, side) if along_x else Vector3(side, 0.1, t)
		box(parent, Vector3.ONE * rng.randf_range(0.2, 0.38), at, stones[i % stones.size()],
				Vector3(rng.randf(), rng.randf(), rng.randf()))


## Casa derrumbada: paredes de revoque con vigas oscuras, una pared más baja (rota), techo de tejas
## a dos aguas con un agujero, puerta y ventana.
static func ruined_house(parent: Node3D, size: Vector3, rng: RandomNumberGenerator) -> void:
	var plaster := material(Color(0.72, 0.65, 0.53), 0.95, 0.15, 1.5)
	var timber := material(Color(0.26, 0.17, 0.1), 0.9, 0.2, 2.0)
	var tiles := material(Color(0.5, 0.22, 0.14), 0.85, 0.22, 3.0)
	var dark := Fx.flat_material(Color(0.08, 0.06, 0.05))
	var t: float = 0.3
	var hx: float = size.x * 0.5
	var hz: float = size.z * 0.5
	# Paredes: la de atrás entera, los costados y el frente (más bajo de un lado: se derrumbó).
	box(parent, Vector3(size.x, size.y, t), Vector3(0, size.y * 0.5, -hz + t * 0.5), plaster)
	box(parent, Vector3(t, size.y, size.z), Vector3(-hx + t * 0.5, size.y * 0.5, 0), plaster)
	box(parent, Vector3(t, size.y * 0.6, size.z), Vector3(hx - t * 0.5, size.y * 0.3, 0), plaster)
	box(parent, Vector3(size.x, size.y * 0.85, t), Vector3(0, size.y * 0.425, hz - t * 0.5), plaster)
	# Vigas en las esquinas y arriba del frente.
	for x: float in [-hx, hx]:
		for z: float in [-hz, hz]:
			var h: float = size.y * (0.6 if x > 0.0 else 1.0)
			box(parent, Vector3(0.24, h, 0.24), Vector3(x, h * 0.5, z), timber)
	box(parent, Vector3(size.x, 0.2, 0.26), Vector3(0, size.y * 0.85, hz), timber)
	box(parent, Vector3(size.x * 0.8, 0.16, 0.26), Vector3(0, size.y * 0.45, hz), timber, Vector3(0, 0, 0.12))
	# Puerta y ventana (hacia la cámara).
	box(parent, Vector3(0.9, 1.5, 0.06), Vector3(-hx * 0.4, 0.75, hz + 0.02), dark)
	box(parent, Vector3(0.7, 0.55, 0.06), Vector3(hx * 0.4, size.y * 0.55, hz + 0.02), dark)
	# Techo a dos aguas, con el faldón derecho caído a medias.
	var pitch: float = 0.55
	var slope_w: float = (size.z * 0.5 + 0.3) / cos(pitch)
	var ridge_y: float = size.y + tan(pitch) * size.z * 0.5
	for s: float in [-1.0, 1.0]:
		var at := Vector3(0, (size.y + ridge_y) * 0.5, s * size.z * 0.25)
		var width: float = size.x + 0.4
		if s > 0.0:
			width *= 0.6
			at.x = -size.x * 0.2
		box(parent, Vector3(width, 0.14, slope_w), at, tiles, Vector3(s * pitch, 0, 0))
	box(parent, Vector3(size.x + 0.5, 0.2, 0.2), Vector3(0, ridge_y, 0), timber)
	# Tejas caídas al pie.
	for i: int in 5:
		box(parent, Vector3(0.45, 0.06, 0.3), Vector3(rng.randf_range(0.0, hx + 0.6), 0.04,
				hz + rng.randf_range(0.2, 0.9)), tiles, Vector3(0, rng.randf() * TAU, rng.randf_range(-0.2, 0.2)))


## Raíces gigantes: un montículo de tierra oscura cruzado por muchas raíces gruesas que salen del
## piso y vuelven a entrar en todas direcciones, con un poco de musgo y helechos.
static func roots(parent: Node3D, size: Vector3, rng: RandomNumberGenerator) -> void:
	var bark := material(Color(0.4, 0.25, 0.12), 0.95, 0.28, 1.8)
	var bark_dark := material(Color(0.3, 0.18, 0.09), 0.95, 0.28, 1.8)
	var soil := material(Color(0.26, 0.17, 0.09), 1.0, 0.25, 1.0)
	var moss := material(Color(0.3, 0.38, 0.2), 1.0, 0.25, 2.0)
	var hx: float = size.x * 0.5
	var hz: float = size.z * 0.5
	# Montículo bajo de tierra (no se ve a través y marca la forma).
	blob(parent, 0.5, 1.0, Vector3(0, 0.0, 0), soil).scale = Vector3(size.x, size.y * 0.55, size.z)
	var arcs: int = clampi(int(size.x * size.z / 3.0), 4, 60)
	for i: int in arcs:
		var c := Vector3(rng.randf_range(-hx * 0.85, hx * 0.85), 0, rng.randf_range(-hz * 0.85, hz * 0.85))
		var yaw: float = rng.randf() * TAU
		var dir := Vector3(cos(yaw), 0, sin(yaw))
		var span: float = rng.randf_range(2.0, 3.8)
		# Más altas en el medio del montículo, bajitas en el borde.
		var edge: float = 1.0 - maxf(absf(c.x) / hx, absf(c.z) / hz)
		var height: float = size.y * rng.randf_range(0.35, 0.65) + edge * size.y * 0.4
		var r: float = rng.randf_range(0.2, 0.42)
		var steps: int = 6
		var prev := Vector3.ZERO
		for s: int in steps + 1:
			var k: float = float(s) / steps
			var p: Vector3 = c + dir * (k - 0.5) * span
			p.y = sin(k * PI) * height - 0.15
			p += Vector3(-dir.z, 0, dir.x) * sin(k * 4.0 + i) * 0.2
			if s > 0:
				var thick: float = r * (1.15 - absf(k - 0.5) * 0.6)
				segment(parent, prev, p, thick * 1.08, thick, bark if i % 3 else bark_dark)
			prev = p
		if rng.randf() < 0.3:
			blob(parent, r * 1.2, 0.45, c + Vector3.UP * (height + r * 0.4), moss)


## Árbol grueso del bosque: tronco con raíces abiertas al pie y copa de varias bolas de hojas.
static func tree(parent: Node3D, size: Vector3, rng: RandomNumberGenerator, leaves: Color = Color(0.17, 0.3, 0.11)) -> void:
	var bark := material(Color(0.3, 0.2, 0.12), 0.95, 0.25, 1.8)
	var trunk_r: float = size.x * 0.4
	cylinder(parent, trunk_r * 0.7, trunk_r, size.y, Vector3(0, size.y * 0.5, 0), bark)
	for i: int in 5:
		var angle: float = TAU * i / 5.0 + rng.randf_range(-0.3, 0.3)
		var out := Vector3(cos(angle), 0, sin(angle))
		segment(parent, Vector3(0, size.y * 0.25, 0) + out * trunk_r * 0.5, out * (trunk_r + 0.7) + Vector3.UP * 0.02,
				trunk_r * 0.45, trunk_r * 0.15, bark)
	var crown_y: float = size.y + size.x * 0.3
	var mats: Array[Material] = [material(leaves, 1.0, 0.25, 1.4), material(leaves.lightened(0.12), 1.0, 0.25, 1.4),
			material(leaves.darkened(0.15), 1.0, 0.25, 1.4)]
	blob(parent, size.x * 1.1, 0.75, Vector3(0, crown_y, 0), mats[2])
	for i: int in 6:
		var angle: float = TAU * i / 6.0 + rng.randf_range(-0.4, 0.4)
		var at := Vector3(cos(angle), 0, sin(angle)) * size.x * rng.randf_range(0.6, 0.95)
		at.y = crown_y + rng.randf_range(-0.2, 0.6)
		blob(parent, size.x * rng.randf_range(0.55, 0.8), 0.8, at, mats[i % 2])


## Árbol caído a lo largo de x: raíces al aire, tronco en tramos y la copa aplastada en la otra punta.
## Todo adentro de `size`. Devuelve las bolas de hojas (centro y radio).
static func fallen_tree(parent: Node3D, size: Vector3, rng: RandomNumberGenerator) -> Array[Vector4]:
	var bark := material(Color(0.36, 0.25, 0.16), 0.95, 0.25, 1.8)
	var cut := material(Color(0.62, 0.47, 0.3), 0.9, 0.1)
	var r: float = size.y * 0.5
	var start: float = -size.x * 0.5 + 0.5
	var end: float = size.x * 0.5 - 0.6
	var before := Vector3(start, r * 0.85, 0)
	var steps: int = maxi(roundi((end - start) / 1.6), 2)
	for i: int in steps:
		var t: float = float(i + 1) / steps
		var next := Vector3(lerpf(start, end, t), r * lerpf(0.85, 0.6, t), rng.randf_range(-0.12, 0.12))
		segment(parent, before, next, r * lerpf(1.0, 0.55, t - 1.0 / steps), r * lerpf(1.0, 0.55, t), bark)
		before = next
	# El cepellón: raíces que quedaron mirando para afuera.
	for i: int in 7:
		var angle: float = TAU * i / 7.0 + rng.randf_range(-0.2, 0.2)
		var out := Vector3(-0.35, sin(angle), cos(angle))
		var root := Vector3(start + 0.15, r * 0.85, 0)
		var tip: Vector3 = root + out * r * rng.randf_range(1.2, 1.6)
		segment(parent, root + out * r * 0.3, Vector3(tip.x, maxf(tip.y, 0.04), tip.z), r * 0.34, r * 0.08, bark)
	# Ramas quebradas a lo largo.
	for i: int in 3:
		var at := Vector3(lerpf(start, end, 0.3 + i * 0.18), r * 1.2, 0)
		var side: float = 1.0 if i % 2 == 0 else -1.0
		var tip: Vector3 = at + Vector3(0.45, 0.35, side * 0.5)
		segment(parent, at, tip, r * 0.22, r * 0.14, bark)
		blob(parent, r * 0.13, 0.8, tip, cut)
	var masses: Array[Vector4] = []
	var greens: Array[Material] = [material(Color(0.24, 0.42, 0.18), 1.0, 0.25, 1.4),
			material(Color(0.28, 0.46, 0.2), 1.0, 0.25, 1.4)]
	for i: int in 6:
		var ball: float = rng.randf_range(0.55, 0.8)
		var at := Vector3(end - 2.1 + i * 0.45, ball * rng.randf_range(0.6, 0.95),
				(size.z * 0.5 - ball * 0.6) * (1.0 if i % 2 == 0 else -1.0))
		masses.append(Vector4(at.x, at.y, at.z, ball))
		blob(parent, ball, 0.85, at, greens[i % 2]).set_meta(&"leaves", true)
	return masses


## Carreta rota: la caja de tablas ladeada (le falta una rueda), la otra rueda grande de frente,
## la vara en el piso y una rueda suelta tirada.
static func cart(parent: Node3D, size: Vector3, rng: RandomNumberGenerator) -> void:
	var wood := material(Color(0.5, 0.33, 0.17), 0.9, 0.2, 2.0)
	var dark_wood := material(Color(0.32, 0.2, 0.1), 0.9, 0.2, 2.0)
	var iron := Fx.flat_material(Color(0.2, 0.2, 0.22))
	var body := Node3D.new()
	# Ladeada hacia atrás (del lado de la rueda que falta).
	body.rotation = Vector3(-0.22, 0, 0.04)
	body.position.y = 0.15
	parent.add_child(body)
	var length: float = size.x * 0.85
	var width: float = size.z * 0.6
	var floor_y: float = 0.65
	# Piso de tablas.
	var boards: int = 5
	for i: int in boards:
		var z: float = -width * 0.5 + (i + 0.5) * width / boards
		box(body, Vector3(length, 0.1, width / boards - 0.04), Vector3(0, floor_y, z), wood if i % 2 else dark_wood)
	# Barandas de tablas a los costados y atrás.
	for s: float in [-1.0, 1.0]:
		for h: int in 2:
			box(body, Vector3(length, 0.16, 0.08), Vector3(0, floor_y + 0.22 + h * 0.26, s * width * 0.5), wood)
		box(body, Vector3(0.1, 0.62, 0.1), Vector3(-length * 0.5, floor_y + 0.3, s * width * 0.5), dark_wood)
		box(body, Vector3(0.1, 0.62, 0.1), Vector3(length * 0.5, floor_y + 0.3, s * width * 0.5), dark_wood)
	box(body, Vector3(0.08, 0.5, width), Vector3(-length * 0.5, floor_y + 0.32, 0), wood)
	# Eje y la rueda de adelante (mirando a la cámara).
	box(body, Vector3(0.14, 0.14, width + 0.5), Vector3(0, floor_y - 0.12, 0), dark_wood)
	_wheel(body, Vector3(0, 0.62, width * 0.5 + 0.22), Vector3(PI * 0.5, 0, 0), wood, dark_wood, iron)
	# Rueda suelta tirada en el piso y la vara.
	_wheel(parent, Vector3(size.x * 0.45, 0.07, -size.z * 0.55), Vector3(0, rng.randf() * TAU, 0), wood, dark_wood, iron)
	segment(parent, Vector3(length * 0.5, 0.5, 0), Vector3(length * 0.5 + 1.5, 0.05, 0.3), 0.07, 0.06, wood)


static func _wheel(parent: Node3D, at: Vector3, rot: Vector3, wood: Material, dark_wood: Material, iron: Material) -> void:
	var wheel := Node3D.new()
	wheel.position = at
	wheel.rotation = rot
	parent.add_child(wheel)
	cylinder(wheel, 0.6, 0.6, 0.1, Vector3.ZERO, iron, Vector3.ZERO, 18)
	cylinder(wheel, 0.52, 0.52, 0.13, Vector3.ZERO, dark_wood, Vector3.ZERO, 18)
	cylinder(wheel, 0.44, 0.44, 0.15, Vector3.ZERO, Fx.flat_material(Color(0.12, 0.09, 0.06)), Vector3.ZERO, 18)
	cylinder(wheel, 0.13, 0.13, 0.24, Vector3.ZERO, wood)
	for s: int in 4:
		box(wheel, Vector3(0.9, 0.17, 0.08), Vector3.ZERO, wood, Vector3(0, TAU * s / 8.0, 0))


## Hongo explosivo: pie con faldita, sombrero con lunares que brilla y late; un par de hongos chicos.
static func mushroom(parent: Node3D, color: Color, rng: RandomNumberGenerator) -> MeshInstance3D:
	var stem := material(Color(0.88, 0.84, 0.74), 0.8, 0.1)
	cylinder(parent, 0.17, 0.25, 0.7, Vector3(0, 0.35, 0), stem)
	cylinder(parent, 0.3, 0.2, 0.08, Vector3(0, 0.5, 0), stem)
	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = color
	cap_mat.roughness = 0.5
	cap_mat.emission_enabled = true
	cap_mat.emission = color
	cap_mat.emission_energy_multiplier = 0.6
	var cap := MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 0.62
	dome.height = 0.55
	dome.is_hemisphere = true
	dome.radial_segments = 20
	dome.rings = 8
	cap.mesh = dome
	cap.material_override = cap_mat
	cap.position.y = 0.66
	parent.add_child(cap)
	var spot := Fx.flat_material(Color(1.0, 0.95, 0.88), 0.4)
	for i: int in 7:
		var angle: float = TAU * i / 7.0 + rng.randf_range(-0.3, 0.3)
		var lift: float = rng.randf_range(0.25, 0.85)
		var dir := Vector3(cos(angle) * sin(lift * 1.2), cos(lift * 1.2), sin(angle) * sin(lift * 1.2))
		var dot := blob(cap, rng.randf_range(0.06, 0.1), 0.5, Vector3(dir.x * 0.6, dir.y * 0.53, dir.z * 0.6), spot)
		dot.basis = Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT)
	# Hongos chiquitos al lado.
	for i: int in 2:
		var at := Vector3(rng.randf_range(0.5, 0.8) * (1 if i == 0 else -1), 0, rng.randf_range(-0.4, 0.4))
		cylinder(parent, 0.05, 0.07, 0.25, at + Vector3(0, 0.12, 0), stem)
		var small := blob(parent, 0.17, 0.6, at + Vector3(0, 0.27, 0), cap_mat)
		small.scale = Vector3(1, 0.7, 1)
	return cap


## Esqueleto de Gronk gigante (Cementerio de Gronks, 2026-12-09): columna, costillas en arco que
## sirven de cobertura y la calavera con cuernos en una punta.
static func bones(parent: Node3D, size: Vector3, rng: RandomNumberGenerator) -> void:
	var bone := material(Color(0.84, 0.8, 0.68), 0.8, 0.16, 1.6)
	var old := material(Color(0.66, 0.6, 0.48), 0.9, 0.2, 1.6)
	var along_x: bool = size.x >= size.z
	var length: float = maxf(size.x, size.z)
	var depth: float = minf(size.x, size.z)
	var axis := Vector3.RIGHT if along_x else Vector3.BACK
	var side := Vector3.BACK if along_x else Vector3.RIGHT
	# Caja torácica tirada: la columna arriba, sostenida por las costillas, que bajan en arco
	# hasta el piso a cada lado (se puede uno esconder atrás).
	var ribs: int = maxi(int(length / 0.8), 3)
	var spine_prev := Vector3.ZERO
	for i: int in ribs + 1:
		var u: float = float(i) / ribs
		var t: float = -length * 0.5 + 0.4 + u * (length - 0.8)
		# Más alta adelante (el pecho) y baja hacia la cola.
		var height: float = size.y * (1.0 - u * 0.55)
		var top: Vector3 = axis * t + Vector3.UP * height
		if i > 0:
			segment(parent, spine_prev, top, 0.2, 0.18, old)
		blob(parent, 0.24, 0.9, top, bone)
		spine_prev = top
		var half: float = depth * 0.5 * (1.0 - u * 0.35)
		for s: float in [-1.0, 1.0]:
			if rng.randf() < 0.1:
				continue  # costilla rota
			var prev: Vector3 = top
			for k: int in 4:
				var a: float = (k + 1) / 4.0 * PI * 0.5
				var p: Vector3 = axis * t + side * s * sin(a) * half * 1.1 + Vector3.UP * (cos(a) * height)
				segment(parent, prev, p, 0.15, 0.12, bone)
				prev = p
	# Calavera con cuernos en la punta de adelante.
	var head: Vector3 = -axis * (length * 0.5 + 0.2)
	blob(parent, 0.95, 0.7, head + Vector3.UP * 0.55, bone)
	blob(parent, 0.6, 0.6, head - axis * 0.75 + Vector3.UP * 0.35, old)
	for s: float in [-1.0, 1.0]:
		blob(parent, 0.22, 0.8, head + side * s * 0.42 + Vector3.UP * 0.72 + Vector3.BACK * 0.5,
				Fx.flat_material(Color(0.08, 0.07, 0.06)))
		segment(parent, head + side * s * 0.6 + Vector3.UP * 0.9, head + side * s * 1.4 - axis * 0.3 + Vector3.UP * 1.6,
				0.16, 0.04, old)


## Cerco de corral roto (Corral roto, 2026-12-09): postes con dos travesaños; a algunos tramos les
## falta un travesaño o están caídos.
static func fence(parent: Node3D, size: Vector3, rng: RandomNumberGenerator) -> void:
	var wood := material(Color(0.47, 0.32, 0.18), 0.9, 0.22, 2.0)
	var dark := material(Color(0.33, 0.22, 0.12), 0.9, 0.2, 2.0)
	var along_x: bool = size.x >= size.z
	var length: float = maxf(size.x, size.z)
	var axis := Vector3.RIGHT if along_x else Vector3.BACK
	var posts: int = maxi(int(length / 1.7), 1) + 1
	var height: float = minf(size.y, 1.4)
	for i: int in posts:
		var t: float = -length * 0.5 + i * length / (posts - 1)
		var tilt := Vector3(rng.randf_range(-0.08, 0.08), 0, rng.randf_range(-0.08, 0.08))
		box(parent, Vector3(0.2, height + 0.2, 0.2), axis * t + Vector3.UP * (height + 0.2) * 0.5, dark, tilt)
		if i == posts - 1:
			break
		var t2: float = -length * 0.5 + (i + 1) * length / (posts - 1)
		for h: float in [0.45, 0.95]:
			var roll: float = rng.randf()
			var a: Vector3 = axis * t + Vector3.UP * h * height
			var b: Vector3 = axis * t2 + Vector3.UP * h * height
			if roll < 0.15:
				continue
			if roll < 0.3:
				b.y = 0.08  # travesaño caído de una punta
			segment(parent, a, b, 0.07, 0.07, wood)
