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
##   log: árbol caído, con las raíces a la izquierda y la copa a la derecha.
##   bones: esqueleto de Gronk gigante (Cementerio de Gronks).
##   fence: cerco de corral roto (Corral roto).

@export var style: StringName = &"ruin"
## Ancho (x), alto (y) y fondo (z).
@export var size: Vector3 = Vector3(6, 2, 1)

## Copa del árbol caído: bolas de hojas (centro y radio).
var leaves: Array[Vector4] = []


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
	# Formas compuestas y materiales con textura (Deco, 2026-12-09): que cada pared se reconozca.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(global_position)
	match style:
		&"palisade":
			Deco.palisade(self, size, rng)
		&"roots":
			Deco.roots(self, size, rng)
		&"wood":
			Deco.cart(self, size, rng)
		&"log":
			leaves = Deco.fallen_tree(self, size, rng)
		&"tree":
			Deco.tree(self, size, rng, Color(0.15, 0.27, 0.1))
		&"house":
			Deco.ruined_house(self, size, rng)
		&"low":
			Deco.stone_wall(self, size, rng, false)
		&"bones":
			Deco.bones(self, size, rng)
		&"fence":
			Deco.fence(self, size, rng)
		_:
			Deco.stone_wall(self, size, rng, style == &"ruin")


## Para que los enemigos la rodeen en vez de quedarse empujando (RoomNav).
func avoid_direction(from: Vector3, dir: Vector3, prefer: float) -> Vector3:
	return RoomNav.avoid_box(self, Vector2(size.x, size.z) * 0.5, from, dir, prefer)
