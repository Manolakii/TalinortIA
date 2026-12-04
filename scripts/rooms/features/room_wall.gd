class_name RoomWall
extends StaticBody3D
## Pared de una sala hecha a mano (2026-12-03): choca como las rocas.
##   palisade: empalizada de troncos con punta (Campamento Agucci).
##   ruin: muro de piedra roto (Ruinas).
##   house: casa derrumbada (bloque grande con techo).
##   roots: raíces gigantes (Bosque Tuerto).
##   low: murito bajo (balcones: los de arriba no se alcanzan de cerca).
##   tree: árbol grueso del Bosque Tuerto (choca).
##   wood: bloque de madera (la carreta volcada).

const ROCK_MATERIAL: Material = preload("res://assets/materials/rock_material.tres")

@export var style: StringName = &"ruin"
## Ancho (x), alto (y) y fondo (z).
@export var size: Vector3 = Vector3(6, 2, 1)


func _ready() -> void:
	add_to_group(RoomNav.GROUP)
	collision_layer = 512
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, maxf(size.y, 1.6), size.z)
	shape.shape = box
	shape.position.y = box.size.y * 0.5
	add_child(shape)
	match style:
		&"palisade":
			_logs(Color(0.42, 0.27, 0.13), true)
		&"roots":
			# Un bloque de raíces enredadas: macizo, con troncos torcidos encima.
			var roots := StandardMaterial3D.new()
			roots.albedo_color = Color(0.24, 0.16, 0.09)
			roots.roughness = 0.95
			_block(roots, Vector3(size.x, size.y * 0.7, size.z))
			_logs(Color(0.33, 0.22, 0.12), false)
		&"wood":
			var wood := StandardMaterial3D.new()
			wood.albedo_color = Color(0.45, 0.29, 0.14)
			_block(wood, size)
		&"tree":
			var trunk := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = size.x * 0.3
			cyl.bottom_radius = size.x * 0.5
			cyl.height = size.y
			trunk.mesh = cyl
			trunk.position.y = size.y * 0.5
			trunk.material_override = Fx.flat_material(Color(0.3, 0.2, 0.12))
			add_child(trunk)
			var crown := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = size.x * 1.3
			sphere.height = size.x * 2.2
			crown.mesh = sphere
			crown.position.y = size.y + size.x * 0.4
			crown.material_override = Fx.flat_material(Color(0.16, 0.29, 0.1))
			add_child(crown)
		&"house":
			_block(ROCK_MATERIAL, size)
			var roof := MeshInstance3D.new()
			var prism := PrismMesh.new()
			prism.size = Vector3(size.x * 1.05, size.y * 0.5, size.z * 1.05)
			roof.mesh = prism
			roof.position.y = size.y + size.y * 0.25
			var tiles := StandardMaterial3D.new()
			tiles.albedo_color = Color(0.45, 0.2, 0.12)
			roof.material_override = tiles
			add_child(roof)
		_:
			_block(ROCK_MATERIAL, size)
			if style == &"ruin":
				_ruin_teeth()


func _block(material: Material, box_size: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = box_size
	box.material = material
	mesh.mesh = box
	mesh.position.y = box_size.y * 0.5
	add_child(mesh)


## Muro roto: dientes de piedra arriba, de distintos altos.
func _ruin_teeth() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(global_position)
	var count: int = maxi(int(size.x / 1.2), 1)
	for i: int in count:
		if rng.randf() < 0.4:
			continue
		var tooth := MeshInstance3D.new()
		var box := BoxMesh.new()
		var h: float = rng.randf_range(0.3, 1.0)
		box.size = Vector3(size.x / count * 0.8, h, size.z)
		box.material = ROCK_MATERIAL
		tooth.mesh = box
		tooth.position = Vector3(-size.x * 0.5 + (i + 0.5) * size.x / count, size.y + h * 0.5, 0)
		add_child(tooth)


## Troncos parados uno al lado del otro (empalizada con punta, o raíces torcidas).
func _logs(color: Color, pointed: bool) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	var along_x: bool = size.x >= size.z
	var length: float = size.x if along_x else size.z
	var count: int = maxi(int(length / 0.45), 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(global_position)
	for i: int in count:
		var t: float = -length * 0.5 + (i + 0.5) * length / count
		var h: float = size.y * rng.randf_range(0.85, 1.1)
		var log := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.0 if pointed else 0.2
		cyl.bottom_radius = 0.24
		cyl.height = h
		cyl.radial_segments = 8
		log.mesh = cyl
		log.material_override = material
		log.position = (Vector3(t, h * 0.5, 0) if along_x else Vector3(0, h * 0.5, t))
		if not pointed:
			log.rotation = Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))
		add_child(log)


## Para que los enemigos la rodeen en vez de quedarse empujando (RoomNav).
func avoid_direction(from: Vector3, dir: Vector3, prefer: float) -> Vector3:
	return RoomNav.avoid_box(self, Vector2(size.x, size.z) * 0.5, from, dir, prefer)
