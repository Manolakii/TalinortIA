class_name ComicScenery
extends Node3D
## Escenario cómic de una sala: piso, matas, flores, piedritas, rocas, árboles y paredes. Se arma solo
## a partir de lo que ya hay en la sala, en el mismo lugar y con las mismas medidas, y esconde el
## dibujo del juego. No toca las colisiones.
##
## Sabe dibujar: el piso (GroundWithGrass), las paredes del borde, las rocas (RockProp y la
## agrietada) y los árboles (los de KayKit de RoomDecor y los RoomWall "tree"). Lo demás (zonas de
## agua o barro, cercos, ruinas, utilería) queda como está.

const MATERIALS := "res://assets/materials/comic/comic_%s.tres"
const SEE_THROUGH_DEPTH_SHADER: Shader = preload("res://assets/shaders/comic/comic_see_through_depth.gdshader")
## Las rocas del juego son esferas medio enterradas: asoman el 70% de su alto. Los cortes de la roca
## cómic le sacan un poco más, y con esto las dos terminan igual de altas.
const ROCK_HEIGHT := 0.78
## Las copas de los pinos se arman a esta escala, la de RoomDecor, y se comparten entre árboles.
const TREE_SCALE := RoomDecor.TREE_SCALE
const LEAVES_PER_METER := 16.0

## Mallas que no cambian de una sala a otra (paredes del borde y pinos).
static var _shared: Dictionary[String, Variant] = {}
static var _see_through: Dictionary[ShaderMaterial, ShaderMaterial] = {}

var style: ComicStyle
## Lo que puede tapar a alguien, para OcclusionHelper.set_parts.
var parts: Array[OccluderPart] = []
var _ground: GroundWithGrass
var _inside: Rect2
var _area: Rect2
var _walls: Array[StaticBody3D] = []
var _rocks: Array[RockProp] = []
var _cracked: Array[CrackedRock] = []
var _tree_walls: Array[RoomWall] = []
## Pies de las puertas que ya están al armar la sala.
var _door_feet: Array[Vector3] = []
var _pines: Array[Dictionary] = []  # {at: Transform3D, id: String, size: Vector2 (alto, radio)}
## Dibujos del juego que se esconden mientras se ve este.
var _game_meshes: Array[Node3D] = []
## Dibujos de acá que viven adentro de otra cosa (la roca agrietada, que tiembla y se rompe).
var _guests: Array[Node3D] = []
## Dónde no crece nada: círculos (x, z, radio) y rectángulos.
var _circles: Array[Vector3] = []
var _boxes: Array[Rect2] = []
## Matas y flores: con menos calidad se dibujan menos.
var _grass: Array[MultiMesh] = []


## `pieces`: de dónde salen las rocas y los árboles. `inside`: el piso entre las paredes (afuera va más
## oscuro). `area`: hasta dónde hay pasto.
func build(new_style: ComicStyle, ground: GroundWithGrass, walls: Array[StaticBody3D], pieces: Array[Node],
		inside: Rect2, area: Rect2) -> void:
	style = new_style
	_ground = ground
	_walls = walls
	_inside = inside
	_area = area
	for piece: Node in pieces:
		_collect(piece)
	_build_ground()
	for i: int in _walls.size():
		_build_wall(_walls[i], 11 + i)
	for i: int in _rocks.size():
		_build_rock(_rocks[i], 40 + i)
	for rock: CrackedRock in _cracked:
		_build_cracked(rock)
	for i: int in _tree_walls.size():
		_build_tree(_tree_walls[i], _rng(70 + i))
	for pine: Dictionary in _pines:
		_build_pine(pine)
	_build_grass()
	_build_pebbles()
	_apply_quality(GameSettings.current_preset)
	Events.quality_changed.connect(_apply_quality)


## Muestra este escenario o el del juego.
func set_shown(value: bool) -> void:
	visible = value
	for guest: Variant in _guests:
		if is_instance_valid(guest):
			(guest as Node3D).visible = value
	for mesh: Variant in _game_meshes:
		if is_instance_valid(mesh):
			(mesh as Node3D).visible = not value


## Vuelve a mostrar el escenario del juego y se borra.
func remove() -> void:
	set_shown(false)
	for guest: Variant in _guests:
		if is_instance_valid(guest):
			(guest as Node3D).queue_free()
	queue_free()


