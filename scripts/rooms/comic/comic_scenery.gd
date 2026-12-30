class_name ComicScenery
extends Node3D
## Escenario cómic de una sala: piso, matas, flores, piedritas, rocas, árboles y paredes. Se arma solo
## a partir de lo que ya hay en la sala, en el mismo lugar y con las mismas medidas, y esconde el
## dibujo del juego. No toca las colisiones.
##
## Sabe dibujar: el piso (GroundWithGrass), las paredes del borde, las rocas, los árboles, las paredes de
## adentro (RoomWall: ruinas, casas, empalizadas, raíces, huesos, cercos), el agua, el barro, el vacío y
## los puentes (RoomZone), los puestos, los árboles con ojo y las columnas. El resto de la utilería se
## queda con su modelo y ComicActors le cambia el material.

const MATERIALS := "res://assets/materials/comic/comic_%s.tres"
const SEE_THROUGH_DEPTH_SHADER: Shader = preload("res://assets/shaders/comic/comic_see_through_depth.gdshader")
## Las rocas del juego son esferas medio enterradas: asoman el 70% de su alto. Los cortes de la roca
## cómic le sacan un poco más, y con esto las dos terminan igual de altas.
const ROCK_HEIGHT := 0.78
## Las copas de los pinos se arman a esta escala, la de RoomDecor, y se comparten entre árboles.
const TREE_SCALE := RoomDecor.TREE_SCALE
const LEAVES_PER_METER := 16.0

## Lo que se arma con formas simples y va tallado en una sola pieza (Birig Bamba).
const CARVED_GROUP := &"comic_carved"

## Mallas que no cambian de una sala a otra (paredes del borde y pinos).
static var _shared: Dictionary[String, Variant] = {}
static var _materials: Dictionary[String, ShaderMaterial] = {}
static var _see_through: Dictionary[ShaderMaterial, ShaderMaterial] = {}

## Paredes de adentro que se tapan a sí mismas tan poco que no hace falta transparentarlas.
const THIN_WALLS: Array[StringName] = [&"fence"]

var style: ComicStyle
var palette: ComicPalette
## Cuánta luz hay (1 de día). Lo usa el vacío, que no recibe la del sol.
var light_level: float = 1.0
## Lo que puede tapar a alguien, para OcclusionHelper.set_parts.
var parts: Array[OccluderPart] = []
var _ground: GroundWithGrass
var _inside: Rect2
var _area: Rect2
var _walls: Array[StaticBody3D] = []
var _rocks: Array[RockProp] = []
var _cracked: Array[CrackedRock] = []
var _tree_walls: Array[RoomWall] = []
var _room_walls: Array[RoomWall] = []
var _zones: Array[RoomZone] = []
var _webs: Array[RoomWeb] = []
var _watchers: Array[RoomProp] = []
var _stalls: Array[RoomStall] = []
## Modelos altos que conservan su dibujo (las carpas), pero también se transparentan.
var _tall_models: Array[Node3D] = []
## Árboles que se caen en medio de la pelea.
var _falling_trees: Array[RoomEventFeature] = []
## Cosas armadas con el material de roca del juego: columnas, muros del laberinto.
var _stone_things: Array[Node3D] = []
## Lo del grupo CARVED_GROUP.
var _carved: Array[Node3D] = []
## Rocas chicas de la decoración, tocones y plantas: {at, size}.
var _small_rocks: Array[Dictionary] = []
var _stumps: Array[Dictionary] = []
var _plants: Array[Transform3D] = []
## Lo que ya tiene su dibujo de acá (ids), para que ComicActors no lo toque.
var _owned: Dictionary[int, bool] = {}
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
## La sala: lo que aparezca acá adentro más tarde también es de este escenario.
var _pieces: Array[Node] = []
## Matas y flores: con menos calidad se dibujan menos.
var _grass: Array[MultiMesh] = []


