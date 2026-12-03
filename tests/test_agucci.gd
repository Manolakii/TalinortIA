extends "res://tests/helpers/kit_test.gd"
## Kit de Agucci: Hambre, Katana y Plomo, Paso de Sombra, Disolverse, Noche y Posesión.

var _kit: AgucciKit


func before_each() -> void:
	# Rocas y paredes de otro test (el autofree llega tarde y frenaban el Tajo).
	for node: Node in get_children():
		if node is StaticBody3D:
			node.free()
	make_player(&"agucci")
	_kit = _player.kit as AgucciKit
	_kit.kd = _kit.kd.duplicate()
	_player.aim_direction = Vector3.FORWARD


func _pump(frames: int) -> void:
	step(frames, [_kit._projectiles])


func test_hunger_zones() -> void:
	assert_true(_kit.is_lucid())
	assert_eq(_kit.outgoing_multiplier(), 1.0)
	_kit.add_hunger(50.0)
	assert_false(_kit.is_lucid())
	assert_almost_eq(_kit.outgoing_multiplier(), 1.25, 0.001, "+0,5% por punto de Hambre")
	_kit.add_hunger(50.0)
	assert_true(_kit.possessed, "Al 100%: Posesión")


func test_full_combo_damage() -> void:
	var enemy := enemy_at(Vector3(0, 0, -1.5), 1000.0)
	_slot.input._held[PlayerInput.Action.ATTACK] = true
	_pump(int(1.95 / DT))
	assert_almost_eq(1000.0 - enemy.health.current, 9.0 + 12.0 + 16.0 + 20.0 + 5 * 5.0, 0.01,
			"Cortes 9/12/16, patada 20, UZI 5 × 5")


func test_lucid_backstab_is_guaranteed_crit() -> void:
	var enemy := enemy_at(Vector3(0, 0, -1.5), 1000.0)
	enemy.facing = Vector3.FORWARD  # mira para el otro lado: Agucci está a su espalda
	_slot.input._held[PlayerInput.Action.ATTACK] = true
	_pump(8)
	assert_almost_eq(1000.0 - enemy.health.current, 9.0 * _player.data.crit_multiplier, 0.01,
			"Primer corte por la espalda en Lucidez: crítico de 175%")


func test_basic_hits_lower_hunger() -> void:
	enemy_at(Vector3(0, 0, -1.5), 1000.0)
	_kit.hunger = 50.0
	_slot.input._held[PlayerInput.Action.ATTACK] = true
	_pump(8)
	assert_lt(_kit.hunger, 50.0)


func test_shadow_step_kunai_then_dash() -> void:
	var enemy := enemy_at(Vector3(0, 0, -6), 1000.0)
	press(PlayerInput.Action.ABILITY)
	_pump(1)
	release(PlayerInput.Action.ABILITY)
	_pump(20)
	assert_almost_eq(1000.0 - enemy.health.current, 12.0, 0.01, "Kunai: 12 (es para moverse)")
	assert_eq(_kit.hunger, 20.0, "+20 de Hambre")
	assert_true(_kit._kunai_active, "El kunai queda marcado para reactivar")
	press(PlayerInput.Action.ABILITY)
	_pump(1)
	release(PlayerInput.Action.ABILITY)
	_pump(20)
	assert_false(_kit._kunai_active)
	assert_almost_eq(1000.0 - enemy.health.current, 12.0 + 20.0 + 3.0 * 6.0, 0.5,
			"Corte de sombra: 20 + 3 por metro (viajó 6 m)")
	assert_almost_eq(_kit.move_speed_multiplier(), 1.3, 0.001, "Impulso de sombra al llegar")


func test_dash_damage_grows_with_distance_and_caps() -> void:
	assert_almost_eq(_kit.dash_damage_for(2.0), 26.0, 0.01)
	assert_almost_eq(_kit.dash_damage_for(30.0), 55.0, 0.01, "Tope de 55")


func test_kunai_kill_does_not_add_hunger() -> void:
	enemy_at(Vector3(0, 0, -6), 10.0)
	press(PlayerInput.Action.ABILITY)
	_pump(20)
	assert_eq(_kit.hunger, 0.0, "Si mata con el kunai, no suma Hambre")


func test_dissolve_is_intangible() -> void:
	press(PlayerInput.Action.DODGE)
	_pump(1)
	release(PlayerInput.Action.DODGE)
	assert_true(_player.health.is_invulnerable())
	assert_false(_player.visual.visible, "Se hunde en su sombra")
	_pump(20)
	assert_true(_player.visual.visible)


