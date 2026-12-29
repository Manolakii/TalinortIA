class_name OcclusionHelper
extends Node
## Lo que tapa a los personajes (GDD, Choques: "las paredes del sur tapan personajes"):
## si una pared o roca queda entre la cámara y un personaje, se vuelve semitransparente,
## y el personaje tapado se ve como una silueta del color de su jugador, con su nombre.
##
## Si se le pasan partes con set_parts (el estilo cómic), trabaja de otra manera: se transparenta
## solo la parte que tapa, también por enemigos y avisos de ataque, y no hay siluetas.

const FADED := 0.65
const FADE_SPEED := 6.0
## Paredes (1) y obstáculos como rocas (512).
const OCCLUDER_MASK := 1 | 512

## Cada cuánto se revisa qué parte tapa a quién. La transición sí avanza en cada cuadro.
const CHECK_EVERY := 0.05

var _parts: Array[OccluderPart] = []
var _check_left: float = 0.0
var _faded: Dictionary = {}  # GeometryInstance3D -> transparencia objetivo
var _silhouettes: Dictionary = {}  # PlayerCharacter -> MeshInstance3D


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		_hide_all_silhouettes()
		return
	if not _parts.is_empty():
		_update_parts(camera, delta)
		return
	var space: PhysicsDirectSpaceState3D = camera.get_world_3d().direct_space_state
	var occluding_now: Array[GeometryInstance3D] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerCharacter
		if player == null:
			continue
		# Afuera o invisible: sin silueta (antes quedaba congelada como estaba).
		if player.is_out() or not player.visual.is_visible_in_tree():
			_set_silhouette(player, false)
			continue
		var hidden: bool = false
		for height: float in [0.4, 1.2]:
			var hit: Dictionary = _visible_hit(space, camera.global_position,
					player.global_position + Vector3.UP * height)
			if hit.is_empty():
				continue
			hidden = true
			for geometry: GeometryInstance3D in _geometry_of(hit["collider"] as Node):
				if not occluding_now.has(geometry):
					occluding_now.append(geometry)
		_set_silhouette(player, hidden)
	for geometry: GeometryInstance3D in occluding_now:
		_faded[geometry] = FADED
	for geometry: Variant in _faded.keys():
		if not is_instance_valid(geometry):
			_faded.erase(geometry)
			continue
		var target: float = FADED if occluding_now.has(geometry) else 0.0
		var instance := geometry as GeometryInstance3D
		instance.transparency = move_toward(instance.transparency, target, FADE_SPEED * delta)
		if target == 0.0 and instance.transparency <= 0.0:
			_faded.erase(geometry)


# --- Por partes ---

## Cambia de modo: con partes, por partes; con la lista vacía, como siempre. Lo que estaba
## transparente vuelve a verse entero, sin transición.
func set_parts(parts: Array[OccluderPart]) -> void:
	for part: OccluderPart in _parts:
		part.reset()
	_parts = parts
	_check_left = 0.0
	_hide_all_silhouettes()
	for geometry: Variant in _faded.keys():
		if is_instance_valid(geometry):
			(geometry as GeometryInstance3D).transparency = 0.0
	_faded.clear()


func _update_parts(camera: Camera3D, delta: float) -> void:
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_EVERY
		var points: PackedVector3Array = _points_to_keep_visible(camera)
		var frustum: Array[Plane] = camera.get_frustum()
		for part: OccluderPart in _parts:
			# Lo que no está en pantalla no tapa nada.
			if part.is_on_screen(frustum):
				part.set_covering(part.covers(camera.global_position, points))
	for part: OccluderPart in _parts:
		part.update(delta)