# --- Qué hay en la sala ---

func _collect(root: Node) -> void:
	for node: Node in root.find_children("*", "Node3D", true, false):
		if node is RockProp:
			_rocks.append(node)
			_block_circle((node as RockProp).global_position, maxf(node.size.x, node.size.z) * 0.45)
			_hide_meshes(node)
		elif node is CrackedRock:
			_cracked.append(node)
			_block_circle((node as CrackedRock).global_position, 0.9)
		elif node is RoomDoor:
			# En el paso no crece nada; al pie de los pilares, matas.
			for x: float in [-1.5, -0.75, 0.0, 0.75, 1.5]:
				_block_circle((node as RoomDoor).global_position + Vector3(x, 0, 0), 0.45)
			for x: float in [-1.6, 1.6]:
				_door_feet.append((node as RoomDoor).global_position + Vector3(x, 0, 0))
		elif node is RoomWall and (node as RoomWall).style == &"tree":
			_tree_walls.append(node)
			_block_circle((node as RoomWall).global_position, (node as RoomWall).size.x * 0.6)
			_hide_meshes(node)
		elif node.scene_file_path.begins_with(RoomDecor.NATURE.get_base_dir()):
			_collect_pines(node as Node3D)


func _collect_pines(model: Node3D) -> void:
	var id: String = model.scene_file_path.get_file().get_basename()
	# Los tocones (tree_single_A_cut) no son pinos.
	if not id.begins_with("tree") or id.ends_with("_cut"):
		return
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var boxes: Array[AABB] = _tree_boxes(id, mesh.mesh)
		var place: Transform3D = mesh.global_transform.scaled_local(Vector3.ONE / TREE_SCALE)
		for i: int in boxes.size():
			var box := AABB(boxes[i].position * TREE_SCALE, boxes[i].size * TREE_SCALE)
			var center: Vector3 = box.get_center()
			var at: Transform3D = place.translated_local(Vector3(center.x, 0, center.z))
			_pines.append({"at": at, "id": "%s_%d" % [id, i],
					"size": Vector2(box.end.y, (box.size.x + box.size.z) * 0.25)})
			_block_circle(at.origin, 0.3)
	_game_meshes.append(model)


## Los modelos de KayKit traen varios pinos en una sola malla. Acá se separan: una caja por pino.
static func _tree_boxes(id: String, mesh: Mesh) -> Array[AABB]:
	var key: String = "boxes_" + id
	if not _shared.has(key):
		_shared[key] = split_trees(mesh.get_faces())
	return _shared[key]


## Junta los triángulos que se tocan, y después lo que está uno arriba del otro (copa y tronco).
static func split_trees(faces: PackedVector3Array) -> Array[AABB]:
	var parent: Dictionary[Vector3i, Vector3i] = {}
	var root := func(key: Vector3i) -> Vector3i:
		while parent[key] != key:
			key = parent[key]
		return key
	for i: int in range(0, faces.size(), 3):
		var keys: Array[Vector3i] = []
		for k: int in 3:
			var key := Vector3i((faces[i + k] * 2000.0).round())
			if not parent.has(key):
				parent[key] = key
			keys.append(root.call(key))
		parent[keys[1]] = keys[0]
		parent[root.call(keys[2])] = root.call(keys[0])
	var islands: Dictionary[Vector3i, AABB] = {}
	for vertex: Vector3 in faces:
		var key: Vector3i = root.call(Vector3i((vertex * 2000.0).round()))
		islands[key] = islands[key].expand(vertex) if islands.has(key) else AABB(vertex, Vector3.ZERO)
	var boxes: Array[AABB] = []
	var pieces: Array = islands.values()
	pieces.sort_custom(func(a: AABB, b: AABB) -> bool: return a.size.x * a.size.z > b.size.x * b.size.z)
	for piece: AABB in pieces:
		var joined: bool = false
		for i: int in boxes.size():
			var apart: Vector3 = piece.get_center() - boxes[i].get_center()
			if Vector2(apart.x, apart.z).length() < (boxes[i].size.x + boxes[i].size.z) * 0.15:
				boxes[i] = boxes[i].merge(piece)
				joined = true
				break
		if not joined:
			boxes.append(piece)
	return boxes


