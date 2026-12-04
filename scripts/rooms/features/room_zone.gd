class_name RoomZone
extends Node3D
## Zona del piso de una sala hecha a mano (2026-12-03). Un rectángulo (size, centrado en el nodo)
## o un círculo (radius > 0) con un comportamiento:
##   water: agua honda; no se puede pasar (como una pared baja).
##   ford: agua baja; se cruza, pero frena.
##   mud: barro; frena a todos, jugadores y enemigos.
##   void: vacío. Los enemigos que caen se pierden; los jugadores vuelven al borde con un poco
##         de daño. Los puentes (bridges) son franjas seguras por encima.
##   grass: pasto alto; esconde a los enemigos que esperan adentro hasta que te acercás.

const COLORS := {&"water": Color(0.16, 0.42, 0.52, 0.92), &"ford": Color(0.25, 0.52, 0.6, 0.75),
		&"mud": Color(0.33, 0.22, 0.11, 0.95), &"void": Color(0.02, 0.02, 0.02, 1.0)}
const TICK := 0.25
## Al caer al vacío: parte de la vida que se pierde.
const FALL_DAMAGE_RATIO := 0.12
## Pasto alto: a esta distancia de un jugador, el escondido se ve.
const GRASS_REVEAL := 4.5

@export var kind: StringName = &"mud"
@export var size: Vector2 = Vector2(6, 4)
@export var radius: float = 0.0
## Puentes sobre el vacío o el agua: rectángulos (x, z, ancho, largo) en coordenadas de la sala.
@export var bridges: Array[Rect2] = []

var _tick: float = 0.0
## Último lugar seguro de cada jugador (para volver del vacío).
var _safe: Dictionary = {}


func _ready() -> void:
	_build()


func contains(point: Vector3) -> bool:
	var local := Vector2(point.x - global_position.x, point.z - global_position.z)
	var inside: bool
	if radius > 0.0:
		inside = local.length() <= radius
	else:
		inside = absf(local.x) <= size.x * 0.5 and absf(local.y) <= size.y * 0.5
	if not inside:
		return false
	for bridge: Rect2 in bridges:
		if bridge.has_point(Vector2(point.x, point.z)):
			return false
	return true


func _physics_process(delta: float) -> void:
	match kind:
		&"void":
			_void_tick()
		&"grass":
			_grass_tick()
		&"mud", &"ford":
			_tick -= delta
			if _tick <= 0.0:
				_tick = TICK
				_slow_inside()


func _slow_inside() -> void:
	for group: StringName in [&"players", &"enemies"]:
		for node: Node in get_tree().get_nodes_in_group(group):
			var body := node as Combatant
			if body != null and contains(body.global_position):
				body.status.apply(StatusEffects.SLOW, TICK + 0.2)


func _void_tick() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerCharacter
		if player == null or player.health.is_dead:
			continue
		if not contains(player.global_position):
			_safe[player.get_instance_id()] = player.global_position
		elif not player.is_dodging():
			_fall_player(player)
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy != null and not enemy.health.is_dead and not enemy.is_controlled \
				and not enemy.is_in_group(&"boss") and contains(enemy.global_position):
			_fall_enemy(enemy)


func _fall_player(player: PlayerCharacter) -> void:
	var back: Vector3 = _safe.get(player.get_instance_id(), Vector3(0, 0, 10.5))
	player.global_position = back
	player.velocity = Vector3.ZERO
	player.knockback_velocity = Vector3.ZERO
	var info := DamageInfo.new()
	info.amount = player.health.max_health * FALL_DAMAGE_RATIO
	info.attacker_team = DamageInfo.Team.ENEMIES
	info.source = &"vacio"
	player.health.apply_damage(info)
	player.health.make_invulnerable(0.8)
	Events.floating_text_requested.emit(back + Vector3.UP * 2.6, "¡Casi!", Color(0.85, 0.85, 0.9))


func _fall_enemy(enemy: Enemy) -> void:
	var info := DamageInfo.new()
	info.amount = enemy.health.current + enemy.health.shield + 1.0
	info.attacker_team = DamageInfo.Team.PLAYERS
	info.tags.append(&"fall")
	info.source = &"vacio"
	enemy.receive_hit(info)
	Events.floating_text_requested.emit(enemy.global_position + Vector3.UP * 2.4, "¡Al vacío!", Color(1, 1, 1))


func _grass_tick() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy == null or not contains(enemy.global_position):
			continue
		var hidden: bool = enemy.waiting and not _player_near(enemy.global_position)
		enemy.visual.visible = not hidden


func _player_near(point: Vector3) -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if (node as Node3D).global_position.distance_to(point) <= GRASS_REVEAL:
			return true
	return false


# --- Cómo se ve ---

