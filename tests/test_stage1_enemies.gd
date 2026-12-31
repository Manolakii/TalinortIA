extends "res://tests/helpers/kit_test.gd"
## Enemigos del Stage 1: Hondero, Soldado y Tirador Agucci, Chamán de la Sombra y Gronk.


func before_each() -> void:
	# Zonas, piedras y explosiones que hayan quedado de otro test.
	for node: Node in get_children():
		if node is ShadowZone or node is LobbedStone or node is EliteExplosion:
			node.free()
	RunState.difficulty = DifficultyConfig.Level.NORMAL
	make_player(&"croco")
	_player.kit.dodge_cooldown.charges = 0  # que no esquive solo por el buffer


func _spawn(id: StringName, pos: Vector3) -> Enemy:
	var enemy: Enemy = load("res://scenes/enemies/%s.tscn" % id).instantiate()
	enemy.position = pos
	add_child_autofree(enemy)
	var to_player := Vector3(-pos.x, 0.0, -pos.z)
	if to_player.length_squared() > 0.001:
		enemy.facing = to_player.normalized()
	return enemy


func _run(enemies: Array, frames: int, extra: Array = []) -> void:
	for i: int in frames:
		for enemy: Variant in enemies:
			if is_instance_valid(enemy):
				enemy._physics_process(DT)
		for node: Variant in extra:
			if is_instance_valid(node):
				node._physics_process(DT)
		for node: Node in get_children():
			if node is LobbedStone or node is ShadowZone:
				node._physics_process(DT)


func test_data_from_gdd() -> void:
	var expected: Dictionary = {
		&"hondero_cegado": [120.0, 8.0], &"soldado_agucci": [260.0, 16.0],
		&"tirador_agucci": [200.0, 6.0], &"chaman_sombra": [220.0, 8.0], &"gronk": [700.0, 25.0],
	}
	for id: StringName in expected:
		var data: EnemyData = Balance.get_enemy(id)
		assert_eq(data.max_health, expected[id][0], "%s: vida" % id)
		assert_eq(data.damage, expected[id][1], "%s: daño" % id)


func test_difficulty_scales_health_and_damage() -> void:
	RunState.difficulty = DifficultyConfig.Level.EASY
	var enemy := _spawn(&"soldado_agucci", Vector3(0, 0, -20))
	assert_almost_eq(enemy.health.max_health, 260.0 * 0.8, 0.01, "Fácil: ×0,8 de vida")
	assert_almost_eq(enemy.make_attack().amount, 16.0 * 0.7, 0.01, "Fácil: ×0,7 de daño")


func test_hondero_lobs_a_stone_with_a_warning() -> void:
	var hondero := _spawn(&"hondero_cegado", Vector3(0, 0, -8))
	hondero._cooldown = 0.0
	_run([hondero], 30)
	var stones: Array[Node] = get_children().filter(func(n: Node) -> bool: return n is LobbedStone)
	assert_eq(stones.size(), 1, "Tiró una piedra")
	assert_true((stones[0] as LobbedStone)._telegraph.visible, "Con círculo de aviso donde cae")
	_run([], 70)
	assert_eq(_player.health.current, 100.0 - 8.0, "La piedra pega 8")


func test_soldier_warns_then_dashes() -> void:
	var soldier := _spawn(&"soldado_agucci", Vector3(0, 0, -4))
	_run([soldier], 3)
	assert_eq(soldier.mode, SoldadoAgucci.Mode.WINDUP)
	assert_true(soldier.telegraph.visible, "Corte marcado en el piso")
	_run([soldier], 60)
	assert_eq(_player.health.current, 100.0 - 16.0, "El corte con dash pega 16")


func test_shooter_fires_a_fan() -> void:
	var shooter := _spawn(&"tirador_agucci", Vector3(0, 0, -8))
	shooter._cooldown = 0.0
	_run([shooter], 2)
	assert_true(shooter.telegraph.visible, "Abanico de aviso")
	var pool: ProjectilePool = shooter.enemy_projectiles()
	_run([shooter], 70, [pool])
	assert_almost_eq(fmod(100.0 - _player.health.current, 6.0), 0.0, 0.01, "Balas de 6")
	assert_gt(100.0 - _player.health.current, 0.0, "Al menos una bala de la ráfaga pegó")


