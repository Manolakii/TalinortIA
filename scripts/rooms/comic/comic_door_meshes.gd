class_name ComicDoorMeshes
## Mallas de las puertas del estilo cómic (2026-12-29): arco de piedra gastado, enredadera, portal e íconos
## de los premios. Todo por código, con las piezas de ComicMeshes. El arco ocupa lo mismo que el marco
## de siempre (3,8 m de ancho); es un poco más alto, para que la curva se lea desde la cámara.

const INNER := 1.2
const OUTER := 1.86
const DEPTH := 1.0
## Altura donde terminan los pilares y empieza la curva.
const SPRING := 1.5
const STONES := 9
## La curva va estirada para arriba: la cámara mira desde 55° y un medio círculo se veía como un cuadrado.
const STRETCH := 1.55
## Hasta dónde llegan las piedras de la curva (antes de estirarla).
const CURVE_OUTER := 1.72
## Alto de todo el arco.
const HEIGHT := SPRING + CURVE_OUTER * STRETCH


## Las tres partes del arco, en orden: pilar izquierdo, pilar derecho y curva. `flip` lo espeja.
static func arch(flip: bool, rng: RandomNumberGenerator) -> Array[ArrayMesh]:
	var mirror := Basis.from_scale(Vector3(-1.0 if flip else 1.0, 1, 1))
	var height: float = HEIGHT
	var middle: float = (INNER + OUTER) * 0.5
	var pillars: Array[ComicMeshes.Builder] = [ComicMeshes.Builder.new(), ComicMeshes.Builder.new()]
	for side: int in 2:
		var x: float = middle * (-1.0 if side == 0 else 1.0)
		var y: float = 0.0
		# Base ancha, dos bloques y el remate donde apoya la curva.
		for block: Vector3 in [Vector3(0.86, 0.32, 1.16), Vector3(0.64, 0.47, 0.96), Vector3(0.66, 0.47, 0.94),
				Vector3(0.8, 0.24, 1.1)]:
			var turn := Basis(Vector3.UP, rng.randf_range(-0.05, 0.05))
			var at := Transform3D(mirror * turn, mirror * Vector3(x + rng.randf_range(-0.03, 0.03), y, 0))
			pillars[side].solid(ComicMeshes._block_planes(block - Vector3(0, 0.03, 0), rng), at, height, rng)
			y += block.y
	# Umbral de piedras gastadas: tapa el borde de abajo del portal.
	var from_x: float = -INNER - 0.05
	while from_x < INNER:
		var w: float = rng.randf_range(0.42, 0.66)
		var slab := Vector3(minf(w, INNER + 0.05 - from_x) - 0.03, rng.randf_range(0.1, 0.17), rng.randf_range(0.5, 0.66))
		if slab.x > 0.12:
			pillars[0].solid(ComicMeshes._block_planes(slab, rng), Transform3D(mirror * Basis(Vector3.UP, rng.randf_range(-0.07, 0.07)),
					mirror * Vector3(from_x + slab.x * 0.5, -0.02, rng.randf_range(0.42, 0.5))), height, rng)
		from_x += w
	# Un par de pedazos que se cayeron, al pie y afuera del paso.
	for fallen: Array in [[Vector3(0.62, 0.42, 0.55), Vector3(2.35, -0.04, 0.45), 0.5],
			[Vector3(0.36, 0.26, 0.34), Vector3(1.95, -0.03, 0.95), 1.2]]:
		pillars[1].solid(ComicMeshes._block_planes(fallen[0], rng),
				Transform3D(mirror * Basis(Vector3.UP, fallen[2]) * Basis(Vector3.BACK, -0.14), mirror * (fallen[1] as Vector3)), height, rng)
	var curve := ComicMeshes.Builder.new()
	var step: float = PI / STONES
	for i: int in STONES:
		var from: float = i * step
		var to: float = from + step
		var along: float = (from + to) * 0.5
		var out := Vector3(cos(along), sin(along), 0)
		var gap: float = 0.018
		# La clave, arriba en el medio, sobresale: es la que cierra el arco.
		var is_key: bool = i == STONES / 2
		var planes: Array[Plane] = [
			Plane(out, CURVE_OUTER * (1.07 if is_key else rng.randf_range(0.97, 1.03))),
			Plane(-out, -INNER * (0.95 if is_key else rng.randf_range(0.98, 1.03))),
			Plane(Vector3(sin(from), -cos(from), 0), -gap), Plane(Vector3(-sin(to), cos(to), 0), -gap),
			Plane(Vector3.BACK, DEPTH * (0.62 if is_key else rng.randf_range(0.47, 0.54))), Plane(Vector3.FORWARD, DEPTH * 0.5),
		]
		# Puntas melladas del lado que ve la cámara.
		for edge: float in [from, to]:
			var corner := Vector3(cos(edge), sin(edge), 0) * CURVE_OUTER + Vector3.BACK * DEPTH * 0.5
			var n: Vector3 = (Vector3(cos(edge), sin(edge), 0) + Vector3.BACK * rng.randf_range(0.5, 1.1)
					+ Vector3(-sin(edge), cos(edge), 0) * (0.6 if edge == to else -0.6)).normalized()
			planes.append(Plane(n, n.dot(corner) - rng.randf_range(0.04, 0.14)))
		curve.solid(_stretched(planes), Transform3D(mirror, Vector3(0, SPRING, 0)), height, rng)
	return [pillars[0].commit(), pillars[1].commit(), curve.commit()]


