extends "res://tests/helpers/kit_test.gd"
## Objetos especiales de Yole Sajor, el stock de la tienda y las mejoras de tienda de los kits.


func before_each() -> void:
	RunState.start_run(12)
	make_player(&"croco")


func after_each() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		node.free()
	for child: Node in get_children():
		if child is HealMushroom or child is GoldCoin:
			child.free()


func _give(item: StringName) -> void:
	RunState.add_special(0, item)


# --- Tienda ---

func test_stock_has_four_items_not_owned() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var stock: Array[SpecialItem] = Balance.shop.roll_stock([&"statik"], 0, rng)
	assert_eq(stock.size(), 4)
	for item: SpecialItem in stock:
		assert_ne(item.id, &"statik", "No ofrece lo que ya tenés")
		assert_ne(item.rarity, SpecialItem.Rarity.CURSED, "Las malditas no se venden")


func test_prices_follow_rarity() -> void:
	assert_eq(Balance.shop.price_of(Balance.shop.get_item(&"piedra_suerte")), 62, "Común 62")
	assert_eq(Balance.shop.price_of(Balance.shop.get_item(&"statik")), 150, "Rara 150")
	assert_eq(Balance.shop.price_of(Balance.shop.get_item(&"corona_lider")), 600, "Legendaria 600")
	assert_lt(Balance.economy.starting_gold, 150, "Al arrancar no alcanza para una rara")


func test_kit_shop_upgrade_variants_are_exclusive() -> void:
	var rng := RandomNumberGenerator.new()
	for i: int in 20:
		rng.seed = i
		var offered: CharacterUpgrade = Balance.upgrades.shop_upgrade_for(&"tali", [&"tali_entiende_gronk"], rng, [SpecialItem.Rarity.LEGENDARY])
		assert_false(String(offered.id).begins_with("tali_entiende_"), "Con una variante comprada, ya no hay más")
	var normal: Array[CharacterUpgrade] = Balance.upgrades.available_for(&"tali", [])
	for upgrade: CharacterUpgrade in normal:
		assert_false(upgrade.shop_only, "Las de tienda no salen en el 1 de 3")


func test_croco_double_contract() -> void:
	RunState.add_upgrade(0, &"croco_contrato_doble")
	assert_eq((_player.kit as CrocoKit).contract_cooldown.max_charges, 2)


# --- Efectos ---

func test_gronk_scale_reflects_melee_hits() -> void:
	_give(&"escama_gronk")
	var enemy := enemy_at(Vector3(0, 0, -1.5), 1000.0)
	var hit: DamageInfo = enemy.make_attack()
	hit.is_melee = true
	_player.receive_hit(hit)
	assert_almost_eq(1000.0 - enemy.health.current, 20.0, 1.0, "Le devuelve 20")


func test_statik_charges_walking_and_chains() -> void:
	_give(&"statik")
	_player.specials._last_position = _player.global_position
	_player.global_position += Vector3(30, 0, 0)
	_player.specials._physics_process(DT)
	assert_eq(_player.specials.statik, 100.0, "Caminando se llena")
	var first := enemy_at(Vector3(30, 0, -1.5), 1000.0)
	var second := enemy_at(Vector3(32, 0, -1.5), 1000.0)
	_player.specials._on_hit_landed(_player.kit.make_hit(10.0, DamageInfo.Kind.BASIC), first)
	assert_lt(second.health.current, 1000.0, "El rayo salta a otro")
	assert_eq(_player.specials.statik, 0.0)


func test_twilight_fragment_echoes_crits() -> void:
	_give(&"fragmento_crepusculo")
	var enemy := enemy_at(Vector3(0, 0, -1.5), 1000.0)
	var crit: DamageInfo = _player.kit.make_hit(40.0)
	crit.is_crit = true
	enemy.receive_hit(crit)
	var after_hit: float = enemy.health.current
	await wait_seconds(0.4)
	assert_lt(enemy.health.current, after_hit, "El eco repite el golpe")


