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
	var croco: PlayerCharacter = make_player(&"croco")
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
