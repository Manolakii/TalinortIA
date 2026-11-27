class_name FloracionZone
extends Node3D
## Definitiva de Champaka: un hongo gigante con una zona de esporas alrededor, y un jardín de
## flores y hongitos que brota en ola (pedido del grupo, 2026-11-27).
## Cura a los aliados, revive a un caído y deja a los enemigos lentos y confundidos.

const COLOR := Color(0.35, 0.95, 0.85)
const PULSE := 0.5

var kit: ChampakaKit
var _time_left: float = 8.0
var _pulse: float = 0.0
var _visual: Node3D
## Flores y hongitos que brotan (se mecen y se marchitan al final).
var _plants: Array[Node3D] = []
var _phases: Array[float] = []
var _sway_time: float = 0.0
var _spores: CPUParticles3D

const PLANT_KINDS: Array[String] = ["FlorRosa", "FlorBlanca", "FlorAmarilla", "Campanitas", "HongosTurquesa", "HongosRosa", "Brote"]
const PLANTS_PER_SQUARE_METER := 1.6
## Las flores del modelo miden ~0,3 m: en el juego se agrandan para verse desde arriba.
const PLANT_SIZE := Vector2(3.0, 4.6)
const GIANT_SCALE := 0.85


func setup(owner_kit: ChampakaKit, duration: float) -> void:
	kit = owner_kit
	_time_left = duration
	_build()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(kit) or not is_instance_valid(kit.player):
		queue_free()
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_finish()
		return
	_pulse -= delta
	if _pulse > 0.0:
		return
	_pulse = PULSE
	var radius: float = kit.bloom_radius()
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var ally := node as PlayerCharacter
		if ally == null or _flat_distance(ally.global_position) > radius:
			continue
		# Solo levanta caídos si Champaka está en pie (pedido del grupo: un caído no levanta a otro).
		if ally.is_downed() and is_instance_valid(kit) and not kit.player.health.is_dead:
			ally.complete_revive()
			Fx.ring_burst(get_parent(), ally.global_position, 1.5, COLOR, 0.5)
		elif not ally.health.is_dead:
			ally.health.heal(kit.kd.bloom_heal_per_second * PULSE)
	for hurtbox: Hurtbox in CombatQuery.in_circle(get_tree(), DamageInfo.Team.ENEMIES, global_position, radius):
		var enemy := hurtbox.receiver as Combatant
		if enemy != null:
			enemy.status.apply(StatusEffects.SLOW, PULSE + 0.2)
			enemy.status.apply(StatusEffects.CONFUSED, PULSE + 0.2)
	Fx.ring_burst(get_parent(), global_position, radius, Color(COLOR, 0.5), 0.45)