## `pieces`: de dónde salen las rocas y los árboles. `inside`: el piso entre las paredes (afuera va más
## oscuro). `area`: hasta dónde hay pasto.
func build(new_style: ComicStyle, ground: GroundWithGrass, walls: Array[StaticBody3D], pieces: Array[Node],
		inside: Rect2, area: Rect2, new_palette: ComicPalette = null) -> void:
	style = new_style
	palette = new_palette if new_palette != null else style.palette_for(0, false)
	palette.apply()
	_ground = ground
	_walls = walls
	_inside = inside
	_area = area
	_pieces = pieces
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
	for wall: RoomWall in _room_walls:
		_build_room_wall(wall)
	for zone: RoomZone in _zones:
		_build_zone(zone)
	for prop: RoomProp in _watchers:
		_build_watcher(prop)
	for stall: RoomStall in _stalls:
		_build_guest(stall._visual, _meshes_of(stall._visual), true)
	for model: Node3D in _tall_models:
		_build_tall_model(model)
	for event: RoomEventFeature in _falling_trees:
		_build_falling_tree(event)
	for thing: Node3D in _stone_things:
		_build_stone_thing(thing)
	for thing: Node3D in _carved:
		_build_carved(thing)
	_build_small_things()
	_build_grass()
	_build_pebbles()
	for mesh: Node3D in _game_meshes:
		_owned[mesh.get_instance_id()] = true
	_apply_quality(GameSettings.current_preset)
	Events.quality_changed.connect(_apply_quality)
	get_tree().node_added.connect(_on_node_added)


## Paredes que aparecen con la pelea empezada: el árbol caído y los escombros de la torre.
func _on_node_added(node: Node) -> void:
	if node is RoomWall and _pieces.any(func(piece: Variant) -> bool:
			return is_instance_valid(piece) and (piece as Node).is_ancestor_of(node)):
		_build_late_wall.call_deferred(node.get_instance_id())


## Al final del cuadro, cuando la pared ya está en su lugar.
func _build_late_wall(id: int) -> void:
	var wall := instance_from_id(id) as RoomWall
	if wall == null or not wall.is_inside_tree() or is_queued_for_deletion():
		return
	var game_meshes: int = _game_meshes.size()
	_small_rocks.clear()
	_stumps.clear()
	_build_room_wall(wall)
	_build_small_things()
	for mesh: Node3D in _game_meshes.slice(game_meshes):
		_owned[mesh.get_instance_id()] = true
		mesh.visible = not visible


## Muestra este escenario o el del juego.
func set_shown(value: bool) -> void:
	visible = value
	for guest: Variant in _guests:
		if is_instance_valid(guest):
			(guest as Node3D).visible = value
	for mesh: Variant in _game_meshes:
		if is_instance_valid(mesh):
			(mesh as Node3D).visible = not value


## Algo más del juego que no se tiene que ver con este escenario.
func hide_in_comic(mesh: Node3D) -> void:
	_game_meshes.append(mesh)
	_owned[mesh.get_instance_id()] = true
	mesh.visible = not visible


## Vuelve a mostrar el escenario del juego y se borra.
func remove() -> void:
	set_shown(false)
	for guest: Variant in _guests:
		if is_instance_valid(guest):
			(guest as Node3D).queue_free()
	queue_free()


## Una malla de muestra por cada material transparente que usa la sala.
func see_through_samples() -> Dictionary[Material, Mesh]:
	var result: Dictionary[Material, Mesh] = {}
	for part: OccluderPart in parts:
		for i: int in part.geometries.size():
			var instance := part.geometries[i] as MeshInstance3D
			if instance != null and part._see_through[i] != null and not result.has(part._see_through[i]):
				result[part._see_through[i]] = instance.mesh
	return result


## ¿Esta malla del juego ya tiene su versión acá?
func owns(mesh: Node) -> bool:
	return _owned.has(mesh.get_instance_id())


# --- Qué hay en la sala ---