## Los planos de una pieza estirada STRETCH veces para arriba.
static func _stretched(planes: Array[Plane]) -> Array[Plane]:
	var result: Array[Plane] = []
	for plane: Plane in planes:
		var n := Vector3(plane.normal.x, plane.normal.y / STRETCH, plane.normal.z)
		result.append(Plane(n.normalized(), plane.d / n.length()))
	return result


## Enredadera de cada parte del arco: tupida sobre la curva y un pilar, con guías que cuelgan. La clave queda a la vista.
static func ivy(flip: bool, rng: RandomNumberGenerator) -> Array[ArrayMesh]:
	var side: float = -1.0 if flip else 1.0
	var pillars: Array[ArrayMesh] = []
	# El pilar sano lleva mucha; el del lado roto, solo al pie.
	for pillar: Array in [[-1.0, 62, 0.2, 1.65], [1.0, 34, 0.0, 0.8]]:
		var builder := ComicMeshes.LeafBuilder.new()
		for i: int in int(pillar[1]):
			var y: float = rng.randf_range(pillar[2], pillar[3])
			# Trepa en diagonal: arriba va por afuera y abajo por adelante.
			var x: float = float(pillar[0]) * (1.53 + rng.randf_range(-0.36, 0.36))
			var front: bool = rng.randf() < 0.7
			var at := Vector3(x, y, 0.55) if front else Vector3(float(pillar[0]) * 1.9, y, rng.randf_range(-0.3, 0.42))
			if front and absf(sin(y * 2.4) * 0.3 + 1.6 - absf(x)) > 0.24:
				continue
			var n := Vector3(0, 0.35, 1).normalized() if front else Vector3(pillar[0], 0.4, 0.2).normalized()
			_ivy_leaf(builder, at, n, side, rng)
		pillars.append(builder.commit())
	var top := ComicMeshes.LeafBuilder.new()
	for i: int in 120:
		# Tupida sobre el hombro y rala hacia la punta rota: las piedras se tienen que ver.
		var a: float = deg_to_rad(184.0 - 80.0 * pow(rng.randf(), 1.5))
		if rng.randf() < 0.14:
			a = rng.randf_range(0.0, deg_to_rad(40))
		var out := Vector3(cos(a), sin(a), 0)
		var on_top: bool = rng.randf() < 0.55
		var at: Vector3 = out * (CURVE_OUTER + 0.03) + Vector3.BACK * rng.randf_range(-0.45, 0.3) if on_top \
				else out * rng.randf_range(1.45, 1.72) + Vector3.BACK * 0.55
		var n: Vector3 = (out + Vector3.BACK * 0.3).normalized() if on_top else (Vector3.BACK + out * 0.4).normalized()
		at.y = at.y * STRETCH + SPRING
		_ivy_leaf(top, at, n, side, rng)
	# Guías que cuelgan: largas en los costados del paso y cortas en el medio, para no tapar el portal.
	for strand: Vector2 in [Vector2(-1.72, 1.0), Vector2(-1.08, 0.95), Vector2(-0.86, 0.5), Vector2(1.05, 0.6)]:
		var x: float = strand.x
		var y: float = SPRING + sqrt(maxf(1.4 * 1.4 - x * x, 0.05)) * STRETCH
		if absf(x) > 1.4:
			y = SPRING + 0.25
		var count: int = int(strand.y / 0.085)
		for i: int in count:
			var at := Vector3(x + sin(i * 0.7 + x * 5.0) * 0.045, y - i * 0.085, 0.57)
			var n := Vector3(0.5 if i % 2 == 0 else -0.5, 0.25, 1).normalized()
			_ivy_leaf(top, at, n, side, rng, lerpf(0.8, 0.5, float(i) / count))
	return [pillars[0], pillars[1], top.commit()]