func test_spare_kunai_explodes_after_dodging() -> void:
	_give(&"kunai_repuesto")
	var enemy := enemy_at(Vector3(0.5, 0, 0), 1000.0)
	_player.start_dodge(Vector3.RIGHT * -1.0, 2.0, 0.2)
	_player.specials._physics_process(DT)
	await wait_seconds(0.7)
	assert_lt(enemy.health.current, 1000.0, "El kunai explota")


func test_uwey_core_refunds_every_third_ability() -> void:
	_give(&"nucleo_uwey")
	var contract: AbilityCooldown = (_player.kit as CrocoKit).contract_cooldown
	for i: int in 3:
		contract.refill()
		_player.specials._physics_process(DT)
		contract.use()
		_player.specials._physics_process(DT)
	assert_true(contract.is_ready(), "La tercera no gasta cooldown")


func test_crown_gets_you_up_once() -> void:
	_give(&"corona_lider")
	var kill := DamageInfo.new()
	kill.amount = 9999.0
	kill.attacker_team = DamageInfo.Team.ENEMIES
	_player.receive_hit(kill)
	assert_true(_player.is_crown_reviving(), "La corona lo está levantando")
	# Bug del grupo: si era el último en pie, se terminaba la partida igual.
	var run: Node = load("res://scripts/run/stage_run.gd").new()
	run.players.append(_player)
	assert_false(run._all_players_down(), "Mientras la corona lo levanta, no cuenta como caído")
	run.free()
	await wait_seconds(1.4)
	assert_false(_player.health.is_dead, "Se levanta solo")
	assert_false(_player.is_crown_reviving())
	assert_almost_eq(_player.health.ratio(), 0.4, 0.01, "Con el 40%")
	assert_false(_player.crown_ready(), "Una sola vez por planeta")
	RunState.stage += 1
	assert_true(_player.crown_ready(), "En el planeta siguiente, otra vez")
	RunState.stage -= 1


func test_bottomless_vase_doubles_gold() -> void:
	_give(&"vasija_sin_fondo")
	var chance: float = Balance.economy.vase_drop_chance
	Balance.economy.vase_drop_chance = 1.0
	var vase := Vase.new()
	add_child(vase)
	vase.smash(_player)
	Balance.economy.vase_drop_chance = chance
	var total: int = 0
	for child: Node in get_children():
		if child is GoldCoin:
			total += (child as GoldCoin).value
	var gold: Vector2i = Balance.economy.vase_gold[0]
	assert_between(total, gold.x * 2, gold.y * 2, "El doble de lo que da una vasija")


func test_bombito_hastes_allies_on_ultimate() -> void:
	_give(&"bombito")
	var ally: PlayerCharacter = make_player(&"tali", 1)
	ally.global_position = Vector3(2, 0, 0)
	Events.ultimate_used.emit(_player)
	assert_true(ally.status.has(StatusEffects.BOMBITO))
	assert_true(_player.status.has(StatusEffects.BOMBITO))


# --- Objetos nuevos (pedido del grupo, 2026-11-15) ---

func test_mailman_boots_speed_after_dodge() -> void:
	_give(&"botas_cartero")
	_player.start_dodge(Vector3.RIGHT, 2.0, 0.2)
	_player.specials._physics_process(DT)
	assert_true(_player.status.has(StatusEffects.MAILMAN))


func test_clover_sometimes_dodges() -> void:
	_give(&"trebol_gronk")
	var avoided: int = 0
	for i: int in 400:
		if _player._try_avoid(DamageInfo.new()) != "":
			avoided += 1
	assert_between(avoided, 15, 70, "Más o menos 10%")


func test_mate_heals_when_the_room_ends() -> void:
	_give(&"mate_birig")
	_player.health.current = 50.0
	Events.room_finished.emit()
	assert_almost_eq(_player.health.current, 50.0 + _player.health.max_health * 0.15, 0.5)


func test_gronk_tooth_hits_elites_harder() -> void:
	_give(&"diente_gronk")
	var common := enemy_at(Vector3(0, 0, -2), 1000.0)
	var elite := enemy_at(Vector3(2, 0, -2), 1000.0)
	elite.is_elite = true
	var hit: DamageInfo = _player.kit.make_hit(50.0)
	hit.is_crit = false
	common.receive_hit(hit.clone())
	elite.receive_hit(hit.clone())
	assert_almost_eq((1000.0 - elite.health.current) / (1000.0 - common.health.current), 1.2, 0.01)