func _collect(root: Node) -> void:
	for node: Node in root.find_children("*", "Node3D", true, false):
		if node is RockProp:
			_rocks.append(node)
			_block_circle((node as RockProp).global_position, maxf(node.size.x, node.size.z) * 0.45)
			_hide_meshes(node)
		elif node is CrackedRock:
			if (node as CrackedRock).is_broken():
				continue  # al volver de un desafío puede estar rota, y ya no tiene dibujo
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
		elif node is RoomWall:
			_room_walls.append(node)
			_block_box(node.global_transform * AABB(Vector3(-node.size.x, 0, -node.size.z) * 0.5, node.size))
		elif node is RoomZone:
			_zones.append(node)
		elif node is RoomWeb:
			_webs.append(node)
		elif node is RoomEventFeature:
			if node.kind == &"tree" and (node as RoomEventFeature).standing_piece() != null:
				_falling_trees.append(node)
				_block_circle(node.global_position, 1.0)
		elif node is RoomProp and (node as RoomProp).is_watcher():
			_watchers.append(node)
			_block_circle(node.global_position, 1.3 if node.kind == &"giant_eye" else 0.7)
		elif node.is_in_group(CARVED_GROUP):
			_carved.append(node)
		elif node is RoomStall:
			_stalls.append(node)
			_block_box(node.global_transform * AABB(Vector3(-node.size.x, 0, -node.size.z) * 0.5, node.size))
		elif node.scene_file_path.get_file().begins_with("tent"):
			_tall_models.append(node)
		elif node.scene_file_path.begins_with(RoomDecor.NATURE.get_base_dir()):
			_collect_nature(node as Node3D)
		elif node is MeshInstance3D and _is_stone(node) and not node.get_parent() is RockProp \
				and not node.get_parent() is RoomZone and not node.get_parent().is_in_group(CARVED_GROUP) and not _stone_things.has(node.get_parent()):
			_stone_things.append(node.get_parent())


func _is_stone(mesh: MeshInstance3D) -> bool:
	return ComicBaker.material_of(mesh) == RoomDecor.STONE


## Naturaleza de KayKit: pinos, tocones, rocas chicas y plantas.
func _collect_nature(model: Node3D) -> void:
	var id: String = model.scene_file_path.get_file().get_basename()
	if id.begins_with("tree") and not id.ends_with("_cut"):
		_collect_pines(model, id)
		return
	_game_meshes.append(model)
	for mesh: MeshInstance3D in _meshes_of(model):
		_game_meshes.append(mesh)
		if id.begins_with("waterplant"):
			_plants.append(Transform3D(Basis(Vector3.UP, model.rotation.y), model.global_position))
			continue
		var box: AABB = mesh.mesh.get_aabb()
		var size: Vector3 = box.size * mesh.global_basis.get_scale()
		var at := Transform3D(mesh.global_basis.orthonormalized(), mesh.global_transform * Vector3(box.get_center().x, 0, box.get_center().z))
		at.origin.y = 0.0
		(_stumps if id.begins_with("tree") else _small_rocks).append({"at": at, "size": size})
		_block_circle(at.origin, maxf(size.x, size.z) * 0.4)


func _meshes_of(node: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	result.assign(node.find_children("*", "MeshInstance3D", true, false))
	return result


func _collect_pines(model: Node3D, id: String) -> void:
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


func _block_box(box: AABB) -> void:
	_boxes.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(0.1))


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
	for zone: RoomZone in _zones:
		if zone.kind != &"grass" and zone.covers(at):
			return true
	for web: RoomWeb in _webs:
		if web.contains(at):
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
	material.set_shader_parameter("outside_shade", palette.outside_shade)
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
	_build_big_tree(tree.global_transform, tree.size, rng)


func _build_big_tree(at: Transform3D, size: Vector3, rng: RandomNumberGenerator, host: Node3D = null) -> void:
	_add_mesh(ComicMeshes.trunk(size, rng), _material("wood"), at, host)
	_build_crown(ComicMeshes.crown_masses(size, rng), at, rng, host)


func _build_crown(masses: Array[Vector4], at: Transform3D, rng: RandomNumberGenerator, host: Node3D = null) -> void:
	var crown: OccluderPart = _add_crown(ComicMeshes.crown(masses, LEAVES_PER_METER, rng), at, host)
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


func _add_crown(mesh: ArrayMesh, at: Transform3D, host: Node3D = null) -> OccluderPart:
	var crown := OccluderPart.new()
	_add_shadow(mesh, at, "leaves", host)
	_add_covering(crown, mesh, "leaves", at, host)
	parts.append(crown)
	return crown


# --- Paredes de adentro, puestos y columnas ---