func test_possession_walks_and_attacks_alone() -> void:
	var enemy := enemy_at(Vector3(4, 0, 0), 1000.0)
	_kit.add_hunger(100.0)
	_pump(2)
	assert_not_null(_player.move_override)
	assert_gt((_player.move_override as Vector2).x, 0.5, "Va solo hacia el enemigo")
	_player.global_position = Vector3(3, 0, 0)
	_pump(40)
	assert_lt(enemy.health.current, 1000.0, "Ataque automático")
	_pump(int(6.5 / DT))
	assert_false(_kit.possessed)
	assert_eq(_kit.hunger, 0.0, "Después de la Posesión, el Hambre vuelve a 0")
	assert_null(_player.move_override)


func test_possession_lasts_half_next_to_tali() -> void:
	var tali: PlayerCharacter = make_player(&"tali", 1)
	tali.global_position = Vector3(2, 0, 0)
	_kit.add_hunger(100.0)
	assert_almost_eq(_kit._possession_time, 3.0, 0.001)


func test_hunger_drops_near_tali() -> void:
	var tali: PlayerCharacter = make_player(&"tali", 1)
	tali.global_position = Vector3(2, 0, 0)
	_kit.hunger = 50.0
	_pump(60)
	assert_almost_eq(_kit.hunger, 47.0, 0.2, "Cerca de Tali baja 3 por segundo")


func test_night_echoes_every_hit() -> void:
	var enemy := enemy_at(Vector3(0, 0, -1.5), 1000.0)
	_kit.ult_charge = 100.0
	press(PlayerInput.Action.ULTIMATE)
	_pump(1)
	release(PlayerInput.Action.ULTIMATE)
	assert_eq(_kit.hunger, 50.0, "+50 de Hambre")
	_kit.hunger = 0.0
	_slot.input._held[PlayerInput.Action.ATTACK] = true
	_pump(12)
	_slot.input._held[PlayerInput.Action.ATTACK] = false
	_pump(10)
	assert_almost_eq(1000.0 - enemy.health.current, 18.0, 0.5, "El corte de 9 pega doble")


func test_shadow_bite_costs_life_and_resets_on_kill() -> void:
	enemy_at(Vector3(0, 0, -3), 30.0)
	_kit.add_hunger(100.0)
	_kit.kd.possession_auto_radius = 0.0
	press(PlayerInput.Action.ABILITY)
	_pump(1)
	release(PlayerInput.Action.ABILITY)
	assert_lt(_player.health.current, 90.0, "Cuesta 5% de la vida actual")
	_pump(15)
	assert_true(_kit.bite_cooldown.is_ready(), "Mató: se reinicia al instante")


func test_shadow_dash_does_not_slide_after_arriving() -> void:
	enemy_at(Vector3(0, 0, -8), 1000.0)
	press(PlayerInput.Action.ABILITY)
	_pump(1)
	release(PlayerInput.Action.ABILITY)
	_pump(20)
	press(PlayerInput.Action.ABILITY)
	_pump(1)
	release(PlayerInput.Action.ABILITY)
	_pump(20)
	assert_lte(_player._move_velocity.length(), _player.data.move_speed + 0.01,
			"Al llegar, frena: no sigue patinando con la velocidad del viaje")


func test_hunger_rises_mixing_basics_and_skills() -> void:
	enemy_at(Vector3(0, 0, -1.5), 5000.0)
	press(PlayerInput.Action.DODGE)
	_pump(1)
	release(PlayerInput.Action.DODGE)
	assert_eq(_kit.hunger, 6.0, "Disolverse suma 6")
	_pump(20)
	_kit.hunger = 40.0
	_slot.input._held[PlayerInput.Action.ATTACK] = true
	_pump(int(1.45 / DT))
	assert_gt(_kit.hunger, 36.0, "Un combo completo baja poco (~2,7)")


func test_kunai_sticks_in_front_of_walls_and_dash_goes_through() -> void:
	var rock := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4, 3, 1)
	shape.shape = box
	rock.add_child(shape)
	rock.collision_layer = 512  # roca (obstáculo)
	rock.position = Vector3(0, 1.5, -6)
	add_child_autofree(rock)
	await wait_physics_frames(2)
	var reach: float = _kit._range_until_obstacle(Vector3(0, 1.1, -0.5), Vector3.FORWARD, 12.0)
	assert_lt(reach, 5.0, "El kunai se clava antes de la roca, no la atraviesa")
	_kit._stick_kunai(Vector3(0, 0, -9), null)
	press(PlayerInput.Action.ABILITY)
	_pump(1)
	release(PlayerInput.Action.ABILITY)
	_pump(20)
	assert_almost_eq(_player.global_position.z, -9.0, 0.3, "Viaja hasta el kunai aunque haya una roca en el medio")
	assert_eq(_player.collision_mask, 515, "Recupera las colisiones al llegar")


