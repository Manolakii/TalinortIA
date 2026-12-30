class_name SkyBuild
## Formas simples del prototipo del Stage 2, con el material tallado del estilo cómic.

const PIECE: ShaderMaterial = preload("res://assets/materials/comic/comic_piece.tres")
const WALL_LAYER := 1
## Las cajas talladas salen un poco torcidas. En una de más de estos metros la torcedura llega a atravesar
## el piso (los cascos, 2026-12-30): esas van derechas.
const STRAIGHT_FROM := 6.0

static var _paint: ShaderMaterial


## El material de las piezas, sin musgo y con el color tal cual.
static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = PIECE.duplicate()
		_paint.set_shader_parameter("moss_amount", -1.0)
		_paint.set_shader_parameter("piece_saturation", 1.0)
	return _paint


static func box(builder: ComicMeshes.Builder, size: Vector3, center: Vector3, color: Color,
		rng: RandomNumberGenerator) -> void:
	builder.tint = color
	if maxf(size.x, size.z) > STRAIGHT_FROM:
		_straight_box(builder, size, center, rng)
		return
	# Alto 0,01: sin el oscurecido del pie, que en un piso flotante no va.
	ComicBaker._add_box(builder, size, Transform3D(Basis.IDENTITY, center), 0.01, rng)


static func _straight_box(builder: ComicMeshes.Builder, size: Vector3, center: Vector3, rng: RandomNumberGenerator) -> void:
	var h: Vector3 = size * 0.5
	var tone: float = rng.randf()
	for normal: Vector3 in [Vector3.UP, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var u: Vector3 = Vector3.RIGHT if normal.x == 0.0 else Vector3.UP
		var v: Vector3 = normal.cross(u)
		var c: Vector3 = center + normal * h
		builder.face(PackedVector3Array([c - (u + v) * h, c + (u - v) * h, c + (u + v) * h, c - (u - v) * h]), normal,
				clampf(tone + rng.randf_range(-0.15, 0.15), 0.0, 1.0), 0.01)


static func mesh(parent: Node3D, builder: ComicMeshes.Builder, shadows: bool = true) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = builder.commit()
	instance.material_override = paint()
	if not shadows:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


static func wall(parent: Node3D, size: Vector3, center: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = WALL_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	body.add_child(shape)
	body.position = center
	parent.add_child(body)
	return body


## Baranda entre dos puntos (en x o en z), con su pared invisible.
static func rail(parent: Node3D, builder: ComicMeshes.Builder, from: Vector2, to: Vector2, color: Color,
		rng: RandomNumberGenerator) -> StaticBody3D:
	var along: Vector2 = to - from
	var length: float = along.length()
	var middle: Vector2 = (from + to) * 0.5
	var flat: bool = absf(along.x) > absf(along.y)
	box(builder, Vector3(length, 0.14, 0.2) if flat else Vector3(0.2, 0.14, length),
			Vector3(middle.x, 0.82, middle.y), color, rng)
	var posts: int = maxi(ceili(length / 2.4), 1)
	for i: int in posts + 1:
		var at: Vector2 = from.lerp(to, i / float(posts))
		box(builder, Vector3(0.2, 0.8, 0.2), Vector3(at.x, 0.4, at.y), color, rng)
	return wall(parent, Vector3(length, 2.0, 0.3) if flat else Vector3(0.3, 2.0, length),
			Vector3(middle.x, 1.0, middle.y))


## Sin la interpolación de la física: esto se mueve en cada cuadro dibujado.
static func moves_freely(node: Node3D) -> void:
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