## Puntos que no pueden quedar tapados: el cuerpo de jugadores y enemigos, y toda la zona de los
## avisos de ataque.
func _points_to_keep_visible(camera: Camera3D) -> PackedVector3Array:
	var points := PackedVector3Array()
	var right: Vector3 = camera.global_basis.x
	for group: StringName in [&"players", &"enemies"]:
		for node: Node in get_tree().get_nodes_in_group(group):
			var one := node as Combatant
			if one == null or one.health.is_dead or not one.visual.is_visible_in_tree():
				continue
			if one is PlayerCharacter and (one as PlayerCharacter).is_out():
				continue
			for height: float in [0.15, 0.5, 0.95]:
				var middle: Vector3 = one.global_position + Vector3.UP * one.hurtbox.height * height
				points.append(middle - right * one.hurtbox.radius)
				points.append(middle + right * one.hurtbox.radius)
	for node: Node in get_tree().get_nodes_in_group(&"telegraphs"):
		var warning := node as Telegraph
		if warning != null and warning.is_visible_in_tree():
			points.append_array(warning.sample_points())
	return points


# --- Por colisiones (las salas) ---

## Primer obstáculo que se VE entre la cámara y el punto. Las colisiones sin nada dibujado
## (bug del grupo, 2026-11-28: jugadores trabados con un cilindro de su color después de los
## desafíos) no cuentan: se saltean y se sigue buscando.
func _visible_hit(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	var exclude: Array[RID] = []
	for i: int in 4:
		var query := PhysicsRayQueryParameters3D.create(from, to, OCCLUDER_MASK, exclude)
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty():
			return hit
		var collider := hit["collider"] as Node
		if _is_visible_obstacle(collider):
			return hit
		exclude.append(hit["rid"])
	return {}


## ¿El obstáculo tiene algo dibujado y visible? (en sus hijos, como las paredes, o al lado,
## como los árboles y rocas de la decoración, que cuelgan el cuerpo del modelo).
func _is_visible_obstacle(collider: Node) -> bool:
	if collider == null or not (collider is Node3D) or not (collider as Node3D).is_visible_in_tree():
		return false
	for geometry: GeometryInstance3D in _geometry_of(collider):
		if geometry.is_visible_in_tree():
			return true
	var parent: Node = collider.get_parent()
	if parent is GeometryInstance3D and (parent as GeometryInstance3D).is_visible_in_tree():
		return true
	if parent != null and parent.get_child_count() <= 16:
		for sibling: Node in parent.get_children():
			if sibling is GeometryInstance3D and (sibling as GeometryInstance3D).is_visible_in_tree():
				return true
			if sibling != collider and sibling is Node3D and sibling.get_child_count() <= 8:
				for nested: Node in sibling.get_children():
					if nested is GeometryInstance3D and (nested as GeometryInstance3D).is_visible_in_tree():
						return true
	return false


func _hide_all_silhouettes() -> void:
	for silhouette: Variant in _silhouettes.values():
		if is_instance_valid(silhouette):
			(silhouette as MeshInstance3D).visible = false


func _exit_tree() -> void:
	_hide_all_silhouettes()


func _geometry_of(collider: Node) -> Array[GeometryInstance3D]:
	var result: Array[GeometryInstance3D] = []
	if collider == null:
		return result
	for child: Node in collider.get_children():
		if child is GeometryInstance3D:
			result.append(child)
	return result


func _set_silhouette(player: PlayerCharacter, on: bool) -> void:
	var silhouette: MeshInstance3D = _silhouettes.get(player)
	if silhouette == null or not is_instance_valid(silhouette):
		if not on:
			return
		silhouette = _make_silhouette(player)
		_silhouettes[player] = silhouette
	silhouette.visible = on


## Copia del cuerpo que se dibuja por encima de todo, del color del jugador.
func _make_silhouette(player: PlayerCharacter) -> MeshInstance3D:
	var body := player.get_node("Visual/Body") as MeshInstance3D
	var silhouette := MeshInstance3D.new()
	silhouette.name = "Silhouette"
	silhouette.mesh = body.mesh
	silhouette.position = body.position
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(player.slot.color.lightened(0.2), 0.55)
	material.no_depth_test = true
	material.render_priority = 4
	silhouette.material_override = material
	silhouette.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var label := Label3D.new()
	label.text = player.slot.label
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = true
	label.pixel_size = 0.0011
	label.font_size = 30
	label.outline_size = 8
	label.modulate = player.slot.color.lightened(0.35)
	label.position.y = body.position.y + 1.2
	silhouette.add_child(label)
	player.visual.add_child(silhouette)
	return silhouette
