extends "res://tests/helpers/kit_test.gd"
## El modelo del Capitán Champaka y el jardín de su Floración (2026-12-31).

const CHAMPAKA: CharacterData = preload("res://data/characters/champaka.tres")
const MOVES: Array[StringName] = [&"Idle", &"Walk", &"Run", &"Clap", &"Hug", &"HugSlam", &"Dodge", &"BellyHit", &"Bloom", &"Down"]


func _model() -> PlayerModel:
	var model := PlayerModel.new()
	add_child_autofree(model)
	assert_true(model.setup(CHAMPAKA.model_path, CHAMPAKA.model_height), "Carga su modelo")
	return model


func test_has_every_animation_and_texture() -> void:
	var model: PlayerModel = _model()
	for animation: StringName in MOVES:
		assert_true(model.has_animation(animation), "Falta %s" % animation)
	assert_not_null(model.materials[0].albedo_texture, "Con su textura pintada")


## El golpe sale en el momento: las manos se juntan en el primer tercio de la animación.
func test_clap_joins_the_hands_early() -> void:
	var model: PlayerModel = _model()
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var hands: Array[int] = [skeleton.find_bone("hand.L"), skeleton.find_bone("hand.R")]
	model._anim.play(&"Clap")
	var length: float = model._anim.current_animation_length
	var closest: float = 99.0
	var moment: float = 0.0
	for step: int in 40:
		model._anim.seek(length * step / 39.0, true)
		var gap: float = skeleton.get_bone_global_pose(hands[0]).origin.distance_to(skeleton.get_bone_global_pose(hands[1]).origin)
		if gap < closest - 0.01:
			closest = gap
			moment = step / 39.0
	assert_lt(closest, 0.35, "Las manos llegan a tocarse")
	assert_lt(moment, 0.34, "Y llegan enseguida")


## El faldón del chaleco cuelga con peso: nunca pega saltos.
func test_vest_never_jumps() -> void:
	var model: PlayerModel = _model()
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	for animation: StringName in [&"Idle", &"Walk", &"Run", &"Dodge"]:
		model._anim.play(animation)
		var frames: int = roundi(model._anim.current_animation_length * 30.0)
		for flap: String in ["hips_fl_2", "hips_fr_2", "hips_sl_2", "hips_sr_2", "hips_b_2"]:
			var bone: int = skeleton.find_bone(flap)
			assert_gt(bone, -1, "Está %s" % flap)
			var before := Quaternion.IDENTITY
			for frame: int in frames + 1:
				model._anim.seek(frame / 30.0, true)
				var now: Quaternion = skeleton.get_bone_pose_rotation(bone)
				if frame > 0:
					assert_lt(rad_to_deg(before.angle_to(now)), 25.0, "%s: %s salta en el cuadro %d" % [animation, flap, frame])
				before = now


func test_bloom_garden_has_every_piece() -> void:
	var kit: ChampakaKitData = load("res://data/kits/champaka.tres")
	var props: Dictionary = FloracionZone._props(kit.bloom_props_path)
	for kind: String in FloracionZone.PLANT_KINDS + (["HongoGigante"] as Array[String]):
		assert_true(props.has(kind), "Falta %s" % kind)
		var material := (props[kind] as Mesh).surface_get_material(0) as BaseMaterial3D
		assert_not_null(material.albedo_texture, "%s viene pintado" % kind)
		assert_almost_eq((props[kind] as Mesh).get_aabb().get_center().x, 0.0, 0.1, "%s está centrado" % kind)
