class_name NightVeil
extends Node3D
## Variante "de noche" de las salas (2026-12-09, pedido del grupo): antorchas en los puestos de los
## enemigos y en la entrada, cada jugador lleva una luz chica, y los enemigos que no están cerca de
## ninguna luz no se ven (sus avisos de ataque sí, siempre: si no, no se pueden esquivar).
## La luz del escenario la pone la sala (night_light en los datos).

const TORCH_COLOR := Color(1.0, 0.74, 0.42)
const PLAYER_LIGHT_COLOR := Color(0.78, 0.84, 1.0)
const CHECK_EVERY := 0.12
const MAX_TORCHES := 8
## Las puertas del norte (izquierda, medio, derecha y Desafío), cuánto lugar se les deja a los costados y
## hasta dónde llega su cartel.
const DOORS_X: Array[float] = [-7.0, 0.0, 7.0, 14.0]
const DOOR_ROOM := 3.3
const DOOR_FRONT_Z := -6.5

var torch_radius: float = 7.5
var player_radius: float = 6.5
var _torches: Array[Vector3] = []
var _flames: Array[OmniLight3D] = []
var _player_lights: Array[OmniLight3D] = []
var _check: float = 0.0
var _time: float = 0.0


func setup(config: StageRoomsConfig, template: RoomTemplate) -> void:
	torch_radius = config.night_torch_radius
	player_radius = config.night_player_radius
	var spots: Array[Vector3] = [Vector3(-5.0, 0, 11.5), Vector3(5.0, 0, 11.5)]
	for post: RoomPost in template.posts():
		if spots.size() >= MAX_TORCHES:
			break
		# Al costado del puesto, no en el medio del grupo.
		spots.append(clear_of_doors(post.position + Vector3(2.2 if post.position.x <= 0.0 else -2.2, 0.0, -1.2),
				template.rock_spots()))
	for spot: Vector3 in spots:
		_add_torch(spot)


## Si la antorcha cruzaría una puerta o su cartel, la corre al costado más cercano.
static func clear_of_doors(spot: Vector3, rocks: Array[Vector3] = []) -> Vector3:
	for door: float in DOORS_X:
		if absf(spot.x - door) >= DOOR_ROOM or spot.z > DOOR_FRONT_Z:
			continue
		var sides: Array[float] = [door + DOOR_ROOM, door - DOOR_ROOM]
		sides.sort_custom(func(a: float, b: float) -> bool: return absf(a - spot.x) < absf(b - spot.x))
		for x: float in sides:
			var moved := Vector3(x, spot.y, spot.z)
			if rocks.all(func(rock: Vector3) -> bool: return Vector2(rock.x - x, rock.z - spot.z).length() > 1.4):
				return moved
		return Vector3(sides[0], spot.y, spot.z)
	return spot


func _ready() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player := node as Node3D
		if player == null:
			continue
		var light := OmniLight3D.new()
		light.light_color = PLAYER_LIGHT_COLOR
		light.light_energy = 1.1
		light.omni_range = player_radius
		light.position.y = 2.4
		player.add_child(light)
		_player_lights.append(light)


func _exit_tree() -> void:
	for light: OmniLight3D in _player_lights:
		if is_instance_valid(light):
			light.queue_free()
	_player_lights.clear()
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		_set_seen(node as Enemy, true)


func _add_torch(spot: Vector3) -> void:
	var torch := Node3D.new()
	torch.position = spot
	add_child(torch)
	var pole := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.07
	cylinder.bottom_radius = 0.1
	cylinder.height = 1.9
	pole.mesh = cylinder
	pole.position.y = 0.95
	pole.material_override = Fx.flat_material(Color(0.28, 0.18, 0.1))
	torch.add_child(pole)
	var flame := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.17
	sphere.height = 0.42
	flame.mesh = sphere
	flame.position.y = 2.05
	flame.material_override = Fx.flat_material(Color(1.0, 0.8, 0.35), 4.0)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	torch.add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = TORCH_COLOR
	light.light_energy = 2.4
	light.omni_range = torch_radius
	light.position.y = 2.3
	torch.add_child(light)
	_flames.append(light)
	_torches.append(spot)


func _process(delta: float) -> void:
	_time += delta
	# Las antorchas titilan un poco.
	for i: int in _flames.size():
		_flames[i].light_energy = 2.4 + 0.35 * sin(_time * 9.0 + i * 1.7) + 0.2 * sin(_time * 23.0 + i)
	_check -= delta
	if _check > 0.0:
		return
	_check = CHECK_EVERY
	var lights: Array[Vector3] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player := node as Node3D
		if player != null:
			lights.append(player.global_position)
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy != null:
			_set_seen(enemy, is_lit(enemy.global_position, lights))


## ¿Se ve este punto? Cerca de una antorcha o de un jugador.
func is_lit(point: Vector3, players: Array[Vector3]) -> bool:
	var flat := Vector3(point.x, 0.0, point.z)
	for torch: Vector3 in _torches:
		if flat.distance_to(Vector3(torch.x, 0.0, torch.z)) <= torch_radius * 0.85:
			return true
	for player: Vector3 in players:
		if flat.distance_to(Vector3(player.x, 0.0, player.z)) <= player_radius:
			return true
	return false


## Esconde o muestra lo que se ve de un enemigo (cuerpo, carteles), menos sus avisos de ataque.
func _set_seen(enemy: Enemy, seen: bool) -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	for child: Node in enemy.get_children():
		var node := child as Node3D
		if node == null or node == enemy.telegraph or node is Telegraph:
			continue
		if node is VisualInstance3D or node == enemy.visual or node is Label3D:
			node.visible = seen
	if enemy.visual != null:
		enemy.visual.visible = seen