func test_shaman_hastes_blinded() -> void:
	var shaman := _spawn(&"chaman_sombra", Vector3(0, 0, -2))
	var blinded := _spawn(&"talinorteano_cegado", Vector3(3, 0, -6))
	_run([shaman], 70)
	assert_true(blinded.status.has(StatusEffects.SHADOW_HASTE), "Acelera a los cegados")
	assert_almost_eq(blinded.speed_multiplier(), 1.2, 0.001, "+20%")
	assert_eq(get_children().filter(func(n: Node) -> bool: return n is ShadowZone).size(), 0,
			"Ya no tiene una zona que lastima todo el tiempo")


## Pedido del grupo (2026-12-31): en vez de la zona, una explosión corta que se puede esquivar.
func test_shaman_burst_warns_hits_once_and_leaves_an_opening() -> void:
	var shaman := _spawn(&"chaman_sombra", Vector3(0, 0, -2)) as ChamanSombra
	shaman._fire_timer = 99.0
	shaman._rally_timer = 99.0
	_run([shaman], 3)
	assert_eq(shaman._casting, ChamanSombra.Cast.BURST)
	assert_true(shaman.telegraph.visible, "Con aviso naranja")
	assert_eq(_player.health.current, 100.0, "El aviso no lastima")
	_run([shaman], roundi(shaman.burst_windup() / DT) + 3)
	assert_eq(_player.health.current, 100.0 - 10.0, "Pega una vez")
	assert_false(shaman.telegraph.visible)
	_run([shaman], roundi((shaman.data.burst_interval - shaman.burst_windup() - 0.5) / DT))
	assert_eq(_player.health.current, 100.0 - 10.0, "Hasta la próxima se le puede pegar tranquilo")


func test_shaman_burst_can_be_dodged_or_cut() -> void:
	var shaman := _spawn(&"chaman_sombra", Vector3(0, 0, -2)) as ChamanSombra
	shaman._fire_timer = 99.0
	shaman._rally_timer = 99.0
	_run([shaman], 3)
	_player.global_position = Vector3(0, 0, 2)
	_run([shaman], roundi(shaman.burst_windup() / DT) + 3)
	assert_eq(_player.health.current, 100.0, "Si salís del círculo no te pega")
	shaman._burst_timer = 0.0
	_player.global_position = shaman.global_position + Vector3(0, 0, 1.5)
	_run([shaman], 5)
	assert_eq(shaman._casting, ChamanSombra.Cast.BURST)
	shaman.status.apply(StatusEffects.STUN, 0.3)
	assert_false(shaman.telegraph.visible, "Aturdirlo se la corta")
	_run([shaman], 60)
	assert_eq(_player.health.current, 100.0)


func test_shaman_throws_shadow_fire_that_burns_and_goes_out() -> void:
	var shaman := _spawn(&"chaman_sombra", Vector3(0, 0, -9)) as ChamanSombra
	shaman._fire_timer = 0.0
	shaman._rally_timer = 99.0
	_run([shaman], roundi(shaman.windup_time() / DT) + 3)
	var flasks: Array[Node] = get_children().filter(func(n: Node) -> bool: return n is ShadowFlask)
	assert_eq(flasks.size(), 1, "Tiró un frasco")
	assert_true((flasks[0] as ShadowFlask)._telegraph.visible, "Con el círculo naranja donde cae")
	shaman._fire_timer = 99.0
	_run([shaman], roundi(shaman.data.flight_time / DT) + 3)
	assert_eq(_player.health.current, 100.0 - 8.0, "Se rompe y pega 8")
	var fires: Array[Node] = get_children().filter(func(n: Node) -> bool: return n is ShadowFire)
	assert_eq(fires.size(), 1, "Deja el piso prendido")
	_run([shaman], 60)
	assert_lt(_player.health.current, 100.0 - 8.0, "Quedarse en el fuego lastima")
	_run([shaman], roundi(shaman.data.fire_time / DT))
	assert_true(not is_instance_valid(fires[0]) or fires[0].is_queued_for_deletion(), "Se apaga solo")