func test_yole_cape_shields_once_per_room() -> void:
	_give(&"capa_yole")
	var hit := DamageInfo.new()
	hit.amount = _player.health.max_health * 0.75
	hit.attacker_team = DamageInfo.Team.ENEMIES
	_player.receive_hit(hit)
	assert_almost_eq(_player.health.shield, _player.health.max_health * 0.3, 0.5, "Escudo al bajar del 30%")
	_player.health.clear_shield()
	_player.health.make_invulnerable(0.0)
	var small := DamageInfo.new()
	small.amount = 1.0
	small.attacker_team = DamageInfo.Team.ENEMIES
	_player.receive_hit(small)
	assert_eq(_player.health.shield, 0.0, "Una sola vez por sala")



# --- Black Market (documento del grupo, 2026-11-20) ---

func test_mystery_box_odds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var counts: Array[int] = [0, 0, 0, 0, 0]
	for i: int in 4000:
		counts[Balance.shop.roll_box(rng)] += 1
	assert_between(counts[SpecialItem.Rarity.CURSED], 580, 820, "~17,5% maldita")
	assert_between(counts[SpecialItem.Rarity.RARE], 2880, 3120, "~75% rara")
	assert_between(counts[SpecialItem.Rarity.EPIC], 130, 280, "~5% épica")
	assert_between(counts[SpecialItem.Rarity.LEGENDARY], 60, 150, "~2,5% legendaria")
	assert_eq(Balance.shop.mystery_box_price, Balance.economy.starting_gold, "Vale lo que el oro inicial")


func test_cursed_relic_lowers_a_stat() -> void:
	var before: float = _player.outgoing_damage_multiplier()
	_give(&"cuerno_roto")
	assert_almost_eq(_player.outgoing_damage_multiplier(), before - 0.075, 0.0001)


func test_trade_off_relic() -> void:
	var base_health: float = _player.health.max_health
	_give(&"dieta_talinorteana")
	assert_eq(_player.health.max_health, base_health - 15.0)
	assert_almost_eq(_player.kit.attack_speed(), 1.2, 0.0001)


func test_executioner_finishes_low_enemies() -> void:
	_give(&"ejecutor")
	var enemy := enemy_at(Vector3(0, 0, -3), 1000.0)
	enemy.health.current = 130.0
	var hit: DamageInfo = _player.kit.make_hit(20.0)
	hit.is_crit = false
	enemy.receive_hit(hit)
	assert_true(enemy.health.is_dead, "Por debajo del 12%, muere")


func test_poison_stacks_up_to_three() -> void:
	_give(&"venenoso")
	var enemy := enemy_at(Vector3(0, 0, -3), 1000.0)
	for i: int in 5:
		_player.specials._add_poison(enemy)
	assert_eq(_player.specials.poison_stacks(enemy), 3)
	_player.specials._tick_poison(0.6)
	assert_almost_eq(1000.0 - enemy.health.current, 9.0, 0.5, "3 cargas: 9 cada medio segundo")


# --- Reliquias nuevas (tablas del grupo, 2026-12-03) ---

func _hit_kind(enemy: Enemy, amount: float, kind: DamageInfo.Kind) -> float:
	var before: float = enemy.health.current
	var info: DamageInfo = _player.kit.make_hit(amount, kind)
	if info.is_crit:
		info.amount /= _player.crit_multiplier()
	info.is_crit = false
	enemy.receive_hit(info)
	return before - enemy.health.current


func test_kingslayer_grows_basic_damage_with_elite_kills() -> void:
	_give(&"kingslayer")
	var elite := enemy_at(Vector3(0, 0, -3), 10.0)
	elite.is_elite = true
	_hit_kind(elite, 50.0, DamageInfo.Kind.BASIC)
	assert_eq(RunState.get_bonus(0, &"kingslayer"), 1)
	var target := enemy_at(Vector3(2, 0, -3), 1000.0)
	assert_almost_eq(_hit_kind(target, 10.0, DamageInfo.Kind.BASIC), 13.0, 0.5, "Golpe común +3")
	assert_almost_eq(_hit_kind(target, 10.0, DamageInfo.Kind.ABILITY), 10.0, 0.5, "Las habilidades no")