func test_dissolve_goes_through_rocks_but_not_walls() -> void:
	press(PlayerInput.Action.DODGE)
	_pump(1)
	release(PlayerInput.Action.DODGE)
	assert_eq(_player.collision_mask, AgucciKit.WORLD_LAYER, "En la sombra solo lo frenan las paredes")
	_pump(20)
	assert_eq(_player.collision_mask, 515, "Al reaparecer vuelve a chocar con todo")


func test_kunai_does_not_fly_over_low_walls() -> void:
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(10, 0.8, 1)  # como la pared sur: bajita
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0, 0.4, 5)
	add_child_autofree(wall)
	await wait_physics_frames(2)
	var reach: float = _kit._range_until_obstacle(Vector3(0, 1.1, 0), Vector3.BACK, 12.0)
	assert_lt(reach, 5.0, "El kunai se clava en la pared bajita, no le pasa por arriba")
	var landing: Vector3 = _kit._clamp_to_walls(Vector3.ZERO, Vector3(0, 0, 9))
	assert_lt(landing.z, 4.5, "El viaje por la sombra no termina del otro lado de la pared")


func test_poison_on_an_enemy_that_disappears_does_not_break() -> void:
	RunState.add_upgrade(0, &"agucci_kunai_veneno")
	var enemy: TalinorteanoCegado = enemy_at(Vector3(0, 0, -3), 1000.0)
	_kit._on_kunai_hit(enemy, DamageInfo.new())
	enemy.free()
	for i: int in int(4.0 / DT):
		_kit.tick(DT)
	RunState.upgrades.clear()
	assert_true(true, "El veneno sobre un enemigo borrado no da error")


func test_yole_katana_replaces_uzi_with_a_dash() -> void:
	RunState.add_upgrade(0, &"agucci_katana_yole")
	var enemy := enemy_at(Vector3(0, 0, -1.5), 1000.0)
	_slot.input._held[PlayerInput.Action.ATTACK] = true
	_pump(int(1.22 / DT))
	_slot.input._held[PlayerInput.Action.ATTACK] = false
	_pump(10)
	assert_almost_eq(1000.0 - enemy.health.current, 9.0 + 12.0 + 16.0 + 5 * 5.0, 0.5,
			"3 cortes y el Tajo con el daño de la ráfaga (5 × 5)")
	# Pasa más allá del enemigo (cuánto, depende del reloj de física de los tests, que avanzan
	# los cuadros a mano).
	assert_lt(_player.global_position.z, -1.6, "El Tajo lo lleva para adelante, atravesando al enemigo")
	assert_false(_kit._in_shadow, "Vuelve a chocar con todo")


func test_reappears_even_if_the_dissolve_is_cut() -> void:
	_kit.do_dodge()
	assert_false(_player.visual.visible, "Se disuelve")
	_kit.cancel_scheduled()  # como la Posesión o caer a la mitad
	_pump(int(1.5 / DT))
	assert_true(_player.visual.visible, "Vuelve a aparecer solo (antes había que volver a esquivar)")
	assert_false(_kit._in_shadow, "Y vuelve a chocar con las rocas")


# --- Tablas del grupo (2026-12-03) ---

func test_kinetic_dagger_carries_overkill_to_the_next_attack() -> void:
	var kit := _player.kit as AgucciKit
	RunState.add_upgrade(0, &"agucci_daga")
	var victim := enemy_at(Vector3(0, 0, -1.5), 10.0)
	var kill: DamageInfo = kit.make_hit(50.0)
	kill.is_crit = false
	victim.receive_hit(kill)
	assert_gt(kit.kinetic_damage, 30.0, "Guarda lo que sobró")
	_player.health.current = 50.0
	var next: DamageInfo = kit.make_hit(10.0)
	assert_gt(next.amount, 40.0, "El próximo ataque lo suma")
	assert_almost_eq(_player.health.current, 53.0, 0.01, "Y cura 3")


func test_demonic_possession_hits_harder() -> void:
	var kit := _player.kit as AgucciKit
	kit.possessed = true
	var base: float = kit.outgoing_multiplier()
	RunState.add_upgrade(0, &"agucci_lucidez_amplia")
	assert_almost_eq(kit.outgoing_multiplier(), base * 1.1, 0.0001, "Lv 1: +10%")