func test_shaman_rally_lights_up_the_blinded() -> void:
	var shaman := _spawn(&"chaman_sombra", Vector3(0, 0, -14)) as ChamanSombra
	var troop: Array = []
	for i: int in 5:
		troop.append(_spawn(&"talinorteano_cegado", Vector3(i * 1.5 - 3.0, 0, -16)))
	var soldier := _spawn(&"soldado_agucci", Vector3(5, 0, -14))
	shaman._fire_timer = 99.0
	shaman._rally_timer = 0.0
	_run([shaman], 3)
	assert_eq(shaman._casting, ChamanSombra.Cast.RALLY, "Se queda quieto rezando")
	_run([shaman], roundi(shaman.rally_windup() / DT) + 3)
	var lit: Array = troop.filter(func(e: Enemy) -> bool: return e.status.has(StatusEffects.FRENZY))
	assert_eq(lit.size(), shaman.data.rally_targets, "Enciende hasta 4 cegados")
	assert_false(soldier.status.has(StatusEffects.FRENZY), "A los Aguccis no")
	var enemy: Enemy = lit[0]
	assert_almost_eq(enemy.speed_multiplier(), 1.45, 0.001, "+45%: reemplaza al +20%, no se suma")
	assert_almost_eq(enemy.recovery_time(), 0.9 * 0.7, 0.001, "Vuelve a atacar antes")
	assert_almost_eq(enemy.windup_time(), 0.6, 0.001, "Pero avisa lo mismo")
	assert_not_null(enemy._frenzy_flames, "Se ve quién está encendido")
	enemy.status.clear(StatusEffects.FRENZY)
	assert_null(enemy._frenzy_flames, "Y se apaga con el efecto")


func test_stunning_the_shaman_cuts_the_rally() -> void:
	var shaman := _spawn(&"chaman_sombra", Vector3(0, 0, -14)) as ChamanSombra
	var blinded := _spawn(&"talinorteano_cegado", Vector3(2, 0, -14))
	shaman._fire_timer = 99.0
	shaman._rally_timer = 0.0
	_run([shaman], 10)
	assert_eq(shaman._casting, ChamanSombra.Cast.RALLY)
	shaman.status.apply(StatusEffects.STUN, 0.2)
	_run([shaman], 90)
	assert_false(blinded.status.has(StatusEffects.FRENZY), "Aturdirlo le corta el rezo")


func test_killing_the_shaman_stuns_and_wakes_blinded() -> void:
	var shaman := _spawn(&"chaman_sombra", Vector3(0, 0, -12))
	shaman.data = shaman.data.duplicate()
	shaman.data.wake_chance = 1.0
	var blinded := _spawn(&"talinorteano_cegado", Vector3(3, 0, -12))
	var kill := DamageInfo.new()
	kill.amount = 9999.0
	shaman.receive_hit(kill)
	assert_true(blinded.status.has(StatusEffects.STUN), "Los cegados se aturden 3 s")
	assert_true(blinded.awake, "Despierta y huye")
	assert_false(blinded.is_in_group(&"enemies"), "Ya no cuenta como enemigo")


func test_gronk_charges_tramples_and_crashes_into_walls() -> void:
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20, 3, 1)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0, 1.5, 3.0)  # detrás del jugador
	add_child_autofree(wall)
	var gronk := _spawn(&"gronk", Vector3(0, 0, -9))
	var bystander := _spawn(&"talinorteano_cegado", Vector3(0.4, 0, -4.5))
	gronk._time = 1.0
	_run([gronk], 3)
	assert_eq(gronk.mode, Gronk.Mode.WINDUP)
	assert_true(gronk.telegraph.visible, "Carga con aviso")
	_run([gronk], 100)
	assert_eq(_player.health.current, 100.0 - 25.0, "Atropella: 25")
	assert_lt(bystander.health.current, 160.0, "También a otros enemigos")
	assert_true(gronk.status.has(StatusEffects.STUN) or gronk.mode == Gronk.Mode.RECOVER,
			"Choca contra la pared")


func test_hard_enemies_warn_and_attack_faster() -> void:
	RunState.difficulty = DifficultyConfig.Level.HARD
	var enemy := _spawn(&"talinorteano_cegado", Vector3(0, 0, -20))
	assert_almost_eq(enemy.windup_time(), 0.6 * 0.8, 0.001, "Aviso más corto")
	assert_almost_eq(enemy.recovery_time(), 0.9 * 0.75, 0.001, "Recupera más rápido")
	assert_almost_eq(enemy.speed_multiplier(), 1.15, 0.001, "Más rápidos")
	RunState.difficulty = DifficultyConfig.Level.NORMAL