func _flat_distance(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()


func _process(delta: float) -> void:
	_sway_time += delta
	for i: int in _plants.size():
		var plant: Node3D = _plants[i]
		plant.rotation.z = sin(_sway_time * 2.2 + _phases[i]) * 0.09
		plant.rotation.x = cos(_sway_time * 1.7 + _phases[i]) * 0.05


func _finish() -> void:
	set_physics_process(false)
	if _spores != null:
		_spores.emitting = false
	# Se marchita: las flores se achican y se van, después todo lo demás.
	var tween: Tween = create_tween().set_parallel(true)
	for plant: Node3D in _plants:
		tween.tween_property(plant, "scale", Vector3.ONE * 0.01, randf_range(0.25, 0.5))
	tween.chain().tween_property(_visual, "scale", Vector3(0.01, 0.01, 0.01), 0.3)
	tween.chain().tween_callback(queue_free)


## Piezas del modelo de la Floración (flores, hongos y el hongo gigante), cargadas una vez.
static var _meshes: Dictionary = {}


static func _props(path: String) -> Dictionary:
	if not _meshes.is_empty() or path == "":
		return _meshes
	var scene := load(path) as PackedScene
	if scene == null:
		return _meshes
	var root: Node = scene.instantiate()
	for mesh_instance: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		_meshes[mesh_instance.name] = mesh_instance.mesh
	root.free()
	return _meshes


func _build() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	var radius: float = kit.bloom_radius()
	# Disco suave y borde: se tiene que leer dónde cura.
	var disc := MeshInstance3D.new()
	var disc_mesh := CylinderMesh.new()
	disc_mesh.top_radius = radius
	disc_mesh.bottom_radius = radius
	disc_mesh.height = 0.03
	disc.mesh = disc_mesh
	disc.position.y = 0.03
	var disc_material := Fx.flat_material(Color(COLOR, 0.07), 0.2)
	disc_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disc.material_override = disc_material
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.add_child(disc)
	var edge := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.08
	torus.outer_radius = radius
	edge.mesh = torus
	edge.position.y = 0.04
	edge.material_override = Fx.flat_material(COLOR, 1.2)
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.add_child(edge)
	var props: Dictionary = _props(kit.kd.bloom_props_path)
	if props.has("HongoGigante"):
		_build_garden(props, radius)
	else:
		_build_simple_mushroom()
	_visual.scale = Vector3.ONE * 0.1
	var tween: Tween = create_tween()
	tween.tween_property(_visual, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## El jardín: hongo gigante atrás y flores que brotan en ola desde el centro.
func _build_garden(props: Dictionary, radius: float) -> void:
	var giant := MeshInstance3D.new()
	giant.mesh = props["HongoGigante"]
	# Atrás (al norte) para no tapar a Champaka con la cámara de 3/4.
	giant.position = Vector3(0, 0, -2.6)
	giant.scale = Vector3.ONE * 0.01
	_visual.add_child(giant)
	var grow: Tween = create_tween()
	grow.tween_interval(0.15)
	grow.tween_property(giant, "scale", Vector3.ONE * GIANT_SCALE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var kinds: Array[String] = []
	for kind: String in PLANT_KINDS:
		if props.has(kind):
			kinds.append(kind)
	var count: int = int(radius * radius * PLANTS_PER_SQUARE_METER)
	for i: int in count:
		var angle: float = randf() * TAU
		var distance: float = sqrt(randf()) * (radius - 0.3)
		var plant := MeshInstance3D.new()
		plant.mesh = props[kinds[i % kinds.size()]]
		plant.position = Vector3(cos(angle) * distance, 0.02, sin(angle) * distance)
		plant.rotation.y = randf() * TAU
		plant.scale = Vector3.ONE * 0.01
		plant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual.add_child(plant)
		_plants.append(plant)
		_phases.append(randf() * TAU)
		var size: float = randf_range(PLANT_SIZE.x, PLANT_SIZE.y)
		var sprout: Tween = create_tween()
		sprout.tween_interval(0.1 + distance / radius * 0.7)  # ola de adentro hacia afuera
		sprout.tween_property(plant, "scale", Vector3.ONE * size, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Esporas que suben brillando
	_spores = CPUParticles3D.new()
	_spores.amount = int(radius * 7.0)
	_spores.lifetime = 2.6
	_spores.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_spores.emission_box_extents = Vector3(radius * 0.75, 0.2, radius * 0.75)
	_spores.direction = Vector3.UP
	_spores.spread = 25.0
	_spores.gravity = Vector3(0, 0.25, 0)
	_spores.initial_velocity_min = 0.3
	_spores.initial_velocity_max = 0.7
	var spore_mesh := SphereMesh.new()
	spore_mesh.radius = 0.035
	spore_mesh.height = 0.07
	spore_mesh.radial_segments = 6
	spore_mesh.rings = 3
	spore_mesh.material = Fx.flat_material(Color(0.75, 1.0, 0.92), 2.5)
	_spores.mesh = spore_mesh
	_spores.position.y = 0.3
	_visual.add_child(_spores)


## Sin el modelo: el hongo de formas simples de antes.
func _build_simple_mushroom() -> void:
	var mushroom := Node3D.new()
	mushroom.position = Vector3(0, 0, -2.6)
	_visual.add_child(mushroom)
	var stem := MeshInstance3D.new()
	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.35
	stem_mesh.bottom_radius = 0.5
	stem_mesh.height = 2.6
	stem.mesh = stem_mesh
	stem.position.y = 1.3
	stem.material_override = Fx.flat_material(Color(0.92, 0.9, 0.82))
	mushroom.add_child(stem)
	var cap := MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 1.8
	dome.height = 1.6
	dome.is_hemisphere = true
	cap.mesh = dome
	cap.position.y = 2.5
	cap.material_override = Fx.flat_material(COLOR.darkened(0.15), 1.0)
	mushroom.add_child(cap)