func _hide_meshes(node: Node) -> void:
	for mesh: Node in node.find_children("*", "GeometryInstance3D", true, false):
		_game_meshes.append(mesh as Node3D)


func _block_circle(at: Vector3, radius: float) -> void:
	_circles.append(Vector3(at.x, at.z, radius))


## Adentro de una roca, un tronco o una pared no crece nada.
func _is_blocked(at: Vector3) -> bool:
	for circle: Vector3 in _circles:
		var dx: float = at.x - circle.x
		var dz: float = at.z - circle.y
		if dx * dx + dz * dz < circle.z * circle.z:
			return true
	for box: Rect2 in _boxes:
		if box.has_point(Vector2(at.x, at.z)):
			return true
	return false


## El centro despejado, donde se pelea.
func _in_center(at: Vector3) -> bool:
	return (Vector2(at.x, at.z) / style.clear_center).length() < 1.0


# --- Piso, paredes y rocas ---

func _build_ground() -> void:
	var game_floor := _ground.get_node("Floor") as MeshInstance3D
	var material: ShaderMaterial = _material("ground").duplicate()
	material.set_shader_parameter("dirt_mask",
			(game_floor.material_override as ShaderMaterial).get_shader_parameter("dirt_mask"))
	material.set_shader_parameter("mask_world_size", _ground.ground_size)
	material.set_shader_parameter("inside", Vector4(_inside.position.x, _inside.position.y, _inside.end.x, _inside.end.y))
	_add_mesh(game_floor.mesh, material, Transform3D.IDENTITY)
	# El nodo entero: si cambia la calidad, el juego arma el pasto de nuevo y no tiene que aparecer.
	_game_meshes.append(_ground)


## Un tramo de pared es una parte: se transparenta el que tapa y el resto queda igual.
func _build_wall(wall: StaticBody3D, random_seed: int) -> void:
	var game_mesh := wall.get_node("Mesh") as MeshInstance3D
	_game_meshes.append(game_mesh)
	var size: Vector3 = (game_mesh.mesh as BoxMesh).size
	var center: Vector3 = wall.global_position
	_boxes.append(Rect2(center.x - size.x * 0.5, center.z - size.z * 0.5, size.x, size.z).grow(0.2))
	# La malla va a lo largo de x con la cara trabajada hacia el sur. Las de los costados se giran
	# para que esa cara mire hacia adentro.
	var turn: float = 0.0
	if size.z > size.x:
		size = Vector3(size.z, size.y, size.x)
		turn = PI * 0.5 if center.x < 0.0 else -PI * 0.5
	var at := Transform3D(Basis(Vector3.UP, turn), Vector3(center.x, center.y - size.y * 0.5, center.z))
	var key: String = "wall_%s_%s_%d" % [size, style.wall_section, random_seed]
	if not _shared.has(key):
		var built: Array[ArrayMesh] = ComicMeshes.block_wall(size, style.wall_section, _rng(random_seed))
		_shared[key] = built
		_shared[key + "_shadow"] = ComicMeshes.merge(built)
	var sections: Array[ArrayMesh] = _shared[key]
	_add_shadow(_shared[key + "_shadow"], at)
	for i: int in sections.size():
		var part := OccluderPart.new()
		_add_covering(part, sections[i], "wall", at)
		part.add_box(at * AABB(Vector3(i * style.wall_section - size.x * 0.5, 0, -size.z * 0.5),
				Vector3(style.wall_section, size.y, size.z)))
		parts.append(part)


func _build_rock(rock: RockProp, random_seed: int) -> void:
	var size := Vector3(rock.size.x, rock.size.y * ROCK_HEIGHT, rock.size.z)
	var mesh: ArrayMesh = ComicMeshes.rock(size, _rng(random_seed))
	var part := OccluderPart.new()
	_add_shadow(mesh, rock.global_transform)
	_add_covering(part, mesh, "rock", rock.global_transform)
	part.add_ellipsoid(rock.global_transform, Vector3(size.x * 0.5, size.y, size.z * 0.5))
	parts.append(part)


## La roca agrietada (pasaje al Tesoro) conserva sus grietas doradas. La piedra va adentro de su
## dibujo, para temblar y romperse con él.
func _build_cracked(rock: CrackedRock) -> void:
	var game_mesh := rock._visual.get_child(0) as MeshInstance3D
	_game_meshes.append(game_mesh)
	var stone := MeshInstance3D.new()
	stone.name = "ComicRock"
	stone.mesh = ComicMeshes.rock(Vector3(2.0, 1.36, 2.0), _rng(39))
	stone.material_override = _material("rock")
	rock._visual.add_child(stone)
	_guests.append(stone)