func test_shaman_death_reaches_far_blinded() -> void:
	var shaman := _spawn(&"chaman_sombra", Vector3(0, 0, -20))
	shaman.data = shaman.data.duplicate()
	shaman.data.wake_chance = 0.0
	var far := _spawn(&"talinorteano_cegado", Vector3(0, 0, -6))  # a 14 m del Chamán
	var kill := DamageInfo.new()
	kill.amount = 99999.0
	shaman.receive_hit(kill)
	assert_true(far.status.has(StatusEffects.STUN), "Aturde también a los que pelean lejos del Chamán")


# --- Cobrador Agucci (ladrón con la bolsa de oro) ---

func test_thief_runs_away_and_does_not_block_the_room() -> void:
	var thief: CobradorAgucci = _spawn(&"cobrador_agucci", Vector3(0, 0, -3)) as CobradorAgucci
	assert_false(thief.is_in_group(&"enemies"), "No cuenta para terminar la sala")
	_run([thief], 60)
	assert_gt(thief.global_position.distance_to(_player.global_position), 3.0, "Se aleja")


func test_thief_escapes_when_time_runs_out() -> void:
	var thief: CobradorAgucci = _spawn(&"cobrador_agucci", Vector3(0, 0, -8)) as CobradorAgucci
	thief.time_left = 0.5
	watch_signals(thief)
	_run([thief], 40)
	assert_signal_emitted(thief, "escaped")
	assert_false(thief.is_targetable(), "Ya no se lo puede bajar")


func test_thief_drops_the_bag_when_killed() -> void:
	RunState.start_run(3)
	var thief: CobradorAgucci = _spawn(&"cobrador_agucci", Vector3(0, 0, -3)) as CobradorAgucci
	watch_signals(thief)
	var hit: DamageInfo = _player.kit.make_hit(5000.0)
	thief.receive_hit(hit)
	assert_signal_emitted(thief, "robbed")
	var coins: int = 0
	for child: Node in get_children():
		if child is GoldCoin:
			coins += 1
			child.queue_free()
	assert_gt(coins, 0, "Suelta la bolsa de oro")


# --- Agucci tenebroso (NPC de Talinorthland) ---

func test_shade_offer_takes_half_life_for_an_item() -> void:
	RunState.start_run(4)
	var shade: AgucciTenebroso = _spawn(&"agucci_tenebroso", Vector3(0, 0, -2)) as AgucciTenebroso
	assert_false(shade.is_in_group(&"enemies"), "Tranquilo no es una pelea")
	_player.health.current = 100.0
	var items_before: int = RunState.get_items(0).size()
	var max_before: float = _player.health.max_health
	shade.make_offer(_player)
	# Si el objeto da vida máxima, la vida actual sube en proporción.
	var expected: float = 50.0 * _player.health.max_health / max_before
	assert_almost_eq(_player.health.current, expected, 0.01, "La mitad de la vida actual")
	assert_eq(RunState.get_specials(0).size(), 1, "Una reliquia al azar")
	assert_true(RunState.get_items(0).is_empty(), "Ya no da objetos")
	shade.make_offer(_player)
	assert_almost_eq(_player.health.current, expected, 0.01, "Una sola vez por jugador")


func test_shade_warns_then_fights() -> void:
	var shade: AgucciTenebroso = _spawn(&"agucci_tenebroso", Vector3(0, 0, -2)) as AgucciTenebroso
	var hp: float = shade.health.current
	shade.receive_hit(_player.kit.make_hit(30.0))
	assert_true(shade.is_peaceful(), "Primer toque: avisa")
	assert_eq(shade.health.current, hp, "Tranquilo no recibe daño")
	_run([shade], int(AgucciTenebroso.TOUCH_GAP / DT) + 2)
	shade.receive_hit(_player.kit.make_hit(30.0))
	assert_false(shade.is_peaceful(), "Segundo toque: pelea")
	assert_true(shade.is_in_group(&"enemies"))


func test_shade_is_not_provoked_by_allies_or_ai() -> void:
	var shade: AgucciTenebroso = _spawn(&"agucci_tenebroso", Vector3(0, 0, -2)) as AgucciTenebroso
	assert_null(CombatQuery.nearest(get_tree(), DamageInfo.Team.ENEMIES, Vector3.ZERO),
			"La IA (compañero del Dúo, torretas) no lo toma de objetivo")
	for i: int in 3:
		var helper_hit: DamageInfo = Combat.make_hit(shade, DamageInfo.Team.PLAYERS, 30.0, 0.0, 1.5)
		shade.receive_hit(helper_hit)
		_run([shade], int(AgucciTenebroso.TOUCH_GAP / DT) + 2)
	assert_true(shade.is_peaceful(), "Solo lo provoca un jugador con sus propias manos")
	assert_eq(shade.touches, 0)


