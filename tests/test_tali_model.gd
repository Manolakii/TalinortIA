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


## La Furia nueva (2026-12-30): las 11 animaciones que pide el kit, con los golpes en su momento.
func test_fury_has_every_animation_and_its_height() -> void:
	var model := PlayerModel.new()
	add_child_autofree(model)
	assert_true(model.setup(TALI.model_variants[&"furia"], TALI.model_height), "Carga")
	for animation: StringName in [&"Idle", &"Walk", &"Run", &"Dodge", &"Down", &"Claw1", &"Claw2", &"Claw3", &"Slam", &"Toss", &"Roar"]:
		assert_true(model.has_animation(animation), "Falta %s" % animation)
	assert_eq(model.materials.size(), 1, "Un solo material: se dibuja de una vez")
	assert_not_null(model.materials[0].albedo_texture, "Con su textura pintada")


## El juego hace el daño del Aplastón a los 0,63 del largo de la animación: ahí las manos están abajo.
func test_fury_slam_reaches_the_floor_when_it_hits() -> void:
	var model := PlayerModel.new()
	add_child_autofree(model)
	model.setup(TALI.model_variants[&"furia"], TALI.model_height)
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var heights: Array[float] = []
	for part: float in [0.0, 0.4, 0.63]:
		model._anim.play(&"Slam")
		model._anim.seek(model.length_of(&"Slam") * part, true)
		heights.append((model.global_transform.affine_inverse() * skeleton.global_transform
				* skeleton.get_bone_global_pose(skeleton.find_bone("fingers2.R"))).origin.y)
	gut.p("Altura del puño: quieto %.2f, en el aire %.2f, al pegar %.2f" % heights)
	assert_gt(heights[1], heights[0] + 0.5, "En el aire, los puños arriba")
	assert_lt(heights[2], 0.25, "Al pegar, en el piso")


## Las puntas del tapado pegaban saltos y se daban vuelta al caminar y correr (2026-12-30).
## Se recorre lo que pasa jugando: arrancar, caminar, correr, esquivar corriendo y frenar.
func test_coat_never_jumps_while_moving() -> void:
	var worst: float = _worst_jump(TALI.model_path, "hips_coat", "_3", 9, 0.24)
	gut.p("Salto más grande del ruedo entre dos cuadros: %.1f cm" % (worst * 100.0))
	assert_lt(worst, 0.09, "El ruedo no salta de un cuadro a otro")


func test_fury_vest_and_tail_never_jump_while_moving() -> void:
	var path: String = TALI.model_variants[&"furia"]
	var vest: float = _worst_jump(path, "hips_coat", "_3", 9, 0.13)
	var tail: float = _worst_jump(path, "hips_tail", "_7", 1, 0.12)
	gut.p("Salto más grande: chaleco %.1f cm, punta de la cola %.1f cm" % [vest * 100.0, tail * 100.0])
	assert_lt(vest, 0.09, "Los faldones no saltan")
	assert_lt(tail, 0.14, "La punta de la cola tampoco")


## Cuánto se mueve de un cuadro al otro, contra la cadera, la punta de los huesos que se piden.
func _worst_jump(path: String, prefix: String, suffix: String, count: int, length: float) -> float:
	var model := PlayerModel.new()
	add_child_autofree(model)
	model.setup(path, TALI.model_height)
	model._anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var hem: Array[int] = []
	for i: int in skeleton.get_bone_count():
		if skeleton.get_bone_name(i).begins_with(prefix) and skeleton.get_bone_name(i).ends_with(suffix):
			hem.append(i)
	assert_eq(hem.size(), count, "Los huesos de la punta")
	var hips: int = skeleton.find_bone("hips")
	var last: Dictionary[int, Vector3] = {}
	var worst: float = 0.0
	for frame: int in 60 * 6:
		var second: float = frame / 60.0
		var speed: float = 0.0 if second < 0.5 or second > 5.0 else (2.0 if second < 2.0 else 5.6)
		if frame == 60 * 4:
			model.play_action(&"Dodge", 0.3)
		model.update(speed, false, 1.0 / 60.0)
		model._anim.advance(1.0 / 60.0)
		var body: Transform3D = skeleton.get_bone_global_pose(hips).affine_inverse()
		for bone: int in hem:
			var pose: Transform3D = body * skeleton.get_bone_global_pose(bone)
			var tip: Vector3 = pose * Vector3(0.0, length, 0.0)
			if last.has(bone):
				worst = maxf(worst, tip.distance_to(last[bone]))
			last[bone] = tip
	return worst