# --- Árboles ---

## Árbol grueso (RoomWall "tree"): la copa es la parte que se transparenta, el tronco queda.
func _build_tree(tree: RoomWall, rng: RandomNumberGenerator) -> void:
	var at: Transform3D = tree.global_transform
	_add_mesh(ComicMeshes.trunk(tree.size, rng), _material("wood"), at)
	var masses: Array[Vector4] = ComicMeshes.crown_masses(tree.size, rng)
	var crown: OccluderPart = _add_crown(ComicMeshes.crown(masses, LEAVES_PER_METER, rng), at)
	for mass: Vector4 in masses:
		# Un poco más que la bola: las hojas asoman.
		crown.add_ellipsoid(at.translated_local(Vector3(mass.x, mass.y, mass.z)), Vector3(1.0, 0.85, 1.0) * mass.w * 1.08)


## Pino en el lugar y con las medidas del de KayKit.
func _build_pine(pine: Dictionary) -> void:
	var key: String = "pine_" + pine["id"]
	var size: Vector2 = pine["size"]
	var at: Transform3D = pine["at"]
	if not _shared.has(key):
		var rng: RandomNumberGenerator = _rng(hash(key))
		_shared[key] = ComicMeshes.pine(size.x, size.y, rng)
		_shared[key + "_trunk"] = ComicMeshes.post(size.x * 0.5, size.y * 0.2, rng)
	_add_mesh(_shared[key + "_trunk"], _material("wood"), at)
	var crown: OccluderPart = _add_crown(_shared[key], at)
	for volume: Array in ComicMeshes.pine_volumes(size.x, size.y):
		crown.add_ellipsoid(at.translated_local(volume[0]), Vector3(volume[1], volume[2], volume[1]))


func _add_crown(mesh: ArrayMesh, at: Transform3D) -> OccluderPart:
	var crown := OccluderPart.new()
	_add_shadow(mesh, at, "leaves")
	_add_covering(crown, mesh, "leaves", at)
	parts.append(crown)
	return crown


# --- Pasto, flores y piedritas ---

## Matas en manchones al pie de rocas, árboles y paredes, y algunos sueltos lejos del centro. Las matas
## altas van en el medio del manchón y las bajitas en el borde.
func _build_grass() -> void:
	var rng: RandomNumberGenerator = _rng(5)
	var clumps: Array[Vector3] = []  # x, z, radio
	for rock: RockProp in _rocks:
		_ring_clumps(clumps, rock.global_position, maxf(rock.size.x, rock.size.z) * 0.5 + 0.1, rng)
	for tree: RoomWall in _tree_walls:
		_ring_clumps(clumps, tree.global_position, tree.size.x * 0.75, rng)
	for pine: Dictionary in _pines:
		_ring_clumps(clumps, (pine["at"] as Transform3D).origin, 0.5, rng)
	for foot: Vector3 in _door_feet:
		_ring_clumps(clumps, foot, 0.65, rng)
	for wall: Rect2 in _boxes:
		_edge_clumps(clumps, wall, rng)
	var loose: int = roundi(style.loose_clumps * _area.get_area() / 100.0)
	var placed: int = 0
	for attempt: int in loose * 20:
		if placed == loose:
			break
		var p := Vector3(rng.randf_range(_area.position.x, _area.end.x), 0, rng.randf_range(_area.position.y, _area.end.y))
		if _in_center(p):
			continue
		clumps.append(Vector3(p.x, p.z, rng.randf_range(0.5, 1.1)))
		placed += 1

	var transforms: Array[Array] = [[], [], [], []]
	for clump: Vector3 in clumps:
		# Cada manchón tiene su forma principal, así no son todos iguales.
		var main: int = [0, 0, 1, 2][rng.randi() % 4]
		for i: int in int(4.0 + clump.z * 9.0):
			var out: float = sqrt(rng.randf())
			var a: float = rng.randf() * TAU
			var at := Vector3(clump.x + cos(a) * out * clump.z, 0, clump.y + sin(a) * out * clump.z)
			if _is_blocked(at) or _ground.dirt_at(Vector2(at.x, at.z)) > 0.6:
				continue
			var kind: int = main if rng.randf() < 0.55 else (3 if out > 0.65 else rng.randi() % 4)
			var s: float = rng.randf_range(0.7, 1.35) * lerpf(1.15, 0.75, out)
			var basis := Basis(Vector3.UP, rng.randf() * TAU).rotated(Vector3.RIGHT, rng.randf_range(-0.2, 0.2))
			basis = basis.scaled(Vector3(s, s * rng.randf_range(0.85, 1.2), s))
			transforms[kind].append(Transform3D(basis, at))
	for kind: int in transforms.size():
		_shuffle(transforms[kind], rng)
		var colors: Array[Color] = []
		for at: Transform3D in transforms[kind]:
			var tint: float = rng.randf_range(0.92, 1.1)
			if not _inside.has_point(Vector2(at.origin.x, at.origin.z)):
				tint *= style.outside_grass
			colors.append(Color(tint, tint, tint))
		_grass.append(_add_scatter("Tufts%d" % kind, ComicMeshes.tuft(kind, rng), "grass", transforms[kind], colors))
	_build_flowers(clumps)