func test_ceramic_totem_counts_vases_up_to_40() -> void:
	_give(&"totem_ceramico")
	RunState.add_bonus(0, &"totem_vasijas", 45)
	var target := enemy_at(Vector3(0, 0, -3), 1000.0)
	assert_almost_eq(_hit_kind(target, 10.0, DamageInfo.Kind.BASIC), 50.0, 0.5, "Tope de 40")


func test_gucci_sickle_crits_the_next_basic_after_an_ability() -> void:
	_give(&"hoz_gucci")
	_player.modifiers.add(&"crit_chance", -1.0)
	_player.specials._physics_process(DT)
	_player.kit.contract_cooldown.use()
	_player.specials._physics_process(DT)
	assert_true(_player.kit.make_hit(10.0, DamageInfo.Kind.BASIC).is_crit, "Después de una habilidad, crítico")
	assert_false(_player.kit.make_hit(10.0, DamageInfo.Kind.BASIC).is_crit, "Solo el próximo")


func test_enchanted_sight_lets_abilities_crit() -> void:
	_give(&"mira_encantada")
	_player.rebuild_modifiers()
	_player.modifiers.add(&"crit_chance", 1.0)
	assert_true(_player.kit.make_hit(10.0).is_crit, "Con Mira encantada, las habilidades sí")
	assert_false(_player.kit.make_hit(10.0, DamageInfo.Kind.SUMMON).is_crit, "Las torretas nunca")


func test_enchanted_coin_scales_with_gold() -> void:
	_give(&"moneda_encantada")
	RunState.gold[0] = 250
	var target := enemy_at(Vector3(0, 0, -3), 1000.0)
	assert_almost_eq(_hit_kind(target, 100.0, DamageInfo.Kind.BASIC), 112.5, 0.5, "Con 250 de oro, +12,5%")
	RunState.gold[0] = 2000
	assert_almost_eq(_hit_kind(target, 100.0, DamageInfo.Kind.BASIC), 125.0, 0.5, "Tope +25%")


func test_bounty_rifle_pays_every_50_kills() -> void:
	_give(&"rifle_cazarrecompensas")
	RunState.gold[0] = 0
	RunState.add_bonus(0, &"rifle_kills", 49)
	_hit_kind(enemy_at(Vector3(0, 0, -3), 5.0), 50.0, DamageInfo.Kind.BASIC)
	assert_eq(RunState.get_gold(0), 75)


func test_camo_hides_you_once_per_room() -> void:
	_give(&"camuflaje_croqueano")
	_player.health.current = 5.0
	_player.specials._on_hit_taken(DamageInfo.new())
	assert_true(_player.status.has(StatusEffects.HIDDEN), "Invisible")


func test_bamba_drink_shields_at_room_start() -> void:
	_give(&"trago_bamba")
	_player.specials.start_room()
	assert_almost_eq(_player.health.shield, 6.0, 0.01)


func test_mimic_copies_a_stat_item_with_its_level() -> void:
	RunState.add_item(0, &"cuerno_de_gronk")
	RunState.add_item(0, &"cuerno_de_gronk")
	_give(&"mimico")
	var keys: Array = _player.mimic_options().map(func(o: Dictionary) -> String: return o["key"])
	assert_true(keys.has("objeto:cuerno_de_gronk"))
	RunState.mimic[0] = "objeto:cuerno_de_gronk"
	_player.rebuild_modifiers()
	assert_almost_eq(_player.modifiers.get_total(&"damage"), 0.15, 0.0001, "Lv 2 (7,5%) dos veces")


func test_giant_armor_hits_harder_and_reaches_farther() -> void:
	_give(&"armadura_gigante")
	_player.rebuild_modifiers()
	assert_almost_eq(_player.outgoing_damage_multiplier(), 1.6, 0.0001)
	assert_eq(_player.reach_multiplier(), 1.5)
	assert_almost_eq(_player.visual.scale.x, 2.0, 0.001, "El doble de grande")
	assert_almost_eq(_player.modifiers.move_speed_multiplier(), 0.8, 0.0001)
