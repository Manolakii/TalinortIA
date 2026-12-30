class_name SkyPlatform
extends Node3D
## Una plataforma de la ciudad (prototipo del Stage 2). Se arma de a pedacitos con build_step(), para
## poder hacerlo mientras viajan, sin pantalla de carga. Hay dos: 0 = rectangular, 1 = con un ala al este.

## Las salidas (nave a la izquierda, puente a la derecha) y las entradas están siempre en estas x.
const SHIP_X := -9.0
const BRIDGE_X := 9.0
const GATE := 4.0
## Cubierta de las lanchas de refuerzos.
const BOAT := Vector2(4.5, 5.0)

var kind: int = 0
var config: SkyPrototypeConfig
## Lo que puede tapar a alguien, para OcclusionHelper (se llena al quedar en su lugar).
var parts: Array[OccluderPart] = []
var _steps: Array[Callable] = []
var _rng := RandomNumberGenerator.new()
## Contenedores: [malla, caja].
var _tall: Array[Array] = []
## Portones por lugar (x, -1 = norte / 1 = sur).
var _gates: Dictionary[Vector2i, StaticBody3D] = {}
## Lo que trae esta plataforma para después: se arma junto con ella y queda escondido.
var ship: SkyShip
var bridge: SkyBridge
var _boats: Array[Node3D] = []


func setup(which: int, settings: SkyPrototypeConfig, seed_value: int) -> void:
	kind = which % 2
	config = settings
	_rng.seed = seed_value
	SkyBuild.moves_freely(self)
	_plan()


# --- La forma (coordenadas de la plataforma; norte = z negativo) ---

func floors() -> Array[Rect2]:
	if kind == 0:
		return [Rect2(-17, -11, 34, 22)]
	return [Rect2(-14, -12, 28, 24), Rect2(13.5, -8, 8, 13)]


func north() -> float:
	return -11.0 if kind == 0 else -12.0


func south() -> float:
	return 11.0 if kind == 0 else 12.0


## Contenedores y kiosco: [centro, tamaño].
func blocks() -> Array[AABB]:
	if kind == 0:
		return [_block(-10.5, 3.5, 5.0, 2.2), _block(10.0, -3.5, 2.2, 5.0), _block(1.5, -7.0, 3.6, 2.0)]
	return [_block(-8.0, -3.0, 2.2, 5.0), _block(5.5, 4.0, 2.2, 5.0), _block(3.0, -6.0, 5.0, 2.2),
			_block(17.5, -5.5, 3.0, 2.0)]


func _block(x: float, z: float, wide: float, deep: float) -> AABB:
	return AABB(Vector3(x - wide * 0.5, 0.0, z - deep * 0.5), Vector3(wide, 2.1, deep))


## Barandas: [desde, hasta]. Lo que falta son los huecos por donde te podés caer.
func rails() -> Array[Array]:
	var n: float = north()
	var s: float = south()
	var ship_a: float = SHIP_X - GATE * 0.5
	var ship_b: float = SHIP_X + GATE * 0.5
	var bridge_a: float = BRIDGE_X - GATE * 0.5
	var bridge_b: float = BRIDGE_X + GATE * 0.5
	var w: float = 17.0 if kind == 0 else 14.0
	var list: Array[Array] = [
		[Vector2(-w, n), Vector2(ship_a, n)], [Vector2(ship_b, n), Vector2(-2.5, n)],
		[Vector2(2.5, n), Vector2(bridge_a, n)], [Vector2(bridge_b, n), Vector2(w, n)],
		[Vector2(-w, s), Vector2(ship_a, s)], [Vector2(ship_b, s), Vector2(bridge_a, s)],
		[Vector2(bridge_b, s), Vector2(w, s)], [Vector2(-w, n), Vector2(-w, -3.0)], [Vector2(-w, 2.5), Vector2(-w, s)]]
	if kind == 0:
		list.append_array([[Vector2(w, n), Vector2(w, -3.0)], [Vector2(w, 2.5), Vector2(w, s)]])
	else:
		list.append_array([[Vector2(w, n), Vector2(w, -8.0)], [Vector2(w, 5.0), Vector2(w, s)],
				[Vector2(w, -8.0), Vector2(21.5, -8.0)], [Vector2(21.5, -8.0), Vector2(21.5, -3.5)],
				[Vector2(21.5, 1.0), Vector2(21.5, 5.0)], [Vector2(w, 5.0), Vector2(21.5, 5.0)]])
	return list


## Dónde esperan los de la primera tanda: [lugar, cuántos, qué hacen].
func posts() -> Array[Array]:
	return [[Vector3(-5.5, 0, -5.0), 3, &"camp"], [Vector3(6.0, 0, 0.5), 3, &"camp"], [Vector3(-3.0, 0, 0.5), 2, &"guard"]]