## Manchones a lo largo de una pared, de los dos lados.
func _edge_clumps(clumps: Array[Vector3], wall: Rect2, rng: RandomNumberGenerator) -> void:
	var along_x: bool = wall.size.x > wall.size.y
	var from: float = maxf(wall.position.x, _area.position.x) if along_x else maxf(wall.position.y, _area.position.y)
	var to: float = minf(wall.end.x, _area.end.x) if along_x else minf(wall.end.y, _area.end.y)
	var middle: Vector2 = wall.get_center()
	var half: float = minf(wall.size.x, wall.size.y) * 0.5
	for side: float in [1.0, -1.0]:
		var step: float = from
		while step < to:
			step += rng.randf_range(0.6, 1.4) / style.clumps_per_meter
			var out: float = side * (half + rng.randf_range(0.05, 0.3))
			var radius: float = rng.randf_range(0.35, 0.8)
			clumps.append(Vector3(step, middle.y + out, radius) if along_x else Vector3(middle.x + out, step, radius))


func _ring_clumps(clumps: Array[Vector3], center: Vector3, radius: float, rng: RandomNumberGenerator) -> void:
	var count: int = maxi(int(TAU * radius * style.clumps_per_meter), 3)
	for i: int in count:
		var a: float = TAU * (i + rng.randf_range(-0.35, 0.35)) / count
		clumps.append(Vector3(center.x + cos(a) * radius, center.z + sin(a) * radius, rng.randf_range(0.3, 0.65)))


## Flores bajitas en grupos de 3 a 7, al borde de algunos manchones. Solo tonos claros: los colores
## fuertes están reservados, y un rosa a la sombra se ve violeta (GDD, Presentación).
func _build_flowers(clumps: Array[Vector3]) -> void:
	var rng: RandomNumberGenerator = _rng(23)
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	for clump: Vector3 in clumps:
		if rng.randf() > style.flower_chance or not _inside.has_point(Vector2(clump.x, clump.y)):
			continue
		var color: Color = Color(0.72, 0.71, 0.64) if rng.randf() < 0.6 else Color(0.66, 0.7, 0.58)
		var a: float = rng.randf() * TAU
		var center := Vector3(clump.x, 0, clump.y) + Vector3(cos(a), 0, sin(a)) * clump.z * 0.9
		for i: int in rng.randi_range(3, 7):
			var at: Vector3 = center + Vector3(rng.randf_range(-0.45, 0.45), 0, rng.randf_range(-0.4, 0.4))
			if _is_blocked(at) or _in_center(at) or _ground.dirt_at(Vector2(at.x, at.z)) > 0.5:
				continue
			var basis := Basis(Vector3.RIGHT, rng.randf_range(0.05, 0.45)) * Basis(Vector3.UP, rng.randf() * TAU)
			transforms.append(Transform3D(basis.scaled(Vector3.ONE * rng.randf_range(0.8, 1.25)), at))
			colors.append((color * rng.randf_range(0.92, 1.06)).srgb_to_linear())
	_add_scatter("Flowers", ComicMeshes.flower(), "flower", transforms, colors)


