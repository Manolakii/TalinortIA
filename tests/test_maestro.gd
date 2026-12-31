extends "res://tests/helpers/kit_test.gd"
## Maestro Uwey (rework del grupo, 2026-12-03): Vasija de espíritus, combo de bastón, Kanji Místico,
## Salto de Bastón y Alma de la Tortuga.

var _kit: MaestroKit


func before_each() -> void:
	RunState.start_run(1)  # sin objetos ni almas que hayan quedado de otros tests
	make_player(&"maestro")
	_kit = _player.kit as MaestroKit
	_player.aim_direction = Vector3.FORWARD


func after_each() -> void:
	if is_instance_valid(_kit) and is_instance_valid(_kit.turtle):
		_kit.turtle.free()


func test_staff_combo_is_four_hits_and_the_fourth_launches() -> void:
	var enemy := enemy_at(Vector3(0, 0, -1.5), 5000.0)
	for i: int in 4:
		_kit._staff_hit(i)
	assert_almost_eq(5000.0 - enemy.health.current, 18.0 * 3 + 32.0, 1.0, "18 + 18 + 18 + 32")
	assert_true(enemy.status.has(StatusEffects.STUN), "El cuarto lo levanta")


func test_souls_come_from_kills_and_unlock_milestones() -> void:
	var victim := enemy_at(Vector3(0, 0, -1.5), 5.0)
	var hit: DamageInfo = _kit.make_hit(50.0, DamageInfo.Kind.BASIC)
	victim.receive_hit(hit)
	assert_almost_eq(_kit.souls, 1.0, 0.001, "Un alma por enemigo rematado")
	assert_false(_kit.has_spin())
	_kit.add_souls(24.0)
	assert_true(_kit.has_spin(), "25 almas: golpe giratorio")
	var charges: int = _kit.dodge_cooldown.max_charges
	_kit.add_souls(25.0)
	assert_eq(_kit.dodge_cooldown.max_charges, charges + 1, "50 almas: una carga más de Salto")
	assert_false(_kit.available_kanjis().has(MaestroKit.Kanji.BLACK))
	_kit.add_souls(50.0)
	assert_true(_kit.available_kanjis().has(MaestroKit.Kanji.BLACK), "100 almas: Kanji Negro")
	_kit.add_souls(50.0)
	assert_almost_eq(_player.modifiers.get_total(&"damage"), 0.25, 0.001, "150 almas: +25%")
	_kit.add_souls(50.0)
	assert_almost_eq(_player.modifiers.get_total(&"damage"), 0.5, 0.001, "200 almas: +50%")


func test_lingering_soul_adds_decimal_souls() -> void:
	RunState.add_upgrade(0, &"maestro_alma_persistente")
	_kit.add_souls(1.0)
	assert_almost_eq(_kit.souls, 1.1, 0.0001, "Con decimales")


func test_combo_is_a_deck_and_does_not_reset() -> void:
	for i: int in 3:
		_kit._staff_step()
		_kit._attack_timer = 0.0
	_kit.tick(5.0)
	assert_eq(_kit._combo_index, 3, "Aunque pase el tiempo, el próximo es el cuarto")


func test_starts_with_only_the_red_kanji() -> void:
	assert_eq(_kit.available_kanjis(), [MaestroKit.Kanji.RED] as Array[int])
	RunState.add_upgrade(0, &"maestro_kanji_serenidad")
	assert_true(_kit.available_kanjis().has(MaestroKit.Kanji.GREEN), "La mejora desbloquea el verde")


func test_kanji_cycles_and_picks_the_visible_one() -> void:
	RunState.add_upgrade(0, &"maestro_kanji_serenidad")
	_kit._start_kanji()
	assert_eq(_kit.current_kanji(), MaestroKit.Kanji.RED)
	_kit._update_kanji(0.6)
	assert_eq(_kit.current_kanji(), MaestroKit.Kanji.GREEN, "Cada 0,5 s cambia")
	_kit._choose_kanji()
	assert_true(_kit.is_reflecting(), "Eligió el verde: devuelve golpes")
	assert_false(_kit.kanji_cooldown.is_ready(), "Arranca el cooldown")