## Paredes de las salas hechas a mano. Los muros de piedra se arman con los bloques de siempre; el
## resto se talla a partir de lo que dibujó el juego.
func _build_room_wall(wall: RoomWall) -> void:
	_hide_meshes(wall)
	var size: Vector3 = wall.size
	if wall.style in [&"ruin", &"low"]:
		var at: Transform3D = wall.global_transform
		if size.z > size.x:
			size = Vector3(size.z, size.y, size.x)
			at = at.rotated_local(Vector3.UP, PI * 0.5)
		var rng: RandomNumberGenerator = _rng(hash(wall.global_position))
		var sections: Array[ArrayMesh] = ComicMeshes.block_wall(size, style.wall_section, rng,
				0.55 if wall.style == &"ruin" else 0.7, wall.style == &"ruin")
		_place_sections(sections, "wall", at)
		if wall.style == &"ruin":
			_drop_rubble(at, size, rng)
		return
	var meshes: Array[MeshInstance3D] = _meshes_of(wall).filter(func(m: MeshInstance3D) -> bool: return not m.has_meta(&"leaves"))
	if not wall.leaves.is_empty():
		_build_crown(wall.leaves, wall.global_transform, _rng(hash(wall.global_position) + 3))
	_place_sections(_carve(meshes, wall.global_transform, size.x >= size.z, _rng(hash(wall.global_position))),
			"piece", wall.global_transform, not wall.style in THIN_WALLS)


## Un tramo por malla. Cada uno se transparenta solo.
func _place_sections(sections: Array[ArrayMesh], material_name: String, at: Transform3D, covers: bool = true,
		host: Node3D = null) -> void:
	for mesh: ArrayMesh in sections:
		if mesh.get_surface_count() == 0:
			continue
		if not covers:
			_add_mesh(mesh, _material(material_name), at, host)
			continue
		var part := OccluderPart.new()
		_add_shadow(mesh, at, "rock", host)
		_add_covering(part, mesh, material_name, at, host)
		part.add_box(at * mesh.get_aabb())
		parts.append(part)


## Talla las mallas del juego en tramos a lo largo de x (o de z).
func _carve(meshes: Array[MeshInstance3D], at: Transform3D, along_x: bool, rng: RandomNumberGenerator,
		one_piece: bool = false) -> Array[ArrayMesh]:
	var to_local: Transform3D = at.affine_inverse()
	var height: float = 0.5
	for instance: MeshInstance3D in meshes:
		height = maxf(height, (to_local * instance.global_transform * instance.mesh.get_aabb()).end.y)
	var builders: Dictionary[int, ComicMeshes.Builder] = {}
	for instance: MeshInstance3D in meshes:
		if not ComicBaker.can_bake(instance):
			continue
		var place: Transform3D = to_local * instance.global_transform
		var middle: Vector3 = place * instance.mesh.get_aabb().get_center()
		var section: int = 0 if one_piece else floori((middle.x if along_x else middle.z) / style.wall_section)
		if not builders.has(section):
			builders[section] = ComicBaker.painted_builder()
		ComicBaker.add(builders[section], instance, place, height, rng)
	var result: Array[ArrayMesh] = []
	for builder: ComicMeshes.Builder in builders.values():
		result.append(builder.commit())
	return result


## Escombros al pie de un muro roto.
func _drop_rubble(at: Transform3D, size: Vector3, rng: RandomNumberGenerator) -> void:
	for i: int in int(size.x / 1.3):
		var side: float = (size.z * 0.5 + rng.randf_range(0.15, 0.55)) * (1.0 if rng.randf() < 0.65 else -1.0)
		var spot := Vector3(rng.randf_range(-size.x * 0.5, size.x * 0.5), 0, side)
		_small_rocks.append({"at": at * Transform3D(Basis(Vector3.UP, rng.randf() * TAU), spot),
				"size": Vector3(rng.randf_range(0.4, 0.75), rng.randf_range(0.22, 0.4), rng.randf_range(0.35, 0.6))})


