extends "res://tests/helpers/kit_test.gd"
## Burbuja del escudo (2026-12-31): se ve quién lo tiene, sin tapar al personaje.


func _flash() -> float:
	return float(_player._shield_material.get_shader_parameter("flash"))


func test_shows_with_shield_and_hides_without() -> void:
	make_player(&"tali")
	_player.health.add_shield(50.0)
	assert_true(_player._shield_bubble.visible)
	_player.health.clear_shield() if _player.health.has_method("clear_shield") else _player._on_shield_changed(0.0, 50.0)
	assert_false(_player._shield_bubble.visible)


func test_flashes_when_hit_but_not_while_it_wears_off() -> void:
	make_player(&"tali")
	_player._on_shield_changed(50.0, 50.0)
	await wait_seconds(0.4)
	assert_almost_eq(_flash(), 0.0, 0.01, "El destello es corto")
	_player._on_shield_changed(49.8, 50.0)
	await wait_process_frames(2)
	assert_almost_eq(_flash(), 0.0, 0.01, "Gastarse solo no destella")
	_player._on_shield_changed(30.0, 50.0)
	await wait_process_frames(2)
	assert_gt(_flash(), 0.3, "Absorber un golpe, sí")
