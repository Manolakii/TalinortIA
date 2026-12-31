extends "res://tests/helpers/kit_test.gd"
## El modelo del Maestro Uwey con su bastón (2026-12-31).

const MAESTRO: CharacterData = preload("res://data/characters/maestro.tres")
const MOVES: Array[StringName] = [&"Idle", &"Walk", &"Run", &"Attack1", &"Attack2", &"Attack3", &"Fan", &"Spin", &"Kanji",
		&"Dash", &"Channel", &"Pole", &"Summon", &"Down"]


func _model() -> PlayerModel:
	var model := PlayerModel.new()
	add_child_autofree(model)
	assert_true(model.setup(MAESTRO.model_path, MAESTRO.model_height), "Carga su modelo")
	return model


func _skeleton(model: PlayerModel) -> Skeleton3D:
	return model.find_children("*", "Skeleton3D", true, false)[0]


func test_has_every_animation_and_his_staff() -> void:
	var model: PlayerModel = _model()
	for animation: StringName in MOVES:
		assert_true(model.has_animation(animation), "Falta %s" % animation)
	assert_not_null(model.materials[0].albedo_texture, "Con su textura pintada")
	assert_eq(model.find_children("Maestro_Baston*", "MeshInstance3D", true, false).size(), 1, "Con el bastón en la mano")


## El Kanji Verde dura 3 s: la postura tiene que aguantar todo ese tiempo.
func test_channel_lasts_as_long_as_the_green_kanji() -> void:
	var kit: MaestroKitData = load("res://data/kits/maestro.tres")
	assert_almost_eq(_model()._anim.get_animation(&"Channel").length, kit.green_duration, 0.05)


## Los golpes pegan 0,08 s después de apretar: para entonces el bastón ya está cruzando el frente.
func test_staff_is_in_front_when_the_hit_lands() -> void:
	var model: PlayerModel = _model()
	var skeleton: Skeleton3D = _skeleton(model)
	var staff: int = skeleton.find_bone("staff")
	for animation: StringName in [&"Attack1", &"Attack2", &"Attack3"]:
		model._anim.play(animation)
		var best: float = -1.0
		for frame: int in 4:
			model._anim.seek(0.04 + frame * 0.02, true)
			best = maxf(best, skeleton.get_bone_global_pose(staff).basis.y.normalized().z)
		assert_gt(best, 0.8, "%s apunta adelante" % animation)


## La bata cuelga con peso: nunca pega saltos.
func test_coat_never_jumps() -> void:
	var model: PlayerModel = _model()
	var skeleton: Skeleton3D = _skeleton(model)
	for animation: StringName in [&"Idle", &"Walk", &"Run", &"Attack1", &"Channel"]:
		model._anim.play(animation)
		var frames: int = roundi(model._anim.current_animation_length * 30.0)
		for flap: String in ["B", "BL", "BR", "L", "R", "SL", "SR", "FL", "FR"]:
			var bone: int = skeleton.find_bone("hips_coat_%s_3" % flap)
			assert_gt(bone, -1, "Está la tira %s" % flap)
			var before := Quaternion.IDENTITY
			for frame: int in frames + 1:
				model._anim.seek(frame / 30.0, true)
				var now: Quaternion = skeleton.get_bone_pose_rotation(bone)
				if frame > 0:
					assert_lt(rad_to_deg(before.angle_to(now)), 25.0, "%s: %s salta en el cuadro %d" % [animation, flap, frame])
				before = now