## Algo que se puede romper o mover: su dibujo tallado cuelga de `host`.
func _build_guest(host: Node3D, meshes: Array[MeshInstance3D], covers: bool) -> void:
	var baked: Array[MeshInstance3D] = meshes.filter(func(m: MeshInstance3D) -> bool: return ComicBaker.can_bake(m))
	if baked.is_empty():
		return
	var at: Transform3D = host.global_transform
	var mesh: ArrayMesh = _carve(baked, at, true, _rng(hash(host.global_position)), true)[0]
	for instance: MeshInstance3D in baked:
		_game_meshes.append(instance)
	if not covers:
		_add_mesh(mesh, _material("piece"), at, host)
		return
	var part := OccluderPart.new()
	_add_shadow(mesh, at, "rock", host)
	_add_covering(part, mesh, "piece", at, host)
	part.add_box(at * mesh.get_aabb())
	parts.append(part)


## Las mallas sueltas van todas juntas. Lo que está en su propio nodo (el Bombo, que late), aparte y
## colgado de él.
func _build_carved(thing: Node3D) -> void:
	var still: Array[MeshInstance3D] = []
	for child: Node in thing.get_children():
		if child is MeshInstance3D:
			still.append(child)
		elif child is Node3D and not _meshes_of(child).is_empty():
			_build_guest(child, _meshes_of(child), true)
	_build_guest(thing, still, true)


## Columnas y muros del laberinto: bloques de piedra o tambores apilados.
func _build_stone_thing(thing: Node3D) -> void:
	for instance: MeshInstance3D in _meshes_of(thing):
		if not _is_stone(instance):
			continue
		_game_meshes.append(instance)
		var rng: RandomNumberGenerator = _rng(hash(instance.global_position))
		var at: Transform3D = instance.global_transform
		var box: AABB = at * instance.mesh.get_aabb()
		var part := OccluderPart.new()
		var mesh: ArrayMesh
		var material_name: String = "wall"
		if instance.mesh is BoxMesh:
			var size: Vector3 = (instance.mesh as BoxMesh).size
			at = at.translated_local(Vector3.DOWN * size.y * 0.5)
			if size.z > size.x:
				size = Vector3(size.z, size.y, size.x)
				at = at.rotated_local(Vector3.UP, PI * 0.5)
			if size.x > style.wall_section * 1.5:
				# Larga: se transparenta el tramo que tapa, no toda entera.
				_place_sections(ComicMeshes.block_wall(size, style.wall_section, rng, 0.7), "wall", at, true, thing)
				_block_box(box)
				continue
			mesh = ComicMeshes.merge(ComicMeshes.block_wall(size, maxf(size.x, 1.0), rng, 0.7))
		elif instance.mesh is CylinderMesh:
			at = at.translated_local(Vector3.DOWN * (instance.mesh as CylinderMesh).height * 0.5)
			mesh = ComicMeshes.column(instance.mesh as CylinderMesh, rng)
			material_name = "rock"
		else:
			var half: Vector3 = box.size * 0.5
			at = Transform3D(Basis.IDENTITY, Vector3(box.get_center().x, maxf(box.position.y, 0.0), box.get_center().z))
			mesh = ComicMeshes.rock(Vector3(half.x * 2.0, box.end.y * 0.95, half.z * 2.0), rng)
			material_name = "rock"
		_add_shadow(mesh, at, "rock", thing)
		_add_covering(part, mesh, material_name, at, thing)
		part.add_box(box)
		parts.append(part)
		_block_box(box)


## Solo le suma la transparencia: el color se lo cambia ComicActors.
func _build_tall_model(model: Node3D) -> void:
	var part := OccluderPart.new()
	for mesh: MeshInstance3D in _meshes_of(model):
		part.add_geometry(mesh)
		part.add_box(mesh.global_transform * mesh.mesh.get_aabb())
	part.follow(model)
	parts.append(part)


## El árbol que se cae: cuelga del nodo que el juego inclina, y su transparencia lo sigue.
func _build_falling_tree(event: RoomEventFeature) -> void:
	var tree: Node3D = event.standing_piece()
	_hide_meshes(tree)
	_build_big_tree(tree.global_transform, Vector3(2.0, event.height * 0.72, 2.0), _rng(hash(event.global_position)), tree)


