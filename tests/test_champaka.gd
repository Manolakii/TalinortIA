extends "res://tests/helpers/kit_test.gd"
## Kit del Capitán Champaka.

var _kit: ChampakaKit


func before_each() -> void:
	GameSettings.auto_revive_players = false
	RunState.start_run(1)
	make_player(&"champaka")
	_kit = _player.kit as ChampakaKit
	_player.aim_direction = Vector3.FORWARD


func after_each() -> void:
	GameSettings.auto_revive_players = true


func _enemy_hit(amount: float) -> DamageInfo:
	var info := DamageInfo.new()
	info.amount = amount
	info.attacker_team = DamageInfo.Team.ENEMIES
	info.origin = Vector3(0, 0, -2)
	return info


func _count_mushrooms() -> int:
	var count: int = 0
	for child: Node in get_children():
		if child is HealMushroom:
			count += 1
	return count


func test_takes_fifteen_percent_less() -> void:
	var start: float = _player.health.current
	_player.receive_hit(_enemy_hit(100.0))
	assert_almost_eq(start - _player.health.current, 85.0, 0.01)


func test_spores_grow_a_mushroom_every_100_damage() -> void:
	assert_eq(_count_mushrooms(), 0)
	_player.receive_hit(_enemy_hit(130.0))  # 110,5 recibidos
	assert_eq(_count_mushrooms(), 1, "Cada 100 de daño recibido, un hongo")
	assert_almost_eq(_kit.spores, 10.5, 0.01)


func test_basic_is_a_cone_hit_or_sometimes_a_clap() -> void:
	var front := enemy_at(Vector3(0, 0, -1.5), 1000.0)
	var behind := enemy_at(Vector3(0, 0, 1.5), 1000.0)
	_kit._swipe()
	assert_almost_eq(1000.0 - front.health.current, 23.0, 0.5, "Cono: 23")
	assert_eq(behind.health.current, 1000.0, "El cono no pega atrás")
	_kit._clap()
	assert_almost_eq(1000.0 - behind.health.current, 44.0, 0.5, "El Aplauso pega alrededor: 44")
	assert_almost_eq(_kit.clap_chance(), 0.2, 0.0001, "20% de Aplauso")
	RunState.add_upgrade(0, &"champaka_aplauso_rapido")
	assert_almost_eq(_kit.clap_chance(), 0.3, 0.0001, "Aplausos seguidos suma 10 puntos")


func test_mushrooms_heal_five() -> void:
	assert_eq(_kit.mushroom_heal(), 5.0)
	RunState.add_upgrade(0, &"champaka_hongos_gorditos")
	assert_almost_eq(_kit.mushroom_heal(), 7.0, 0.001, "Hongos gorditos Lv 1: +40%")
	RunState.add_upgrade(0, &"champaka_hongos_gorditos")
	assert_almost_eq(_kit.mushroom_heal(), 9.0, 0.001, "Lv 2: +80%")


func test_fertile_belly_hits_harder_when_hurt() -> void:
	assert_almost_eq(_kit.belly_damage(), 15.0, 0.01)
	RunState.add_upgrade(0, &"champaka_panzazo_hongo")
	_player.health.current = _player.health.max_health * 0.5
	assert_almost_eq(_kit.belly_damage(), 15.0 * 1.5, 0.01, "Lv 1: +1% por cada 1% que falta")


func test_belly_slide_is_not_invulnerable_but_reduces_damage() -> void:
	press(PlayerInput.Action.DODGE)
	step(1)
	assert_true(_kit.sliding)
	var start: float = _player.health.current
	_player.receive_hit(_enemy_hit(100.0))
	assert_almost_eq(start - _player.health.current, 100.0 * 0.85 * 0.6, 0.01, "Sin invulnerabilidad: 40% menos")
	release(PlayerInput.Action.DODGE)
	step(40)
	assert_false(_kit.sliding, "Termina el panzazo")
	assert_lt(_player.global_position.z, -0.5, "Avanza hacia donde apunta")


func test_bear_hug_crushes() -> void:
	var enemy := enemy_at(Vector3(0, 0, -1.5), 1000.0)
	press(PlayerInput.Action.ABILITY)
	step(1)
	assert_true(enemy.is_controlled, "Lo agarra")
	await wait_seconds(1.5)
	assert_false(enemy.is_controlled, "Lo suelta")
	assert_almost_eq(1000.0 - enemy.health.current, 80.0, 0.01, "Lo aplasta: 80")


func test_bear_hug_calms_furious_tali() -> void:
	var tali: PlayerCharacter = make_player(&"tali", 1)
	tali.global_position = Vector3(1, 0, 0)
	var tali_kit := tali.kit as TaliKit
	tali_kit._enter_fury()
	tali.health.current = 50.0
	press(PlayerInput.Action.ABILITY)
	step(1)
	assert_false(tali_kit.in_fury, "Le corta la Furia")
	assert_eq(tali_kit._lockout, 0.0, "Sin resaca")
	assert_almost_eq(tali.health.current, 60.0, 0.01, "Le cura 10")


func test_bear_hug_calms_possessed_agucci() -> void:
	var agucci: PlayerCharacter = make_player(&"agucci", 1)
	agucci.global_position = Vector3(1, 0, 0)
	var agucci_kit := agucci.kit as AgucciKit
	agucci_kit.possessed = true
	agucci.health.current = 40.0
	press(PlayerInput.Action.ABILITY)
	step(1)
	assert_false(agucci_kit.possessed, "Le corta la Posesión")
	assert_almost_eq(agucci.health.current, 50.0, 0.01, "Le cura 10")


