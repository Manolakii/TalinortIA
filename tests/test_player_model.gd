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