## Árboles con ojo: el árbol es cómic y el ojo, que el juego enciende, sigue siendo el suyo.
func _build_watcher(prop: RoomProp) -> void:
	for instance: MeshInstance3D in _meshes_of(prop):
		if instance == prop._eye:
			break  # el ojo y la pupila van después del árbol
		_game_meshes.append(instance)
	var size := Vector3(3.0, 5.5, 3.0) if prop.kind == &"giant_eye" else Vector3(1.4, 3.2, 1.4)
	_build_big_tree(prop.global_transform, size, _rng(hash(prop.global_position)), prop)


## Rocas chicas y tocones de la decoración. No tapan a nadie.
func _build_small_things() -> void:
	var rng: RandomNumberGenerator = _rng(61)
	for rock: Dictionary in _small_rocks:
		var size: Vector3 = rock["size"]
		var mesh: ArrayMesh = ComicMeshes.rock(size, rng)
		if size.y < 1.0:
			_add_mesh(mesh, _material("rock"), rock["at"])
			continue
		var part := OccluderPart.new()
		_add_shadow(mesh, rock["at"])
		_add_covering(part, mesh, "rock", rock["at"])
		part.add_ellipsoid(rock["at"], Vector3(size.x * 0.5, size.y, size.z * 0.5))
		parts.append(part)
	for stump: Dictionary in _stumps:
		_add_mesh(ComicMeshes.stump(stump["size"], rng), _material("wood"), stump["at"])


# --- Agua, barro, vacío y pasto alto ---

func _build_zone(zone: RoomZone) -> void:
	_hide_meshes(zone)
	var rng: RandomNumberGenerator = _rng(hash(zone.global_position) + 7)
	if zone.kind == &"grass":
		_build_tall_grass(zone, rng)
		return
	var stones: Array[Transform3D] = []
	var reeds: Array[Transform3D] = []
	for child: Node in zone.find_children("*", "GeometryInstance3D", true, false):
		var instance := child as MeshInstance3D
		if instance == null:
			reeds.append_array(_reed_spots(child as MultiMeshInstance3D, rng))
		elif instance.mesh is PlaneMesh:
			_build_zone_plane(instance)
		elif instance.mesh is SphereMesh:
			var radius: float = (instance.mesh as SphereMesh).radius
			var size := Vector3(instance.scale.x, 1.0, instance.scale.z) * radius * 2.3
			size.y = (instance.mesh as SphereMesh).height * 0.5 + instance.position.y
			var foot := Vector3(instance.global_position.x, 0, instance.global_position.z)
			stones.append(Transform3D(Basis(Vector3.UP, instance.rotation.y) * Basis.from_scale(size), foot))
	# Tres piedras de un metro que se repiten con otro tamaño y otro giro.
	var groups: Array[Array] = [[], [], []]
	for stone: Transform3D in stones:
		groups[rng.randi() % 3].append(stone)
	for i: int in groups.size():
		_add_scatter("BankStones", ComicMeshes.rock(Vector3.ONE, _rng(80 + i)), "rock", groups[i])
	_add_scatter("Reeds", ComicMeshes.tuft(4, rng), "grass", reeds, _plain_colors(reeds.size()))
	for bridge: Node in zone.get_children():
		if bridge is Node3D and bridge.get_child_count() > 3 and not bridge is StaticBody3D:
			var at: Transform3D = (bridge as Node3D).global_transform
			_place_sections(_carve(_meshes_of(bridge), at, true, rng, true), "piece", at, false)


func _build_zone_plane(plane: MeshInstance3D) -> void:
	var game: ShaderMaterial = plane.material_override
	var is_pit: bool = game.shader == RoomZone.PIT_SHADER
	var material: ShaderMaterial = _material("pit" if is_pit else "zone").duplicate()
	for key: String in ["size_m", "round_shape", "ledges", "ledge_count"] if is_pit \
			else ["mode", "zone_m", "plane_m", "round_shape", "islands", "island_count", "flow"]:
		material.set_shader_parameter(key, game.get_shader_parameter(key))
	if is_pit:
		material.set_shader_parameter("light_level", light_level)
	_add_mesh(plane.mesh, material, plane.global_transform).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## El juego pone siete hojas por matita: acá va una mata entera por cada siete.