func test_kanji_expires_after_ten_seconds() -> void:
	_kit._start_kanji()
	_kit._update_kanji(10.1)
	assert_eq(_kit.kanji_time, -1.0, "Se apaga solo")
	assert_false(_kit.kanji_cooldown.is_ready())


func test_green_kanji_reflects_damage() -> void:
	var attacker := enemy_at(Vector3(0, 0, -2), 1000.0)
	_kit._green_kanji()
	var start: float = _player.health.current
	var hit: DamageInfo = attacker.make_attack()
	hit.amount = 30.0
	_player.receive_hit(hit)
	assert_eq(_player.health.current, start, "No recibe el golpe")
	assert_almost_eq(1000.0 - attacker.health.current, 30.0, 0.5, "Se lo devuelve")


func test_red_kanji_dashes_and_spins() -> void:
	var enemy := enemy_at(Vector3(0, 0, -5.5), 1000.0)
	_kit._red_kanji()
	# El dash lo mueve el PlayerCharacter; acá lo ponemos donde termina y corremos el kit.
	_player.global_position = Vector3(0, 0, -5)
	_kit.tick(0.3)
	assert_almost_eq(1000.0 - enemy.health.current, 100.0, 1.0, "Lo cruza (40) y el giro del final (60)")


func test_black_kanji_two_cuts() -> void:
	var enemy := enemy_at(Vector3(0, 0, -3), 1000.0)
	_kit._black_kanji()
	step(60)
	assert_almost_eq(1000.0 - enemy.health.current, 160.0, 1.0, "Dos cortes de 80")


func test_blue_kanji_whirlpool_pulls_and_hurts() -> void:
	var enemy := enemy_at(Vector3(0, 0, -6), 1000.0)
	_player.aim_point = Vector3(0, 0, -5)
	_kit._blue_kanji()
	await wait_seconds(1.2)
	assert_lt(enemy.health.current, 1000.0, "Daña")
	assert_gt(enemy.global_position.z, -6.0, "Lo atrae al centro")


func test_pole_vault_bounces_off_allies() -> void:
	var ally: PlayerCharacter = make_player(&"croco", 1)
	ally.global_position = Vector3(0, 0, -4.5)
	_kit._bounces = 0
	_kit._pole_landing(Vector3.FORWARD)
	assert_eq(_kit._bounces, 0, "Lejos del aliado no rebota")
	_player.global_position = Vector3(0, 0, -4.5)
	_kit._pole_landing(Vector3.FORWARD)
	assert_eq(_kit._bounces, 1, "Al lado de un aliado, vuelve a saltar")


func test_spirit_turtle_fights_and_blocks_ult_charge() -> void:
	var enemy := enemy_at(Vector3(0, 0, -4), 5000.0)
	_kit.ult_charge = 100.0
	assert_true(_kit._use_ultimate())
	assert_not_null(_kit.turtle)
	assert_true(_kit.ult_active())
	_kit.add_ult(50.0)
	_kit.ult_charge = 0.0
	_kit.add_ult(50.0)
	assert_eq(_kit.ult_charge, 0.0, "La barra no se carga mientras está la tortuga")
	await wait_seconds(1.5)
	assert_lt(enemy.health.current, 5000.0, "La tortuga pega sola")


func test_turtle_specials_are_used_once() -> void:
	_kit._use_ultimate()
	var turtle: SpiritTurtle = _kit.turtle
	turtle._start_special(SpiritTurtle.Special.SHELL)
	assert_almost_eq(_player.health.shield, 10.0, 0.01, "Caparazón: 10 de escudo")
	turtle._end_special()
	turtle._choose_special(null)
	assert_ne(turtle._special, SpiritTurtle.Special.SHELL, "No lo repite")


