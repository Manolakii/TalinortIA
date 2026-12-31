extends "res://tests/helpers/kit_test.gd"
## El modelo del Croco y su arma adaptativa (2026-12-30).

const CROCO: CharacterData = preload("res://data/characters/croco.tres")


func _kit_of(player: PlayerCharacter) -> CrocoKit:
	return player.kit as CrocoKit


func test_model_has_every_animation_and_its_height() -> void:
	var model := PlayerModel.new()
	add_child_autofree(model)
	assert_true(model.setup(CROCO.model_path, CROCO.model_height), "Carga")
	for animation: StringName in [&"Idle", &"Walk", &"Run", &"Dodge", &"Down", &"Shotgun", &"Pistol", &"Rifle", &"Aim", &"Snipe", &"Rail"]:
		assert_true(model.has_animation(animation), "Falta %s" % animation)
	assert_not_null(model.materials[0].albedo_texture, "Con su textura pintada")


func test_weapon_follows_what_he_does() -> void:
	RunState.start_run(1)
	var croco: PlayerCharacter = make_player(&"croco")
	var kit: CrocoKit = _kit_of(croco)
	var weapon: CrocoWeapon = kit._weapon
	kit.mode = CrocoKit.Mode.SHOTGUN
	kit._update_weapon(0.1)
	assert_eq(weapon.form, CrocoWeapon.Form.SHOTGUN)
	kit.mode = CrocoKit.Mode.RIFLE
	kit._update_weapon(0.1)
	assert_eq(weapon.form, CrocoWeapon.Form.RIFLE)
	kit._start_charge()
	kit._update_weapon(0.1)
	assert_eq(weapon.form, CrocoWeapon.Form.SNIPER, "El Contrato se tira con el francotirador")
	kit._cancel_charge()
	kit._use_ultimate()
	kit._update_weapon(0.1)
	assert_eq(weapon.form, CrocoWeapon.Form.CANNON, "El Riel, con el cañón")
	kit._end_rail()
	kit._update_weapon(0.1)
	assert_eq(weapon.form, CrocoWeapon.Form.RIFLE)


func test_weapon_shows_only_the_parts_of_its_form() -> void:
	var model := PlayerModel.new()
	add_child_autofree(model)
	model.setup(CROCO.model_path, CROCO.model_height)
	var weapon := CrocoWeapon.new()
	add_child_autofree(weapon)
	assert_eq(weapon.attach(model).size(), 1, "Todas las piezas comparten el material")
	for form: CrocoWeapon.Form in CrocoWeapon.PARTS:
		weapon.set_form(form)
		for i: int in 30:
			weapon._process(1.0 / 60.0)
		var shown: Array = weapon._nodes.keys().filter(func(part: String) -> bool: return weapon._nodes[part].visible)
		var wanted: Array = CrocoWeapon.PARTS[form].keys() + ["Nucleo", "Tambor"]
		shown.sort()
		wanted.sort()
		assert_eq(shown, wanted)
		assert_gt(weapon._muzzles[form], 0.3, "La boca queda adelante de la mano")


func test_poncho_and_tail_never_jump_while_moving() -> void:
	var poncho: float = _worst_jump("hips_poncho_3", 0.17)
	var tail: float = _worst_jump("hips_tail_7", 0.12)
	gut.p("Salto más grande: poncho %.1f cm, punta de la cola %.1f cm" % [poncho * 100.0, tail * 100.0])
	assert_lt(poncho, 0.09, "El poncho no salta")
	assert_lt(tail, 0.14, "La punta de la cola tampoco")


## Arrancar, caminar, correr y frenar: cuánto se mueve la punta de un cuadro al otro, contra la cadera.
func _worst_jump(tip_bone: String, length: float) -> float:
	var model := PlayerModel.new()
	add_child_autofree(model)
	model.setup(CROCO.model_path, CROCO.model_height)
	model._anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var hips: int = skeleton.find_bone("hips")
	var bone: int = skeleton.find_bone(tip_bone)
	assert_gt(bone, -1, tip_bone)
	var last := Vector3.INF
	var worst: float = 0.0
	for frame: int in 60 * 5:
		var second: float = frame / 60.0
		model.update(0.0 if second < 0.5 or second > 4.0 else (2.0 if second < 2.0 else 6.6), false, 1.0 / 60.0)
		model._anim.advance(1.0 / 60.0)
		var tip: Vector3 = skeleton.get_bone_global_pose(hips).affine_inverse() * skeleton.get_bone_global_pose(bone) * Vector3(0.0, length, 0.0)
		if last != Vector3.INF:
			worst = maxf(worst, tip.distance_to(last))
		last = tip
	return worst