## Dónde atracan las lanchas (centro de la lancha), una de cada lado.
func boat_spots() -> Array[Vector3]:
	return [Vector3(-19.2, 0, -0.25), Vector3(19.2, 0, -0.25)] if kind == 0 \
			else [Vector3(-16.2, 0, -0.25), Vector3(23.7, 0, -1.25)]


# --- Armado de a poco ---

func _plan() -> void:
	for rect: Rect2 in floors():
		var rows: int = roundi(rect.size.y / 3.0)
		for row: int in rows:
			_steps.append(_floor_row.bind(rect, row, rows))
		_steps.append(_hull.bind(rect))
	for list: Array[Array] in _in_groups(rails(), 3):
		_steps.append(_rails.bind(list))
	for i: int in blocks().size():
		_steps.append(_container.bind(i))
	_steps.append(_details)
	for side: int in [-1, 1]:
		_steps.append(close_gate.bind(SHIP_X, side))
		_steps.append(close_gate.bind(BRIDGE_X, side))
	if kind == 1:
		_steps.append(_tower)
	for i: int in boat_spots().size():
		_steps.append(_boat.bind(i))
	_steps.append(_exits)


func _in_groups(list: Array[Array], size: int) -> Array:
	var result: Array = []
	for i: int in range(0, list.size(), size):
		var group: Array[Array] = list.slice(i, i + size)
		result.append(group)
	return result


func is_built() -> bool:
	return _steps.is_empty()


## Hace un pedacito. true = ya no falta nada.
func build_step() -> bool:
	if not _steps.is_empty():
		(_steps.pop_front() as Callable).call()
	return _steps.is_empty()


func build_now() -> void:
	while not build_step():
		pass


func _floor_row(rect: Rect2, row: int, rows: int) -> void:
	var builder := ComicBaker.painted_builder()
	var columns: int = roundi(rect.size.x / 3.5)
	var tile := Vector2(rect.size.x / columns, rect.size.y / rows)
	for i: int in columns:
		var edge: bool = row == 0 or row == rows - 1 or i == 0 or i == columns - 1
		var color: Color = config.trim_color.lerp(config.floor_color, 0.55) if edge \
				else (config.floor_color if (i + row) % 2 == 0 else config.floor_alt_color)
		SkyBuild.box(builder, Vector3(tile.x, 0.09, tile.y), Vector3(rect.position.x + (i + 0.5) * tile.x, -0.045,
				rect.position.y + (row + 0.5) * tile.y), color, _rng)
	SkyBuild.mesh(self, builder, false)


## El casco de abajo: tres cuerpos cada vez más angostos.
func _hull(rect: Rect2) -> void:
	var builder := ComicBaker.painted_builder()
	var center := Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	var y: float = -0.09
	for layer: Vector2 in [Vector2(1.0, 0.9), Vector2(0.8, 1.6), Vector2(0.45, 2.6)]:
		SkyBuild.box(builder, Vector3(rect.size.x * layer.x + (0.7 if layer.x == 1.0 else 0.0), layer.y,
				rect.size.y * layer.x + (0.7 if layer.x == 1.0 else 0.0)), center + Vector3(0, y - layer.y * 0.5 - 0.02, 0),
				config.hull_color, _rng)
		y -= layer.y
	SkyBuild.mesh(self, builder, false)


func _rails(list: Array[Array]) -> void:
	var builder := ComicBaker.painted_builder()
	for rail: Array in list:
		SkyBuild.rail(self, builder, rail[0], rail[1], config.trim_color, _rng)
	SkyBuild.mesh(self, builder)


func _container(index: int) -> void:
	var box: AABB = blocks()[index]
	var builder := ComicBaker.painted_builder()
	var color: Color = config.container_colors[index % config.container_colors.size()]
	SkyBuild.box(builder, box.size - Vector3(0.1, 0.1, 0.1), box.get_center(), color, _rng)
	# Nervaduras y esquinas.
	var long_x: bool = box.size.x > box.size.z
	var ribs: int = 5
	for i: int in ribs:
		var k: float = (i + 0.5) / ribs - 0.5
		var size := Vector3(0.16, box.size.y, box.size.z + 0.06) if long_x else Vector3(box.size.x + 0.06, box.size.y, 0.16)
		SkyBuild.box(builder, size, box.get_center() + (Vector3(k * box.size.x, 0, 0) if long_x else Vector3(0, 0, k * box.size.z)),
				color.darkened(0.18), _rng)
	var mesh: MeshInstance3D = SkyBuild.mesh(self, builder)
	SkyBuild.wall(self, box.size, box.get_center()).add_to_group(&"wind_cover")
	_tall.append([mesh, box])


