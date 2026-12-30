extends GutTest
## Que la pelea se lea (2026-12-29): frases que no se salen ni se enciman, golpeados que no quedan
## blancos, antorchas que no cruzan los carteles y árboles que no atraviesan la pared.


func _phrases() -> FloatingPhrases:
	var camera := Camera3D.new()
	add_child_autofree(camera)
	camera.position = Vector3(0, 20, 14)
	camera.rotation_degrees.x = -55.0
	camera.fov = 32.0
	camera.make_current()
	var phrases := FloatingPhrases.new()
	add_child_autofree(phrases)
	await wait_process_frames(2)
	phrases._layout()
	await wait_process_frames(1)
	return phrases


func _rects(phrases: FloatingPhrases) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for phrase: FloatingPhrases.Phrase in phrases._phrases:
		rects.append(Rect2(phrase.label.position, phrase.size))
	return rects


func test_phrases_never_leave_the_screen() -> void:
	var phrases := await _phrases()
	var screen: Vector2 = phrases.get_viewport().get_visible_rect().size
	var camera: Camera3D = phrases.get_viewport().get_camera_3d()
	# Alguien justo en cada borde y en cada esquina.
	var edges: Array[Vector2] = [Vector2(0, 0.5), Vector2(1, 0.5), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(1, 0), Vector2(0, 1)]
	for edge: Vector2 in edges:
		phrases.show_phrase("¡Se la dio contra la columna! %s" % edge, camera.project_position(edge * screen, 25.0), Color.WHITE)
	assert_eq(_rects(phrases).size(), edges.size())
	for phrase: FloatingPhrases.Phrase in phrases._phrases:
		assert_true(phrase.label.visible, phrase.label.text)
	for rect: Rect2 in _rects(phrases):
		assert_true(Rect2(0, FloatingPhrases.MARGIN_TOP - 1.0, screen.x,
				screen.y - FloatingPhrases.MARGIN_TOP - FloatingPhrases.MARGIN_BOTTOM + 2.0).encloses(rect), str(rect))


func test_someone_far_off_screen_is_not_shown() -> void:
	var phrases := await _phrases()
	phrases.show_phrase("¿Quién apagó la luz?", Vector3(-60, 0, 0), Color.WHITE)
	assert_false(phrases._phrases[0].label.visible)


func test_phrases_together_do_not_overlap() -> void:
	# En el medio y contra el borde de arriba.
	for height: float in [0.5, 0.02]:
		var phrases := await _phrases()
		var screen: Vector2 = phrases.get_viewport().get_visible_rect().size
		var spot: Vector3 = phrases.get_viewport().get_camera_3d().project_position(screen * Vector2(0.5, height), 25.0)
		for i: int in FloatingPhrases.MAX_SHOWN:
			phrases.show_phrase("¡Abrazo de oso %d!" % i, spot + Vector3.RIGHT * i * 0.2, Color.WHITE)
		var rects: Array[Rect2] = _rects(phrases)
		for i: int in rects.size():
			for j: int in range(i + 1, rects.size()):
				assert_false(rects[i].intersects(rects[j]), "%s y %s" % [rects[i], rects[j]])


func test_one_phrase_per_speaker_and_a_limit() -> void:
	var phrases := await _phrases()
	var speaker := Node3D.new()
	add_child_autofree(speaker)
	phrases.show_phrase("¡Hola!", Vector3.ZERO, Color.WHITE, 1.0, speaker)
	phrases.show_phrase("¡Chau!", Vector3.ZERO, Color.WHITE, 1.0, speaker)
	assert_eq(phrases._phrases.size(), 1)
	assert_eq(phrases._phrases[0].label.text, "¡Chau!")
	for i: int in 12:
		phrases.show_phrase("Frase %d" % i, Vector3(i * 4, 0, 0), Color.WHITE)
	assert_eq(phrases._phrases.size(), FloatingPhrases.MAX_SHOWN)


func test_numbers_stay_in_the_world() -> void:
	for text: String in ["7", "1250", "1250!", "+35 oro", "+1200", "¡!"]:
		assert_false(DamageNumbers.is_phrase(text), text)
	for text: String in ["¡PUM!", "Bloqueado", "¡Refuerzos!"]:
		assert_true(DamageNumbers.is_phrase(text), text)


func test_many_hits_do_not_keep_it_white() -> void:
	var target: Combatant = load("res://scenes/enemies/gronk.tscn").instantiate()
	add_child_autofree(target)
	target.clear_flash_materials()
	var material := StandardMaterial3D.new()
	target.register_flash_material(material)
	target.flash()
	var first: int = target._last_flash
	assert_almost_eq(material.emission_energy_multiplier, Balance.combat.flash_energy, 0.01)
	target.flash()
	assert_eq(target._last_flash, first, "El segundo golpe pegado no vuelve a destellar")
	assert_lt(Balance.combat.flash_energy, 0.6)


func test_torches_leave_the_door_signs_clear() -> void:
	for x: int in range(-20, 21):
		var spot: Vector3 = NightVeil.clear_of_doors(Vector3(x, 0, -11))
		for door: float in NightVeil.DOORS_X:
			assert_gt(absf(spot.x - door), 1.9, "Antorcha en %.1f" % spot.x)
	assert_eq(NightVeil.clear_of_doors(Vector3(7, 0, 5)), Vector3(7, 0, 5), "Lejos de las puertas no se mueve")


func test_outer_trees_do_not_cross_the_wall() -> void:
	for spot: Vector3 in [Vector3(3, 0, -16.8), Vector3(-9, 0, 17), Vector3(24.8, 0, 2), Vector3(-25, 0, -8)]:
		var moved: Vector3 = RoomDecor._outside_the_wall(spot, 2.0)
		assert_true(absf(moved.x) - 2.0 >= RoomDecor.WALL_OUTSIDE.x - 0.01
				or absf(moved.z) - 2.0 >= RoomDecor.WALL_OUTSIDE.y - 0.01, str(moved))