func test_dad_protects_nearby_ally() -> void:
	var ally: PlayerCharacter = make_player(&"croco", 1)
	ally.global_position = Vector3(1.5, 0, 0)
	var start: float = ally.health.current
	ally.receive_hit(_enemy_hit(100.0))
	assert_almost_eq(start - ally.health.current, 90.0, 0.01, "Papá del grupo: 10% menos")


func test_bloom_heals_roots_and_no_longer_revives() -> void:
	var ally: PlayerCharacter = make_player(&"croco", 1)
	ally.global_position = Vector3(2, 0, 0)
	var kill := DamageInfo.new()
	kill.amount = 99999.0
	ally.health.apply_damage(kill)
	assert_true(ally.is_downed())
	var hurt: PlayerCharacter = make_player(&"pipo", 2)
	hurt.global_position = Vector3(-2, 0, 0)
	hurt.health.current = 50.0
	_player.health.current = 100.0
	var enemy := enemy_at(Vector3(0, 0, -3), 1000.0)
	_kit.ult_charge = 100.0
	press(PlayerInput.Action.ULTIMATE)
	step(1)
	var zone: FloracionZone = null
	for child: Node in get_children():
		if child is FloracionZone:
			zone = child
	assert_not_null(zone, "Brota el hongo")
	zone._physics_process(DT)
	assert_true(ally.is_downed(), "Ya no levanta caídos")
	assert_false(enemy.status.has(StatusEffects.CONFUSED), "Ya no confunde")
	assert_true(enemy.status.has(StatusEffects.ROOTED), "Enraíza")
	assert_almost_eq(hurt.health.current, 50.0 + 3.0 * FloracionZone.PULSE, 0.01, "24 en 8 s a los aliados")
	assert_almost_eq(_player.health.current, 100.0 + 35.0 / 8.0 * FloracionZone.PULSE, 0.01, "35 en 8 s a Champaka")
	assert_gt(zone._plants.size(), 20, "Brota un jardín de flores y hongitos")
	var before: int = _count_mushrooms()
	zone._active_time = 4.99
	zone._physics_process(DT)
	assert_eq(_count_mushrooms(), before + 1, "A los 5 s brota un hongo adentro")


func test_upgrades_change_numbers() -> void:
	RunState.add_upgrade(0, &"champaka_esporulacion")
	RunState.add_upgrade(0, &"champaka_papa_presente")
	assert_eq(_kit.spores_per_mushroom(), 85.0, "Esporulación Lv 1")
	assert_eq(_kit.dad_radius(), 5.0)
	assert_almost_eq(_kit.dad_reduction(), 0.12, 0.0001, "Papá presente Lv 1")


func test_world_root_relic_sends_a_line_of_roots() -> void:
	RunState.add_upgrade(0, &"champaka_raiz_mundial")
	var near := enemy_at(Vector3(0, 0, -1.5), 1000.0)
	var far := enemy_at(Vector3(0, 0, -5.0), 1000.0)
	_kit._basic_attack()
	await wait_seconds(0.3)
	assert_lt(far.health.current, 1000.0, "La raíz llega lejos")
	assert_lt(near.health.current, 1000.0 - 23.0, "Al de cerca le pega el golpe y la raíz")


func test_rooted_enemies_are_slow_and_weak() -> void:
	var enemy := enemy_at(Vector3(0, 0, -3), 1000.0)
	var speed: float = enemy.speed_multiplier()
	var hit: float = enemy.make_attack().amount
	enemy.status.apply(StatusEffects.ROOTED, 2.0)
	assert_almost_eq(enemy.speed_multiplier(), speed * 0.5, 0.001, "50% más lento")
	assert_almost_eq(enemy.make_attack().amount, hit * 0.85, 0.001, "15% menos de daño")


func test_fungal_dna_mushroom_boosts_whoever_takes_it() -> void:
	var mushroom: HealMushroom = _kit.spawn_mushroom(Vector3(5, 0, 5), 10.0)
	mushroom.boost = &"max_health"
	var before: float = _player.health.max_health
	mushroom.take(_player)
	assert_almost_eq(_player.health.max_health, before + 4.0, 0.01, "+4 de vida máxima para toda la partida")


func test_belly_slam_stuns_and_does_not_heal() -> void:
	var ally: PlayerCharacter = make_player(&"croco", 1)
	ally.global_position = Vector3(1, 0, 0)
	var hurt := DamageInfo.new()
	hurt.amount = 30.0
	ally.health.apply_damage(hurt)
	var ally_health: float = ally.health.current
	var enemy := enemy_at(Vector3(0, 0, -1.5), 1000.0)
	press(PlayerInput.Action.DODGE)
	step(1)
	release(PlayerInput.Action.DODGE)
	for i: int in 30:
		if enemy.health.current < 1000.0:
			break
		step(1)
	assert_lt(enemy.health.current, 1000.0, "Lo embiste")
	assert_true(enemy.status.has(StatusEffects.STUN), "Lo aturde")
	step(40)
	assert_false(_kit.sliding, "Terminó el panzazo")
	assert_eq(ally.health.current, ally_health, "Ya no cura al caer")