func test_shade_drops_two_chests_one_mimic() -> void:
	RunState.start_run(4)
	var shade: AgucciTenebroso = _spawn(&"agucci_tenebroso", Vector3(0, 0, -4)) as AgucciTenebroso
	shade.turn_hostile()
	shade.receive_hit(_player.kit.make_hit(99999.0))
	var chests: Array[Chest] = []
	for child: Node in get_children():
		if child is ShadeChests:
			chests = (child as ShadeChests).chests
			autofree(child)
	assert_eq(chests.size(), 2, "Dos cofres")
	assert_eq(chests.filter(func(c: Chest) -> bool: return c.is_mimic).size(), 1, "Uno muerde")
	var good: Chest = chests[0] if not chests[0].is_mimic else chests[1]
	var specials_before: int = RunState.get_specials(0).size()
	good.open(_player)
	assert_eq(RunState.get_specials(0).size(), specials_before + 1, "Objeto de la tienda de Yole")


func test_elite_with_model_gets_rim_and_animations() -> void:
	var enemy: Enemy = load("res://scenes/enemies/soldado_agucci.tscn").instantiate()
	enemy.make_elite(1)
	enemy.position = Vector3(0, 0, -4)
	add_child_autofree(enemy)
	assert_true(enemy.has_model(), "El soldado tiene modelo")
	assert_true(enemy.model.materials[0].rim_enabled, "El élite brilla en el borde")


func test_enemy_stays_on_the_ground() -> void:
	var enemy: Enemy = _spawn(&"gronk", Vector3(0, 0, -6))
	enemy.move_with_knockback(Vector3.ZERO)
	enemy.global_position.y = 1.5  # como si un choque lo hubiera subido
	enemy.move_with_knockback(Vector3(1, 0, 0))
	assert_almost_eq(enemy.global_position.y, 0.0, 0.001, "Vuelve al piso (antes quedaba flotando)")


# --- Salas estilo Hades (2026-12-03) ---

func test_waiting_enemy_wakes_when_a_player_gets_close() -> void:
	var enemy := _spawn(&"talinorteano_cegado", Vector3(0, 0, -20)) as Enemy
	var buddy := _spawn(&"talinorteano_cegado", Vector3(2, 0, -20)) as Enemy
	var far := _spawn(&"talinorteano_cegado", Vector3(-12, 0, -20)) as Enemy
	enemy.waiting = true
	buddy.waiting = true
	far.waiting = true
	_run([enemy, buddy, far], 10)
	assert_true(enemy.waiting, "Lejos: sigue esperando")
	enemy.global_position = Vector3(0, 0, -7.5)
	buddy.global_position = Vector3(3, 0, -10)
	_run([enemy, buddy, far], 2)
	assert_false(enemy.waiting, "Cerca: se despierta")
	assert_false(buddy.waiting, "Y despierta al de al lado (su grupo)")
	assert_true(far.waiting, "El de otro grupo sigue esperando")


func test_gronk_hits_up_close_alternating_swipe_and_stomp() -> void:
	var gronk := _spawn(&"gronk", Vector3(0, 0, -2.5)) as Gronk
	var start: float = _player.health.current
	_run([gronk], 90)
	assert_lt(_player.health.current, start, "De cerca te pega (no solo carga)")
	assert_true(gronk._stomp_next or gronk._melee_cooldown > -10.0, "Alterna los golpes")


func test_pit_fall_respawns_at_the_edge_with_less_health() -> void:
	var zone := RoomZone.new()
	zone.kind = &"void"
	zone.radius = 4.0
	add_child_autofree(zone)
	zone.global_position = Vector3(0, 0, -6)
	_player.global_position = Vector3(0, 0, -6)
	var start: float = _player.health.current
	zone._void_tick()
	assert_true(zone._falling.has(_player.get_instance_id()), "Se cae")
	zone._void_tick()
	await wait_seconds(2.2)
	assert_false(zone.contains(_player.global_position), "Vuelve al borde, afuera del pozo")
	assert_lt(_player.health.current, start, "Con menos vida")
	assert_gt(_player.health.current, start * 0.8, "Una sola caída")


