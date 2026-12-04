class_name RoomTemplate
extends Node3D
## Plantilla de sala: las rocas (RockProp) y marcadores para poblarla al azar.
## Hijos esperados (todos Marker3D adentro de su nodo):
##   VaseSpots: lugares posibles para vasijas.
##   ChestSpot: el cofre del Tesoro.
##   FeatureSpots: lugares para eventos (jaulas, cofres sospechosos). Al menos 4.
##   RiddleSpot: el cartel del acertijo de Pipo.
## Los jugadores entran por el sur y las puertas aparecen en el norte: dejar libre esa franja.
## Salas hechas a mano (estilo Hades, 2026-12-03), además:
##   Posts: RoomPost, dónde espera cada grupo de la primera tanda.
##   Arrivals: Marker3D por donde entran los refuerzos.
##   y zonas, paredes, cosas y eventos (scripts/rooms/features).

@export var template_name: String = ""
## Sala hecha a mano (tools/rooms/generar_salas.gd): la decoración no le agrega cosas adentro.
@export var hand_made: bool = false


func posts() -> Array[RoomPost]:
	var result: Array[RoomPost] = []
	var parent: Node = get_node_or_null(^"Posts")
	if parent != null:
		for child: Node in parent.get_children():
			if child is RoomPost:
				result.append(child)
	return result


func arrival_spots() -> Array[Vector3]:
	return _markers(&"Arrivals")


## Cosas que reaccionan a la pelea (torre que se cae, refugiados...).
func room_events() -> Array[RoomEventFeature]:
	var result: Array[RoomEventFeature] = []
	for node: Node in find_children("*", "RoomEventFeature", true, false):
		result.append(node)
	return result


func watch_trees() -> Array[RoomProp]:
	var result: Array[RoomProp] = []
	for node: Node in find_children("*", "RoomProp", true, false):
		if (node as RoomProp).kind == &"watch_tree":
			result.append(node)
	return result


## Premio extra de la sala (refugiados a salvo).
func bonus_earned() -> bool:
	for feature: RoomEventFeature in room_events():
		if feature.bonus_earned():
			return true
	return false


func vase_spots() -> Array[Vector3]:
	return _markers(&"VaseSpots")


## Centro de cada roca (para no poner cosas encima).
func rock_spots() -> Array[Vector3]:
	return _markers(&"Rocks")


func feature_spots() -> Array[Vector3]:
	return _markers(&"FeatureSpots")


func chest_spot() -> Vector3:
	var marker := get_node_or_null(^"ChestSpot") as Node3D
	return marker.global_position if marker != null else Vector3(0, 0, -4)


func riddle_spot() -> Vector3:
	var marker := get_node_or_null(^"RiddleSpot") as Node3D
	return marker.global_position if marker != null else Vector3(-6, 0, 4)


func _markers(group_name: StringName) -> Array[Vector3]:
	var result: Array[Vector3] = []
	var parent: Node = get_node_or_null(NodePath(group_name))
	if parent == null:
		return result
	for child: Node in parent.get_children():
		if child is Node3D:
			result.append((child as Node3D).global_position)
	return result