func _reed_spots(blades: MultiMeshInstance3D, rng: RandomNumberGenerator) -> Array[Transform3D]:
	var spots: Array[Transform3D] = []
	for i: int in range(0, blades.multimesh.instance_count, 7):
		var at: Vector3 = blades.global_transform * blades.multimesh.get_instance_transform(i).origin
		var s: float = rng.randf_range(0.85, 1.2)
		spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(at.x, 0, at.z)))
	return spots


## Pasto alto: matas altas y anchas, bien pegadas y con otro tono, para que se lea dónde se esconden.
func _build_tall_grass(zone: RoomZone, rng: RandomNumberGenerator) -> void:
	var spots: Array[Transform3D] = []
	for i: int in int(zone.size.x * zone.size.y * 3.0):
		var at := Vector3(rng.randf_range(-0.5, 0.5) * zone.size.x, 0, rng.randf_range(-0.5, 0.5) * zone.size.y)
		# Las esquinas, redondeadas.
		var corner := Vector2(absf(at.x) / zone.size.x, absf(at.z) / zone.size.y) * 2.0
		if corner.length() > 1.25:
			continue
		var s: float = rng.randf_range(0.8, 1.15)
		spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), zone.global_transform * at))
	for i: int in 2:
		var half: Array[Transform3D] = spots.slice(i * spots.size() / 2, (i + 1) * spots.size() / 2)
		_add_scatter("TallGrass", ComicMeshes.tuft(5, rng), "tall_grass", half, _plain_colors(half.size(), rng))


func _plain_colors(count: int, rng: RandomNumberGenerator = null) -> Array[Color]:
	var colors: Array[Color] = []
	for i: int in count:
		var tint: float = rng.randf_range(0.88, 1.1) if rng != null else 1.0
		colors.append(Color(tint, tint, tint))
	return colors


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
	for stump: Dictionary in _stumps:
		_ring_clumps(clumps, (stump["at"] as Transform3D).origin, 0.5, rng)
	for wall: Rect2 in _boxes:
		_edge_clumps(clumps, wall, rng)
	var loose: int = roundi(style.loose_clumps * palette.grass_amount * _area.get_area() / 100.0)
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
	transforms[1].append_array(_plants)
	for clump: Vector3 in clumps:
		# Cada manchón tiene su forma principal, así no son todos iguales.
		var main: int = [0, 0, 1, 2][rng.randi() % 4]
		for i: int in int((4.0 + clump.z * 9.0) * palette.grass_amount):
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
		if rng.randf() > style.flower_chance * palette.flower_amount or not _inside.has_point(Vector2(clump.x, clump.y)):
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


## `host`: de qué cuelga. Sin eso, del escenario; con eso, se mueve y se rompe con esa cosa.
func _add_mesh(mesh: Mesh, material: Material, at: Transform3D, host: Node3D = null) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	(host if host != null else self).add_child(instance)
	instance.global_transform = at
	if host != null:
		_guests.append(instance)
	return instance


## Lo que puede tapar va dos veces: lo que se ve, que se transparenta, y una copia que solo da sombra
## y no cambia nunca.
func _add_covering(part: OccluderPart, mesh: Mesh, material_name: String, at: Transform3D,
		host: Node3D = null) -> void:
	var instance: MeshInstance3D = _add_mesh(mesh, _material(material_name), at, host)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if host != null:
		part.follow(host)
	part.add_geometry(instance, _see_through_material(_material(material_name), material_name == "leaves"))


func _add_shadow(mesh: Mesh, at: Transform3D, material_name: String = "rock", host: Node3D = null) -> void:
	var instance: MeshInstance3D = _add_mesh(mesh, _material(material_name), at, host)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


static func _material(material_name: String) -> ShaderMaterial:
	# Se guardan: si nadie los usa, Godot los suelta y se pierden los colores del lugar.
	if not _materials.has(material_name):
		_materials[material_name] = load(MATERIALS % material_name)
	return _materials[material_name]


## El material y, si existe, su copia para cuando está transparente.
static func materials_of(material_name: String) -> Array[ShaderMaterial]:
	var solid: ShaderMaterial = _material(material_name)
	var result: Array[ShaderMaterial] = [solid]
	if _see_through.has(solid):
		result.append(_see_through[solid].next_pass as ShaderMaterial)
	return result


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