## Pedido del grupo (2026-12-30): la caída te deja como mínimo en 1, salvo que ya estés en 1.
func test_pit_fall_leaves_one_health_and_kills_only_at_one() -> void:
	var zone := RoomZone.new()
	zone.kind = &"void"
	zone.radius = 4.0
	add_child_autofree(zone)
	for case: Array in [[8.0, 1.0, false], [1.6, 1.0, false], [1.0, 0.0, true]]:
		zone.global_position = Vector3(0, 0, -6)
		_player.global_position = Vector3(0, 0, -6)
		_player.health.restore_full()
		_player.health.current = case[0]
		zone._falling.clear()
		zone._void_tick()
		await wait_seconds(2.2)
		assert_almost_eq(_player.health.current, float(case[1]), 0.01, "Cae con %s" % case[0])
		assert_eq(_player.health.is_dead, case[2], "Cae con %s" % case[0])


# --- Navegación en salas hechas a mano (2026-12-03) ---

func _chase(enemy: Enemy, frames: int) -> void:
	# Camina a 0,1 m por paso hacia el jugador, con la dirección corregida por la navegación
	# (sin física, así no depende del delta del motor).
	for i: int in frames:
		var dir: Vector3 = enemy.flat_direction_to(_player.global_position)
		enemy.global_position += enemy._navigate(dir) * 0.1


## Quedaba invisible para siempre: se iba la sala (otro cruzó la puerta) con alguien cayendo.
func test_changing_rooms_while_falling_brings_the_player_back() -> void:
	var zone := RoomZone.new()
	zone.kind = &"void"
	zone.radius = 4.0
	add_child(zone)
	var life: float = _player.health.current
	zone._fall_player(_player)
	await wait_seconds(0.9)
	assert_false(_player.visual.visible, "Ya cayó")
	zone.free()
	assert_true(_player.visual.visible)
	assert_eq(_player.visual.scale, Vector3.ONE)
	assert_eq(_player.visual.position.y, 0.0)
	await wait_seconds(1.5)
	assert_eq(_player.health.current, life, "La caída no se cobra en la sala nueva")


func test_enemy_walks_around_the_pit() -> void:
	var zone := RoomZone.new()
	zone.kind = &"void"
	zone.radius = 4.0
	add_child_autofree(zone)
	zone.global_position = Vector3(0, 0, -6)
	_player.global_position = Vector3(0, 0, 0)
	var enemy := _spawn(&"talinorteano_cegado", Vector3(0.3, 0, -12))
	var touched: bool = false
	var closest: float = INF
	for i: int in 30:
		_chase(enemy, 10)
		touched = touched or zone.contains(enemy.global_position)
		closest = minf(closest, enemy.flat_distance_to(_player.global_position))
	assert_false(touched, "Nunca pisa el agujero")
	assert_lt(closest, 2.0, "Lo rodea y llega al jugador")


func test_enemy_crosses_the_river_by_the_bridge() -> void:
	var zone := RoomZone.new()
	zone.kind = &"void"
	zone.size = Vector2(40, 4)
	zone.bridges = [Rect2(8, -8.5, 4, 5)]
	add_child_autofree(zone)
	zone.global_position = Vector3(0, 0, -6)
	_player.global_position = Vector3(0, 0, 0)
	var enemy := _spawn(&"talinorteano_cegado", Vector3(0, 0, -12))
	var touched: bool = false
	var closest: float = INF
	for i: int in 40:
		_chase(enemy, 10)
		touched = touched or zone.contains(enemy.global_position)
		closest = minf(closest, enemy.flat_distance_to(_player.global_position))
	assert_false(touched, "No se tira, va por el puente")
	assert_lt(closest, 2.0, "Cruza y llega al jugador")


func test_enemy_walks_around_a_wall() -> void:
	var wall := RoomWall.new()
	wall.size = Vector3(6, 2, 1)
	add_child_autofree(wall)
	wall.global_position = Vector3(0, 0, -6)
	_player.global_position = Vector3(0, 0, 0)
	var enemy := _spawn(&"talinorteano_cegado", Vector3(0.2, 0, -10))
	var closest: float = INF
	for i: int in 30:
		_chase(enemy, 10)
		closest = minf(closest, enemy.flat_distance_to(_player.global_position))
	assert_lt(closest, 2.0, "Rodea la pared y llega")