func _build() -> void:
	if kind == &"grass":
		_build_grass()
		return
	var mesh := MeshInstance3D.new()
	if radius > 0.0:
		var cyl := CylinderMesh.new()
		cyl.top_radius = radius
		cyl.bottom_radius = radius
		cyl.height = 0.04
		cyl.radial_segments = 48
		mesh.mesh = cyl
	else:
		var plane := BoxMesh.new()
		plane.size = Vector3(size.x, 0.04, size.y)
		mesh.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = COLORS.get(kind, Color.GRAY)
	material.roughness = 0.15 if kind in [&"water", &"ford"] else 0.95
	if material.albedo_color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material_override = material
	mesh.position.y = 0.03
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	if kind == &"void":
		_build_void_edge()
	if kind == &"water":
		# No se puede pasar: una pared baja invisible (salvo en los puentes, que se arman aparte).
		_build_water_walls()
	for bridge: Rect2 in bridges:
		if kind == &"mud":
			_build_island(bridge)
		else:
			_build_bridge(bridge)


## Barro: las islas secas se ven como tierra con pasto.
func _build_island(rect: Rect2) -> void:
	var patch := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(rect.size.x, 0.06, rect.size.y)
	patch.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.34, 0.44, 0.18)
	patch.material_override = material
	patch.top_level = true
	add_child(patch)
	patch.global_position = Vector3(rect.get_center().x, 0.06, rect.get_center().y)


## Borde de piedra alrededor del vacío, para que se lea que ahí se cae.
func _build_void_edge() -> void:
	var edge := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.32, 0.3, 0.27)
	if radius > 0.0:
		var torus := TorusMesh.new()
		torus.inner_radius = radius - 0.15
		torus.outer_radius = radius + 0.25
		edge.mesh = torus
	else:
		var frame := BoxMesh.new()
		frame.size = Vector3(size.x + 0.4, 0.08, size.y + 0.4)
		edge.mesh = frame
		edge.position.y = 0.0
	edge.material_override = material
	add_child(edge)


func _build_water_walls() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 512
	body.collision_mask = 0
	add_child(body)
	# Partido en tramos para dejar libres los puentes.
	var cuts: Array[float] = [-size.x * 0.5]
	var spans: Array[Vector2] = []
	for bridge: Rect2 in bridges:
		spans.append(Vector2(bridge.position.x - global_position.x, bridge.end.x - global_position.x))
	spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var start: float = -size.x * 0.5
	for span: Vector2 in spans + [Vector2(size.x * 0.5, size.x * 0.5)]:
		var width: float = span.x - start
		if width > 0.2:
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(width, 1.6, size.y)
			shape.shape = box
			shape.position = Vector3(start + width * 0.5, 0.8, 0.0)
			body.add_child(shape)
		start = span.y


func _build_bridge(bridge: Rect2) -> void:
	var planks := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(bridge.size.x, 0.18, bridge.size.y)
	planks.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.45, 0.29, 0.14)
	planks.material_override = material
	planks.top_level = true
	add_child(planks)
	planks.global_position = Vector3(bridge.get_center().x, 0.1, bridge.get_center().y)
	# Barandas finitas a los costados.
	var along_x: bool = bridge.size.x > bridge.size.y
	for side: float in [-1.0, 1.0]:
		var rail := MeshInstance3D.new()
		var rail_box := BoxMesh.new()
		rail_box.size = Vector3(bridge.size.x, 0.12, 0.12) if along_x else Vector3(0.12, 0.12, bridge.size.y)
		rail.mesh = rail_box
		rail.material_override = material
		rail.top_level = true
		add_child(rail)
		var offset := Vector3(0, 0, side * bridge.size.y * 0.5) if along_x else Vector3(side * bridge.size.x * 0.5, 0, 0)
		rail.global_position = Vector3(bridge.get_center().x, 0.55, bridge.get_center().y) + offset


## Pasto alto: muchas hojas altas con MultiMesh.
func _build_grass() -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	var blade := PrismMesh.new()
	blade.size = Vector3(0.12, 1.1, 0.04)
	multi.mesh = blade
	var count: int = int(size.x * size.y * 7.0)
	multi.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(global_position)
	for i: int in count:
		var p := Vector3(rng.randf_range(-size.x * 0.5, size.x * 0.5), 0.55,
				rng.randf_range(-size.y * 0.5, size.y * 0.5))
		var basis := Basis(Vector3.UP, rng.randf() * TAU).rotated(Vector3.RIGHT, rng.randf_range(-0.2, 0.2))
		basis = basis.scaled(Vector3.ONE * rng.randf_range(0.8, 1.3))
		multi.set_instance_transform(i, Transform3D(basis, p))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.36, 0.52, 0.16)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	instance.material_override = material
	add_child(instance)