static func _ivy_leaf(builder: ComicMeshes.LeafBuilder, at: Vector3, normal: Vector3, side: float,
		rng: RandomNumberGenerator, size: float = 0.85) -> void:
	at.x *= side
	normal.x *= side
	var down: Vector3 = (Vector3.DOWN - normal * Vector3.DOWN.dot(normal)).normalized()
	down = down.rotated(normal, rng.randf_range(-0.9, 0.9))
	var tip: Vector3 = (down + normal * rng.randf_range(0.1, 0.45)).normalized()
	builder.leaf(at, normal, tip, size * rng.randf_range(0.75, 1.2), rng.randf())


## Superficie del portal. UV = posición en metros (ver comic_portal.gdshader).
static func portal() -> ArrayMesh:
	var outline := PackedVector2Array([Vector2(-INNER, 0), Vector2(INNER, 0)])
	for i: int in 25:
		var a: float = PI * i / 24.0
		outline.append(Vector2(cos(a) * INNER, SPRING + sin(a) * INNER * STRETCH))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center := Vector2(0, 1.5)
	for i: int in outline.size():
		for p: Vector2 in [center, outline[(i + 1) % outline.size()], outline[i]]:
			tool.set_normal(Vector3.BACK)
			tool.set_uv(p)
			tool.add_vertex(Vector3(p.x, p.y, 0))
	return tool.commit()


# --- Íconos: cada uno es una lista de [malla, color, lugar] ---

## Tres monedas: una grande de frente y dos asomando atrás.
static func coins(color: Color) -> Array[Array]:
	var rim: Color = color.lerp(Color.WHITE, 0.15)
	var pieces: Array[Array] = []
	for coin: Array in [[Vector3(0, 0.02, 0.1), 0.62], [Vector3(-0.55, -0.24, -0.14), 0.42], [Vector3(0.55, -0.24, -0.14), 0.42]]:
		var r: float = coin[1]
		var facing := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), coin[0])
		pieces.append([_disc(r, 0.16), rim, facing])
		# Fondo hundido: un disco más oscuro apenas por delante del canto, y el rombo en relieve.
		pieces.append([_disc(r * 0.78, 0.17), Color(color.r * 0.8, color.g * 0.86, color.b * 0.6), facing])
		pieces.append([gem_mesh(Vector2(0.3, 0.4) * r, 0.06), rim, Transform3D(Basis.IDENTITY, (coin[0] as Vector3) + Vector3.BACK * 0.08)])
	return pieces


## Rombo tallado, con dos chiquitos a los costados.
static func gem(color: Color) -> Array[Array]:
	return [[gem_mesh(Vector2(0.56, 0.76), 0.26), color, Transform3D.IDENTITY],
			[gem_mesh(Vector2(0.15, 0.21), 0.08), color, Transform3D(Basis.IDENTITY, Vector3(-0.74, 0.32, 0))],
			[gem_mesh(Vector2(0.12, 0.17), 0.07), color, Transform3D(Basis.IDENTITY, Vector3(0.7, -0.38, 0))]]


## Espadas cruzadas y un rombo dorado adelante: hay pelea, y paga una mejora.
static func swords(color: Color, gold: Color) -> Array[Array]:
	var pieces: Array[Array] = []
	for turn: float in [0.72, -0.72]:
		var tilt := Transform3D(Basis(Vector3.BACK, turn), Vector3(0, 0.02, 0.05 * signf(turn)))
		pieces.append([_blade(), color.lerp(Color.WHITE, 0.55), tilt])
		for bar: Array in [[Vector3(0.44, 0.1, 0.14), Vector3(0, -0.46, 0)], [Vector3(0.1, 0.3, 0.1), Vector3(0, -0.64, 0)],
				[Vector3(0.17, 0.13, 0.16), Vector3(0, -0.83, 0)]]:
			var box := BoxMesh.new()
			box.size = bar[0]
			pieces.append([box, color, tilt.translated_local(bar[1])])
	pieces.append([gem_mesh(Vector2(0.22, 0.3), 0.12), gold, Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0.16))])
	return pieces


## Un signo de pregunta gordo, con dos rombitos: hay un objeto, pero no se sabe cuál.
static func question(color: Color) -> Array[Array]:
	return [[question_mesh(), color, Transform3D.IDENTITY],
			[gem_mesh(Vector2(0.17, 0.24), 0.09), color, Transform3D(Basis.IDENTITY, Vector3(-0.72, 0.3, 0))],
			[gem_mesh(Vector2(0.14, 0.2), 0.08), color, Transform3D(Basis.IDENTITY, Vector3(0.72, -0.34, 0))]]


