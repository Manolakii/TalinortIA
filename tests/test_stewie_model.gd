extends "res://tests/helpers/kit_test.gd"
## El modelo de Stewie, la tortuga del Maestro (2026-12-31).

const MOVES: Array[StringName] = [&"Idle", &"Walk", &"Attack", &"Taunt", &"Water", &"Shell", &"Spawn"]


func _model() -> PlayerModel:
	var model := PlayerModel.new()
	add_child_autofree(model)
	assert_true(model.setup(SpiritTurtle.MODEL_PATH, SpiritTurtle.MODEL_HEIGHT), "Carga su modelo")
	return model


func _bone(model: PlayerModel, animation: StringName, time: float, bone: String) -> Vector3:
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	model._anim.play(animation)
	model._anim.seek(time, true)
	return skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin


func test_has_every_animation() -> void:
	var model: PlayerModel = _model()
	for animation: StringName in MOVES:
		assert_true(model.has_animation(animation), "Falta %s" % animation)
	assert_not_null(model.materials[0].albedo_texture, "Con su textura pintada")


## Provocar y el Caudal duran lo que dice el kit: la postura aguanta todo ese tiempo.
func test_long_abilities_last_as_long_as_the_kit_says() -> void:
	var model: PlayerModel = _model()
	var kit: MaestroKitData = load("res://data/kits/maestro.tres")
	assert_almost_eq(model.length_of(&"Taunt"), kit.taunt_duration, 0.05)
	assert_almost_eq(model.length_of(&"Water"), kit.water_duration, 0.05)


## El golpe es instantáneo: la garra tiene que caer enseguida, adelante.
func test_paw_lands_right_away() -> void:
	var model: PlayerModel = _model()
	var up: Vector3 = _bone(model, &"Attack", 0.0, "fingers1.L")
	var down: Vector3 = _bone(model, &"Attack", 0.1, "fingers1.L")
	assert_gt(up.y, 0.5, "Arranca con la garra arriba")
	assert_lt(down.y, 0.12, "A la décima de segundo ya pegó en el piso")
	assert_gt(down.z, 0.8, "Y adelante")


## Al caminar, la pata que apoya va para atrás a la velocidad del piso: no patina.
func test_feet_do_not_slide() -> void:
	var model: PlayerModel = _model()
	for bone: String in ["fingers1.L", "fingers1.R", "toe.L", "toe.R"]:
		var steps: int = 0
		for frame: int in 24:
			var a: Vector3 = _bone(model, &"Walk", frame / 30.0, bone)
			var b: Vector3 = _bone(model, &"Walk", (frame + 1) / 30.0, bone)
			if a.y < 0.055 and b.y < 0.055:
				steps += 1
				assert_almost_eq((a.z - b.z) * 30.0, PlayerModel.WALK_STRIDE_SPEED, 0.35, "%s, cuadro %d" % [bone, frame])
		assert_gt(steps, 5, "%s apoya un buen rato" % bone)
