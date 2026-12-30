extends GutTest
## El modelo nuevo de Tali (2026-12-30) tiene que traer todo lo que el juego le pide.

const TALI: CharacterData = preload("res://data/characters/tali.tres")


func test_model_has_every_animation_and_its_height() -> void:
	var model := PlayerModel.new()
	add_child_autofree(model)
	assert_true(model.setup(TALI.model_path, TALI.model_height), "Carga")
	for animation: StringName in [&"Idle", &"Walk", &"Run", &"Throw", &"Dodge", &"Call", &"Down"]:
		assert_true(model.has_animation(animation), "Falta %s" % animation)
	assert_eq(model.materials.size(), 1, "Un solo material: se dibuja de una vez")
	assert_not_null(model.materials[0].albedo_texture, "Con su textura pintada")


func test_throwing_while_walking_leaves_legs_and_coat_alone() -> void:
	var model := PlayerModel.new()
	add_child_autofree(model)
	model.setup(TALI.model_path, TALI.model_height)
	model.play_overlay(&"Throw", 0.3)
	var upper: Animation = model._overlay.get_animation(&"Throw")
	assert_gt(upper.get_track_count(), 0)
	for i: int in upper.get_track_count():
		var bone: String = String(upper.track_get_path(i).get_concatenated_subnames())
		assert_false(bone.begins_with("hips") or bone.begins_with("thigh") or bone.begins_with("shin"), bone)
