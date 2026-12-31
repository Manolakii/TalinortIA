extends "res://tests/helpers/kit_test.gd"
## Los modelos de Agucci (el normal y la Sombra consumida) y sus armas (2026-12-30).

const AGUCCI: CharacterData = preload("res://data/characters/agucci.tres")
const MOVES: Array[StringName] = [&"Idle", &"IdleHunched", &"Walk", &"Run", &"Dodge", &"Down", &"Cut1", &"Cut2", &"Cut3", &"Kick", &"Shoot",
		&"Throw", &"Dash", &"Call", &"Possess", &"Bite", &"Embrace"]


func _model(path: String) -> PlayerModel:
	var model := PlayerModel.new()
	add_child_autofree(model)
	assert_true(model.setup(path, AGUCCI.model_height), "Carga %s" % path)
	return model


func _paths() -> Array[String]:
	return [AGUCCI.model_path, AGUCCI.model_variants[&"posesion"]]


func test_both_forms_have_every_animation() -> void:
	for path: String in _paths():
		var model: PlayerModel = _model(path)
		for animation: StringName in MOVES:
			assert_true(model.has_animation(animation), "Falta %s en %s" % [animation, path])
		assert_not_null(model.materials[0].albedo_texture, "Con su textura pintada")


func test_weapons_hang_from_both_forms() -> void:
	for path: String in _paths():
		var model: PlayerModel = _model(path)
		var weapons := AgucciWeapons.new()
		add_child_autofree(weapons)
		assert_gt(weapons.attach(model).size(), 0)
		var parts: Dictionary = weapons._sets[0]
		for part: String in ["katana_back", "katana_hand", "smg_hand", "smg_hip"]:
			var meshes: Array[Node] = (parts[part] as Node).find_children("*", "MeshInstance3D", true, false)
			assert_gt(meshes.size(), 0, "%s tiene su modelo" % part)
		var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
		assert_gt(skeleton.find_bone(AgucciWeapons.BACK_BONE), -1, "La vaina cuelga de la capa")
		weapons.draw_katana()
		assert_true((parts["katana_hand"] as Node3D).visible)
		assert_false((parts["katana_back"] as Node3D).visible, "Desenvainada, la vaina queda vacía")
		weapons.holster()
		assert_true((parts["katana_back"] as Node3D).visible)


## El filo pasa por adelante del cuerpo justo cuando el corte pega (0,06 de 0,27 s).
func test_blade_is_in_front_when_the_cut_lands() -> void:
	var model: PlayerModel = _model(AGUCCI.model_path)
	var weapons := AgucciWeapons.new()
	add_child_autofree(weapons)
	weapons.attach(model)
	var tip: Node3D = (weapons._sets[0]["trail"] as BladeTrail).tip
	for cut: StringName in [&"Cut1", &"Cut2", &"Cut3"]:
		model._anim.play(cut)
		model._anim.seek(model._anim.current_animation_length * 0.06 / 0.27, true)
		(model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D).force_update_all_bone_transforms()
		assert_gt(absf(model.to_local(tip.global_position).z), 0.8, "%s: la punta está lejos, adelante" % cut)


func test_cape_never_jumps_while_moving() -> void:
	for path: String in _paths():
		for chain: String in ["L", "C", "R"]:
			var worst: float = _worst_jump(path, "hips_cape%s_4" % chain, 0.29)
			gut.p("Capa %s: salto más grande %.1f cm" % [chain, worst * 100.0])
			assert_lt(worst, 0.10, "La capa no salta")


## Arrancar, caminar, correr y frenar: cuánto se mueve la punta de un cuadro al otro, contra la cadera.
func _worst_jump(path: String, tip_bone: String, length: float) -> float:
	var model: PlayerModel = _model(path)
	model._anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var hips: int = skeleton.find_bone("hips")
	var bone: int = skeleton.find_bone(tip_bone)
	assert_gt(bone, -1, tip_bone)
	var last := Vector3.INF
	var worst: float = 0.0
	for frame: int in 60 * 5:
		var second: float = frame / 60.0
		model.update(0.0 if second < 0.5 or second > 4.0 else (2.0 if second < 2.0 else AGUCCI.move_speed), false, 1.0 / 60.0)
		model._anim.advance(1.0 / 60.0)
		var tip: Vector3 = skeleton.get_bone_global_pose(hips).affine_inverse() * skeleton.get_bone_global_pose(bone) * Vector3(0.0, length, 0.0)
		if last != Vector3.INF:
			worst = maxf(worst, tip.distance_to(last))
		last = tip
	return worst