func test_accelerator_empowers_instead_of_the_turtle() -> void:
	RunState.add_special(0, &"acelerador_espiritual")
	_kit._use_ultimate()
	assert_null(_kit.turtle, "Sin tortuga")
	assert_true(_kit.has_black_kanji(), "Todos los hitos de la Vasija")
	assert_almost_eq(_player.modifiers.get_total(&"damage"), 0.5, 0.001)


## Pedidos del grupo del 2026-12-31: saltar no corta el kanji y pegar casi no frena.
func test_jumping_keeps_the_kanji_spinning() -> void:
	_kit._start_kanji()
	_kit.do_dodge()
	assert_true(_kit.kanji_time >= 0.0, "Sigue girando")
	assert_true(_kit.kanji_cooldown.is_ready(), "Y no gastó el cooldown")


func test_kanji_picked_in_the_air_comes_out_on_landing() -> void:
	RunState.add_upgrade(0, &"maestro_kanji_serenidad")
	_kit._start_kanji()
	_kit._update_kanji(0.6)
	_kit.do_dodge()
	step(2)
	press(PlayerInput.Action.ABILITY)
	step(1)
	release(PlayerInput.Action.ABILITY)
	assert_true(_kit.kanji_time >= 0.0, "En el aire todavía no sale")
	step(90)
	assert_true(_kit.is_reflecting(), "Al caer sale el que eligió, el verde")
	assert_eq(_kit.kanji_time, -1.0)


func test_jumping_keeps_the_black_cuts() -> void:
	var enemy := enemy_at(Vector3(0, 0, -3), 1000.0)
	_kit._black_kanji()
	_kit.do_dodge()
	# Solo el kit: acá los cuadros son simulados y el salto lo llevaría lejísimo.
	for i: int in 60:
		_kit.tick(DT)
	assert_almost_eq(1000.0 - enemy.health.current, 160.0, 1.0, "Los dos cortes salen igual")


func test_jumping_still_cuts_the_staff() -> void:
	var enemy := enemy_at(Vector3(0, 0, -1.5), 1000.0)
	_kit._staff_step(0)
	_kit.do_dodge()
	step(60)
	assert_eq(enemy.health.current, 1000.0, "El golpe del bastón sí se cancela")


func test_jumping_keeps_the_green_kanji() -> void:
	_kit._green_kanji()
	_kit.do_dodge()
	assert_true(_kit.is_reflecting())


func test_staff_barely_slows_the_maestro() -> void:
	for step_index: int in 5:
		_kit._staff_step(step_index)
		assert_gte(_player._action_move_multiplier, 0.75, "Golpe %d: se mueve casi libre" % (step_index + 1))


func test_kanji_sign_shows_the_drawing_and_goes_away() -> void:
	_kit.add_souls(100.0)
	_kit._start_kanji()
	_kit._update_kanji(0.0)
	var kanji_sign: KanjiSign = _kit.kanji_sign
	assert_true(kanji_sign.is_shown(), "Gira arriba de la cabeza")
	assert_eq(kanji_sign.kanji, _kit.current_kanji())
	assert_eq(_kit.hud_abilities()[0]["kanji"], _kit.current_kanji(), "El HUD muestra el mismo")
	_kit._choose_kanji(MaestroKit.Kanji.RED)
	assert_false(kanji_sign.is_shown(), "Elegido: destella y se apaga")
	kanji_sign._process(KanjiSign.PICK_TIME + 0.05)
	assert_false(kanji_sign.visible)


func test_every_kanji_has_its_two_drawings() -> void:
	for index: int in KanjiSign.FILES.size():
		assert_not_null(KanjiSign.texture(index))
		assert_not_null(KanjiSign.ink(index))
		assert_true(KanjiSign.texture(index).get_image().has_mipmaps(), "Sin mipmaps, de lejos hace ruido")


func test_souls_bar_marks_every_milestone() -> void:
	_kit.add_souls(100.0)
	var bar: Dictionary = _kit.hud_bar()
	assert_almost_eq(float(bar["value"]), 0.5, 0.001, "100 de 200")
	assert_eq(bar["flames"], [0.125, 0.25, 0.5, 0.75, 1.0])
