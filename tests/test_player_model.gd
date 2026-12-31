extends "res://tests/helpers/kit_test.gd"
## Modelo 3D de los personajes (primer modelo de prueba: Tali, 2026-11-26).


func test_tali_uses_her_model() -> void:
	RunState.start_run(1)
	var tali: PlayerCharacter = make_player(&"tali")
	assert_not_null(tali.model, "Tali carga su modelo de prueba")
	assert_false(tali.get_node("Visual/Body").visible, "La cápsula se esconde")
	assert_gt(tali.model.materials.size(), 0, "Los materiales del modelo destellan al recibir daño")
	assert_true(tali.model._anim.has_animation("Walk"), "Trae la animación de caminar")


func test_without_model_keeps_the_capsule() -> void:
	RunState.start_run(1)
	# Ya todos tienen modelo: se le saca al Croco por un momento.
	var data: CharacterData = Balance.get_character(&"croco")
	var path: String = data.model_path
	data.model_path = ""
	var croco: PlayerCharacter = make_player(&"croco")
	data.model_path = path
	assert_null(croco.model, "Sin modelo")
	assert_true(croco.get_node("Visual/Body").visible, "Sigue la cápsula")


func test_tali_is_as_tall_as_the_enemies() -> void:
	RunState.start_run(1)
	var tali: PlayerCharacter = make_player(&"tali")
	assert_eq(tali.data.model_height, 2.0, "Tali se ve de 2 m, como los enemigos")


func test_actions_and_fall_have_animations() -> void:
	RunState.start_run(1)
	var tali: PlayerCharacter = make_player(&"tali")
	for animation: StringName in [&"Idle", &"Walk", &"Run", &"Throw", &"Dodge", &"Down", &"Call"]:
		assert_true(tali.model.has_animation(animation), "Tiene %s" % animation)
	tali.model.update(5.6, false, 0.016)
	assert_eq(tali.model._current, "Run", "A velocidad normal corre")
	tali.play_model_action(&"Throw", 0.35)
	tali.model.update(5.6, false, 0.016)
	assert_eq(tali.model._current, "Throw", "La acción tapa la carrera")
	tali.model.update(0.0, true, 0.016)
	assert_eq(tali.model._current, "Down", "Caído: animación de caída")


func test_fury_swaps_to_the_beast_and_back() -> void:
	RunState.start_run(1)
	var tali: PlayerCharacter = make_player(&"tali")
	var normal: PlayerModel = tali.model
	var kit := tali.kit as TaliKit
	kit._enter_fury()
	assert_ne(tali.model, normal, "En Furia se ve la bestia")
	assert_true(tali.model.visible and not normal.visible, "Una sola a la vez")
	for animation: StringName in [&"Idle", &"Walk", &"Run", &"Dodge", &"Down", &"Claw1", &"Claw2", &"Claw3", &"Slam", &"Toss", &"Roar"]:
		assert_true(tali.model.has_animation(animation), "La bestia tiene %s" % animation)
	assert_eq(tali.model._current, "Roar", "Ruge al transformarse")
	kit._claw()
	tali.model.update(0.0, false, 0.016)
	assert_eq(tali.model._current, "Claw1", "Zarpazo")
	kit._exit_fury()
	assert_eq(tali.model, normal, "Al terminar la Furia vuelve el Tali normal")


func test_pipo_uses_his_model() -> void:
	RunState.start_run(1)
	var pipo: PlayerCharacter = make_player(&"pipo")
	assert_not_null(pipo.model, "Pipo carga su modelo de prueba")
	assert_eq(pipo.data.model_height, 2.0, "Del alto de los enemigos")
	for animation: StringName in [&"Idle", &"Walk", &"Run", &"Shoot", &"Dodge", &"Deploy", &"Order", &"Down"]:
		assert_true(pipo.model.has_animation(animation), "Tiene %s" % animation)


func test_pipo_shoots_without_stopping_his_legs() -> void:
	RunState.start_run(1)
	var pipo: PlayerCharacter = make_player(&"pipo")
	pipo.model.update(5.2, false, 0.016)
	pipo.kit._fire()
	pipo.model.update(5.2, false, 0.016)
	assert_eq(pipo.model._current, "Run", "Las piernas siguen corriendo")
	assert_true(pipo.model._overlay.is_playing(), "El brazo dispara encima")
	var shoot: Animation = pipo.model._overlay.get_animation(&"Shoot")
	for i: int in shoot.get_track_count():
		var bone: String = String(shoot.track_get_path(i).get_concatenated_subnames())
		assert_false(bone.begins_with("thigh") or bone.begins_with("hips"), "El disparo no toca %s" % bone)
	pipo.model.update(0.0, true, 0.016)
	assert_false(pipo.model._overlay.is_playing(), "Al caer se corta el disparo")
	assert_eq(pipo.model._current, "Down")


func test_pipo_deploys_and_calls_the_ship() -> void:
	RunState.start_run(1)
	var pipo: PlayerCharacter = make_player(&"pipo")
	pipo.kit._deploy_turret()
	pipo.model.update(0.0, false, 0.016)
	assert_eq(pipo.model._current, "Deploy", "Planta la torreta")
	pipo.model._action_left = 0.0
	pipo.kit._use_ultimate()
	pipo.model.update(0.0, false, 0.016)
	assert_eq(pipo.model._current, "Order", "Pide el bombardeo por radio")


func test_champaka_uses_his_model_and_animations() -> void:
	RunState.start_run(1)
	var champaka: PlayerCharacter = make_player(&"champaka")
	assert_not_null(champaka.model, "Champaka carga su modelo de prueba")
	assert_eq(champaka.data.model_height, 2.4, "El más grandote")
	for animation: StringName in [&"Idle", &"Walk", &"Run", &"Clap", &"Hug", &"HugSlam", &"Dodge", &"BellyHit", &"Bloom", &"Down"]:
		assert_true(champaka.model.has_animation(animation), "Tiene %s" % animation)
	var kit := champaka.kit as ChampakaKit
	kit._swipe()
	champaka.model.update(0.0, false, 0.016)
	assert_eq(champaka.model._current, "Clap", "Aplaude")
	champaka.model._action_left = 0.0
	kit.do_dodge()
	champaka.model.update(0.0, false, 0.016)
	assert_eq(champaka.model._current, "Dodge", "Panzazo")
	kit._land()
	champaka.model.update(0.0, false, 0.016)
	assert_eq(champaka.model._current, "BellyHit", "Panzazo de impacto")
	champaka.model._action_left = 0.0
	kit._use_ultimate()
	champaka.model.update(0.0, false, 0.016)
	assert_eq(champaka.model._current, "Bloom", "Clava el brazo para la Floración")