## Piedritas en grupos: al borde de la tierra y al pie de las rocas grandes. En el centro, ninguna.
func _build_pebbles() -> void:
	var rng: RandomNumberGenerator = _rng(31)
	var spots: Array[Vector3] = []
	for rock: RockProp in _rocks:
		for i: int in 2:
			var a: float = rng.randf() * TAU
			spots.append(rock.global_position
					+ Vector3(cos(a), 0, sin(a)) * (maxf(rock.size.x, rock.size.z) * 0.5 + 0.35))
	var total: int = roundi(style.pebble_groups * _area.get_area() / 100.0)
	for attempt: int in total * 40:
		if spots.size() >= total:
			break
		var p := Vector3(rng.randf_range(_area.position.x, _area.end.x), 0, rng.randf_range(_area.position.y, _area.end.y))
		var dirt: float = _ground.dirt_at(Vector2(p.x, p.z))
		if (dirt > 0.2 and dirt < 0.9) or rng.randf() < 0.02:
			spots.append(p)
	var groups: Array[Array] = [[], [], []]
	for spot: Vector3 in spots:
		for i: int in rng.randi_range(2, 5):
			var at: Vector3 = spot + Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.4, 0.4))
			if _is_blocked(at) or _in_center(at):
				continue
			var s: float = rng.randf_range(0.45, 1.0) if i > 0 else rng.randf_range(1.0, 1.35)
			groups[rng.randi() % 3].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), at))
	for kind: int in groups.size():
		_add_scatter("Pebbles%d" % kind, ComicMeshes.pebble(rng), "pebble", groups[kind])


func _apply_quality(preset: QualityPreset) -> void:
	var density: float = preset.grass_density if preset != null else 1.0
	for tufts: MultiMesh in _grass:
		tufts.visible_instance_count = ceili(tufts.instance_count * density)


# --- Piezas ---

func _add_scatter(node_name: String, mesh: Mesh, material_name: String, transforms: Array,
		colors: Array = []) -> MultiMesh:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = not colors.is_empty()
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i: int in transforms.size():
		multimesh.set_instance_transform(i, transforms[i])
		if not colors.is_empty():
			multimesh.set_instance_color(i, colors[i])
	var node := MultiMeshInstance3D.new()
	node.name = node_name
	node.multimesh = multimesh
	node.material_override = _material(material_name)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return multimesh


func _add_mesh(mesh: Mesh, material: Material, at: Transform3D) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	add_child(instance)
	instance.global_transform = at
	return instance


## Lo que puede tapar va dos veces: lo que se ve, que se transparenta, y una copia que solo da sombra
## y no cambia nunca.
func _add_covering(part: OccluderPart, mesh: Mesh, material_name: String, at: Transform3D) -> void:
	var instance: MeshInstance3D = _add_mesh(mesh, _material(material_name), at)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.add_geometry(instance, _see_through_material(_material(material_name), material_name == "leaves"))


func _add_shadow(mesh: Mesh, at: Transform3D, material_name: String = "rock") -> void:
	var instance: MeshInstance3D = _add_mesh(mesh, _material(material_name), at)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


static func _material(material_name: String) -> ShaderMaterial:
	return load(MATERIALS % material_name)


## Material mientras está transparente: primero la distancia y después el dibujo de siempre. Va
## después de los avisos y los aros del piso, para que se vean a través.
static func _see_through_material(solid: ShaderMaterial, is_leaves: bool) -> ShaderMaterial:
	if _see_through.has(solid):
		return _see_through[solid]
	var paint: ShaderMaterial = solid.duplicate()
	paint.render_priority = Telegraph.DRAW_ORDER + 2
	var depth := ShaderMaterial.new()
	depth.shader = SEE_THROUGH_DEPTH_SHADER
	depth.set_shader_parameter("is_leaves", is_leaves)
	depth.render_priority = Telegraph.DRAW_ORDER + 1
	depth.next_pass = paint
	_see_through[solid] = depth
	return depth


## Mezcla con la semilla, para que al bajar la calidad se vayan matas de todos lados.
static func _shuffle(values: Array, rng: RandomNumberGenerator) -> void:
	for i: int in range(values.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var held: Variant = values[i]
		values[i] = values[j]
		values[j] = held


static func _rng(random_seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	return rng