## Cajas sueltas contra las barandas y faroles.
func _details() -> void:
	var builder := ComicBaker.painted_builder()
	var w: float = 15.6 if kind == 0 else 12.6
	for corner: Vector2 in [Vector2(-w, north() + 1.5), Vector2(w, south() - 1.5), Vector2(-w, south() - 1.5)]:
		var size: float = _rng.randf_range(0.9, 1.2)
		SkyBuild.box(builder, Vector3.ONE * size, Vector3(corner.x, size * 0.5, corner.y), config.container_colors[1], _rng)
		SkyBuild.wall(self, Vector3.ONE * size, Vector3(corner.x, size * 0.5, corner.y))
	for x: float in [SHIP_X - GATE * 0.5, SHIP_X + GATE * 0.5, BRIDGE_X - GATE * 0.5, BRIDGE_X + GATE * 0.5]:
		SkyBuild.box(builder, Vector3(0.36, 1.5, 0.36), Vector3(x, 0.75, north()), config.hull_color, _rng)
	SkyBuild.mesh(self, builder)


## Los portones arrancan todos cerrados. `side`: -1 = norte, 1 = sur.
func close_gate(x: float, side: int) -> void:
	var key := Vector2i(int(x), side)
	if _gates.has(key):
		return
	var builder := ComicBaker.painted_builder()
	SkyBuild.box(builder, Vector3(GATE - 0.4, 0.12, 0.16), Vector3(0, 0.5, 0), config.container_colors[1], _rng)
	SkyBuild.box(builder, Vector3(GATE - 0.4, 0.12, 0.16), Vector3(0, 0.85, 0), config.container_colors[1], _rng)
	var body: StaticBody3D = SkyBuild.wall(self, Vector3(GATE, 2.0, 0.3), Vector3(x, 1.0, north() if side < 0 else south()))
	var mesh: MeshInstance3D = SkyBuild.mesh(body, builder)
	mesh.position.y = -1.0
	_gates[key] = body


func open_gate(x: float, side: int) -> void:
	var key := Vector2i(int(x), side)
	if _gates.has(key):
		_gates[key].queue_free()
		_gates.erase(key)


# --- Lo que viene después de la pelea, y los refuerzos ---

func ship_spot() -> Vector3:
	return Vector3(SHIP_X, 0.0, north() - SkyShip.DECK.y * 0.5)


func _exits() -> void:
	ship = SkyShip.new()
	ship.visible = false
	ship.position = ship_spot() + SkyShip.AWAY
	add_child(ship)
	ship.setup(config)
	bridge = SkyBridge.new()
	bridge.visible = false
	bridge.position = Vector3(BRIDGE_X, 0.0, north())
	add_child(bridge)
	bridge.setup(config)


## Lancha con refuerzos: una cubierta chica, escondida hasta que hace falta.
func _boat(index: int) -> void:
	var boat := Node3D.new()
	SkyBuild.moves_freely(boat)
	var builder := ComicBaker.painted_builder()
	SkyBuild.box(builder, Vector3(BOAT.x, 0.12, BOAT.y), Vector3(0, -0.06, 0), config.container_colors[1], _rng)
	SkyBuild.box(builder, Vector3(BOAT.x * 0.85, 0.7, BOAT.y * 0.85), Vector3(0, -0.5, 0), config.hull_color, _rng)
	SkyBuild.mesh(boat, builder, false)
	boat.visible = false
	boat.position = boat_spots()[index] + Vector3(0, -30, 0)
	add_child(boat)
	_boats.append(boat)


func bring_boats() -> void:
	for i: int in _boats.size():
		var at: Vector3 = boat_spots()[i]
		_boats[i].visible = true
		var tween: Tween = _boats[i].create_tween()
		tween.tween_property(_boats[i], "position", at, config.boat_seconds) \
				.from(at + Vector3(signf(at.x) * 16.0, -5.0, 0)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func world_boats() -> Array[Rect2]:
	var result: Array[Rect2] = []
	for at: Vector3 in boat_spots():
		result.append(Rect2(Vector2(at.x + position.x, at.z + position.z) - BOAT * 0.5, BOAT))
	return result


## La torre de Fadied, pegada al norte: con esta cámara se ve la pared, no la punta.
func _tower() -> void:
	var tower := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = 17.0
	shape.bottom_radius = 24.0
	shape.height = 120.0
	shape.radial_segments = 10
	shape.rings = 0
	tower.mesh = shape
	tower.material_override = SkyCity.building_material(config, true)
	tower.position = Vector3(6, -52, north() - 28.0)
	tower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tower)


# --- En su lugar ---

func world_floors() -> Array[Rect2]:
	var result: Array[Rect2] = []
	for rect: Rect2 in floors():
		result.append(Rect2(rect.position + Vector2(position.x, position.z), rect.size))
	return result


func world_blocks() -> Array[Rect2]:
	var result: Array[Rect2] = []
	for box: AABB in blocks():
		result.append(Rect2(box.position.x + position.x, box.position.z + position.z, box.size.x, box.size.z))
	return result


func make_parts() -> Array[OccluderPart]:
	if parts.is_empty():
		for tall: Array in _tall:
			var part := OccluderPart.new()
			part.add_geometry(tall[0], ComicScenery._see_through_material(SkyBuild.paint(), false))
			part.add_box(AABB((tall[1] as AABB).position + position, (tall[1] as AABB).size))
			parts.append(part)
	return parts