static func question_mesh() -> TextMesh:
	var mesh := TextMesh.new()
	mesh.text = "?"
	mesh.font = UiSkin.font("title")
	mesh.font_size = 64
	mesh.pixel_size = 0.034
	mesh.depth = 0.34
	return mesh


## Corona con puntas y piedras: el enemigo élite.
static func crown(color: Color) -> Array[Array]:
	var pale: Color = color.lerp(Color.WHITE, 0.55)
	var pieces: Array[Array] = [[_disc(0.66, 0.34), color, Transform3D(Basis.IDENTITY, Vector3(0, -0.36, 0))],
			[_disc(0.7, 0.09), pale, Transform3D(Basis.IDENTITY, Vector3(0, -0.52, 0))]]
	for i: int in 7:
		var angle: float = TAU * i / 7.0 + PI * 0.5
		var out := Vector3(cos(angle), 0, sin(angle))
		var tall: float = 0.62 if i % 2 == 0 else 0.46
		pieces.append([gem_mesh(Vector2(0.2, tall), 0.09), color,
				Transform3D(Basis(Vector3.UP, PI * 0.5 - angle), out * 0.58 + Vector3(0, -0.1, 0))])
		pieces.append([gem_mesh(Vector2(0.09, 0.12), 0.06), pale,
				Transform3D(Basis(Vector3.UP, PI * 0.5 - angle), out * 0.68 + Vector3(0, -0.34, 0))])
	return pieces


## Cofre cerrado, con flejes y cerradura del color del premio.
static func chest(color: Color) -> Array[Array]:
	var wood := Color(0.6, 0.36, 0.19)
	var pieces: Array[Array] = []
	for part: Array in [[Vector3(1.3, 0.56, 0.8), Vector3(0, -0.24, 0), wood], [Vector3(1.36, 0.1, 0.86), Vector3(0, 0.05, 0), color],
			[Vector3(0.14, 0.58, 0.86), Vector3(-0.42, -0.24, 0), color], [Vector3(0.14, 0.58, 0.86), Vector3(0.42, -0.24, 0), color],
			[Vector3(0.26, 0.3, 0.12), Vector3(0, -0.04, 0.44), color.lerp(Color.WHITE, 0.4)]]:
		var box := BoxMesh.new()
		box.size = part[0]
		pieces.append([box, part[2], Transform3D(Basis.IDENTITY, part[1])])
	# Tapa redonda: un cilindro acostado, medio metido en el cajón.
	for lid: Array in [[0.4, 1.3, 0.0, wood], [0.43, 0.14, -0.42, color], [0.43, 0.14, 0.42, color]]:
		pieces.append([_disc(lid[0], lid[1]), lid[3],
				Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(lid[2], 0.08, 0))])
	return pieces


static func _disc(radius: float, thick: float) -> CylinderMesh:
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = thick
	disc.radial_segments = 28
	disc.rings = 1
	return disc


## Rombo de caras planas: `half` es medio ancho y medio alto, y `depth` medio espesor.
static func gem_mesh(half: Vector2, depth: float) -> ArrayMesh:
	var planes: Array[Plane] = [Plane(Vector3.BACK, depth), Plane(Vector3.FORWARD, depth)]
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var rim := Vector3(sx * half.y, sy * half.x, 0).normalized()
			var reach: float = rim.dot(Vector3(sx * half.x, 0, 0))
			for sz: float in [-1.0, 1.0]:
				var n: Vector3 = (rim * depth * 1.5 + Vector3.BACK * sz * reach).normalized()
				planes.append(Plane(n, n.dot(rim * reach)))
	var builder := ComicMeshes.Builder.new()
	builder.solid(planes, Transform3D.IDENTITY, 1.0, RandomNumberGenerator.new())
	return builder.commit()


static func _blade() -> ArrayMesh:
	var planes: Array[Plane] = [Plane(Vector3.DOWN, 0.44)]
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var side := Vector3(sx * 0.5, 0, sz).normalized()
			planes.append(Plane(side, side.dot(Vector3(sx * 0.12, 0, 0))))
			var point := Vector3(sx, 0.7, sz * 0.6).normalized()
			planes.append(Plane(point, point.dot(Vector3(0, 0.95, 0))))
	var builder := ComicMeshes.Builder.new()
	builder.solid(planes, Transform3D.IDENTITY, 1.0, RandomNumberGenerator.new())
	return builder.commit()
