class_name SkyCity
extends Node3D
## La ciudad de abajo (prototipo del Stage 2). Dos manzanas iguales que se turnan: al volar, la que queda
## atrás pasa adelante, así el viaje puede durar lo que haga falta.

const SHADER: Shader = preload("res://assets/shaders/comic/comic_sky_city.gdshader")
const CARS: Shader = preload("res://assets/shaders/comic/comic_sky_cars.gdshader")
const LENGTH := 168.0
const WIDTH := 176.0
const CELL := 14.0
const CAR_COUNT := 46

var _blocks: Array[Node3D] = []
var _flown: float = 0.0


func setup(config: SkyPrototypeConfig) -> void:
	name = "SkyCity"
	SkyBuild.moves_freely(self)
	var buildings: MultiMesh = _make_buildings()
	var cars: MultiMesh = _make_cars()
	var car_paint := ShaderMaterial.new()
	car_paint.shader = CARS
	car_paint.set_shader_parameter("span", LENGTH)
	for i: int in 2:
		var block := Node3D.new()
		add_child(block)
		_add(block, buildings, building_material(config, false))
		_add(block, cars, car_paint)
		_blocks.append(block)
	fly(0.0)


static func building_material(config: SkyPrototypeConfig, tower: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("haze_color", config.haze_color)
	if tower:
		material.set_shader_parameter("around", 120.0)
		material.set_shader_parameter("wall_color", Color(0.36, 0.43, 0.54))
		material.set_shader_parameter("window_size", Vector2(3.0, 3.6))
	return material


## Avanzan `meters`: la ciudad se corre hacia el sur.
func fly(meters: float) -> void:
	_flown = fposmod(_flown + meters, LENGTH)
	for i: int in 2:
		_blocks[i].position.z = _flown - LENGTH * i


## La ciudad queda abajo del grupo aunque ya hayan hecho varios viajes.
func center_on(z: float) -> void:
	# De a manzanas enteras, para que no se note.
	position.z = snappedf(z - 20.0, LENGTH)


func _add(parent: Node3D, multimesh: MultiMesh, material: Material) -> void:
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Las que cruzan salen de su lugar en el shader: que no las recorte.
	instance.extra_cull_margin = LENGTH
	parent.add_child(instance)


func _make_buildings() -> MultiMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 24
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = BoxMesh.new()
	var columns: int = roundi(WIDTH / CELL)
	var rows: int = roundi(LENGTH / CELL)
	multimesh.instance_count = columns * rows
	for i: int in columns * rows:
		var x: float = (i % columns - (columns - 1) * 0.5) * CELL
		@warning_ignore("integer_division")
		var z: float = (i / columns - (rows - 1) * 0.5) * CELL
		var top: float = rng.randf_range(-78.0, -40.0)
		if rng.randf() < 0.22:
			top = rng.randf_range(-40.0, -19.0)
		var size := Vector3(rng.randf_range(6.0, 11.5), top + 125.0, rng.randf_range(6.0, 11.5))
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(size),
				Vector3(x + rng.randf_range(-1.5, 1.5), top - size.y * 0.5, z + rng.randf_range(-1.5, 1.5))))
		multimesh.set_instance_custom_data(i, Color(rng.randf(), 0, 0))
	return multimesh


func _make_cars() -> MultiMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = BoxMesh.new()
	multimesh.instance_count = CAR_COUNT
	for i: int in CAR_COUNT:
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.8, 0.5, 2.6)),
				Vector3(roundi(rng.randf_range(-5.0, 5.0)) * CELL + CELL * 0.5 + rng.randf_range(-1.5, 1.5),
				rng.randf_range(-44.0, -15.0), 0)))
		multimesh.set_instance_custom_data(i, Color(rng.randf_range(9.0, 20.0) * (1.0 if i % 2 == 0 else -1.0), rng.randf(),
				rng.randf()))
	return multimesh
