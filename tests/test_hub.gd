extends "res://tests/helpers/kit_test.gd"
## Birig Bamba: la tienda de Yole Sajor y el estado del grupo entre escenas.


func before_each() -> void:
	RunState.start_run(8)
	make_player(&"croco")


func after_each() -> void:
	for child: Node in get_children():
		if child is ShopPanel:
			child.free()


func _shop() -> ShopPanel:
	var shop := ShopPanel.new()
	add_child(shop)
	shop.open(_player, 0, 1)
	return shop


func test_shop_has_four_specials_kit_upgrade_reroll_and_leave() -> void:
	var shop := _shop()
	var kinds: Array = shop.rows().map(func(r: Dictionary) -> StringName: return r["kind"])
	assert_eq(kinds.count(&"special"), 4)
	assert_eq(kinds.count(&"kit"), 2, "Croco: Contrato doble y el kit de Yole (Señuelo pistolero)")
	var yole: Dictionary = shop.rows()[kinds.find(&"kit")]
	assert_eq(yole["id"], &"croco_senuelo_pistolero")
	assert_eq(yole["price"], 600, "Las reliquias legendarias de personaje cuestan 600")
	assert_true(kinds.has(&"reroll"))
	assert_true(kinds.has(&"leave"))
	assert_true(_player.menu_locked, "Mientras compra no se mueve")


func test_buying_spends_gold_and_marks_sold() -> void:
	RunState.gold[0] = 1000
	var shop := _shop()
	var row: Dictionary = shop.rows()[0]
	shop.choose(0)
	assert_eq(RunState.get_gold(0), 1000 - row["price"])
	assert_true(RunState.has_special(0, row["id"]))
	assert_true(shop.rows()[0]["sold"], "Queda vendido")
	shop.choose(0)
	assert_eq(RunState.get_gold(0), 1000 - row["price"], "No se compra dos veces")


func test_mystery_box_bag_keeps_the_odds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var bag: Array = []
	var counts: Dictionary = {}
	for i: int in 80:
		var rarity: int = Balance.shop.draw_box(bag, rng)
		counts[rarity] = counts.get(rarity, 0) + 1
	assert_eq(counts.get(SpecialItem.Rarity.CURSED, 0), 14, "De cada 40: 7 malditas")
	assert_eq(counts.get(SpecialItem.Rarity.RARE, 0), 60, "30 raras")
	assert_eq(counts.get(SpecialItem.Rarity.EPIC, 0), 4, "2 épicas")
	assert_eq(counts.get(SpecialItem.Rarity.LEGENDARY, 0), 2, "1 legendaria")


func test_mystery_box_only_gives_your_own_character_relics() -> void:
	make_player(&"champaka")  # pasa a ser _player
	RunState.gold[0] = 100000
	var shop := _shop()
	for i: int in 40:
		var prize: StringName = shop.open_box()
		var upgrade: CharacterUpgrade = Balance.upgrades.get_upgrade(prize)
		if upgrade != null:
			assert_eq(upgrade.character, &"champaka", "Nada de reliquias de otro personaje: %s" % prize)
	var specials: Array = RunState.get_specials(0)
	var cursed: int = specials.filter(func(id: StringName) -> bool:
		return Balance.shop.get_item(id).rarity == SpecialItem.Rarity.CURSED).size()
	assert_gt(cursed, 0, "En 40 cajas sale alguna maldita")


func test_cannot_buy_without_gold() -> void:
	RunState.gold[0] = 10
	var shop := _shop()
	shop.choose(0)
	assert_eq(RunState.get_gold(0), 10)
	assert_eq(RunState.get_specials(0).size(), 0)


func test_reroll_costs_more_each_time() -> void:
	RunState.gold[0] = 1000
	var shop := _shop()
	assert_eq(shop.reroll_price(), 25)
	shop.choose(shop.rows().size() - 2)
	assert_eq(RunState.get_gold(0), 975)
	assert_eq(shop.reroll_price(), 50, "Sube 25")


func test_kit_upgrade_from_the_shop() -> void:
	RunState.gold[0] = 1000
	var shop := _shop()
	var index: int = -1
	for i: int in shop.rows().size():
		if shop.rows()[i]["kind"] == &"kit":
			index = i
	var bought: StringName = shop.rows()[index]["id"]
	shop.choose(index)
	assert_true(RunState.has_upgrade(0, bought), "Compró la reliquia del Croco (Contrato doble o Potenciador inestable)")
	assert_true([&"croco_contrato_doble", &"croco_potenciador"].has(bought))


func test_stock_stays_the_same_during_the_visit() -> void:
	var first: Array = _shop().rows().map(func(r: Dictionary) -> StringName: return r["id"])
	var again: Array = _shop().rows().map(func(r: Dictionary) -> StringName: return r["id"])
	assert_eq(again, first, "Mismo stock si volvés a hablarle")
	RunState.return_to_hub()
	var next_visit: Array = _shop().rows().map(func(r: Dictionary) -> StringName: return r["id"])
	assert_eq(RunState.visit, 1)
	assert_ne(next_visit, first, "Visita nueva, stock nuevo")


func test_party_health_is_saved_between_scenes() -> void:
	_player.health.current = 50.0
	RunState.save_party([_player])
	assert_almost_eq(RunState.party[0]["ratio"], 0.5, 0.01)
	assert_false(RunState.party[0]["out"])


func test_every_character_has_talks_with_yole() -> void:
	for id: String in ["tali", "croco", "agucci", "maestro", "pipo", "champaka"]:
		var talk: Dictionary = DialogueBox.lines_for("yole", id, 0)
		assert_false((talk.get("lineas", []) as Array).is_empty(), "%s le habla a Yole" % id)
	var first: Array = DialogueBox.lines_for("yole", "pipo", 0)["lineas"]
	var second: Array = DialogueBox.lines_for("yole", "pipo", 0)["lineas"]
	assert_ne(first, second, "Las charlas rotan")


func test_inventory_table_shows_what_you_have() -> void:
	RunState.add_item(0, &"cuerno_de_gronk")
	RunState.add_item(0, &"cuerno_de_gronk")
	RunState.add_special(0, &"piedra_suerte")
	RunState.add_upgrade(0, &"croco_contrato_letal")
	var panel := InventoryPanel.new()
	add_child_autofree(panel)
	panel.open(_slot)
	assert_eq(panel._detail_title.text, "Cuerno de Gronk", "Arranca en el primer objeto")
	assert_string_contains(panel._detail_tag.text, "nivel 2 de 3")
	panel._move_horizontal(1)
	assert_eq(panel._detail_title.text, "Piedra de la Suerte", "Después, las reliquias")
	panel._move_vertical(1)
	assert_eq(panel._detail_title.text, "Contrato letal", "Y abajo, las mejoras")
	assert_string_contains(panel._detail_text.text, "15%")
	panel._move_vertical(1)
	assert_eq(panel._detail_title.text, "Piedra de la Suerte", "En el borde da la vuelta")


func test_empty_inventory_table() -> void:
	var panel := InventoryPanel.new()
	add_child_autofree(panel)
	panel.open(_slot)
	panel._move_horizontal(1)
	panel._move_vertical(-1)
	assert_eq(panel._detail_title.text, "Todavía no juntaste nada")


func test_inventory_always_fits_the_screen() -> void:
	for counts: Array in [[0], [14], [Balance.generic_items.items.size()], [4, 6], [10, 16], [12, 24]]:
		var fit: Array = InventoryPanel.fit_for(counts)
		var height: float = InventoryPanel.TOP + InventoryPanel.SECTION_GAP * (counts.size() - 1)
		for count: int in counts:
			height += InventoryPanel.HEADER + maxi(ceili(count / float(fit[0])), 1) * fit[1]
		assert_lte(height, InventoryPanel.BOTTOM, "Con %s cosas entra todo" % str(counts))


func test_every_item_and_relic_has_its_symbol() -> void:
	for item: GenericItem in Balance.generic_items.items:
		_check_symbol(item.id, item.stat, item.effect)
	for relic: SpecialItem in Balance.shop.items:
		_check_symbol(relic.id, relic.stat, &"")


func _check_symbol(id: StringName, stat: StringName, effect: StringName) -> void:
	var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LootSymbols.FILE))
	assert_true(map["ids"].has(String(id)) or map["stats"].has(String(stat)) or map["effects"].has(String(effect)),
			"%s tiene símbolo" % id)
	assert_not_null(LootSymbols.texture(LootSymbols.key_for(id, stat, effect)))


# --- Yole antes del boss (pedido del grupo, 2026-12-31) ---

func _last_stop() -> ShopPanel:
	var shop := ShopPanel.new()
	shop.last_stop = true
	add_child(shop)
	shop.open(_player, 0, 1)
	return shop


func test_last_stop_sells_three_room_items() -> void:
	RunState.gold[0] = 1000
	var shop := _last_stop()
	var kinds: Array = shop.rows().map(func(r: Dictionary) -> StringName: return r["kind"])
	assert_eq(kinds, [&"item", &"item", &"item", &"reroll", &"leave"])
	var row: Dictionary = shop.rows()[0]
	var item: GenericItem = Balance.generic_items.get_item(row["id"])
	assert_eq(row["price"], Balance.shop.boss_stall_prices[item.rarity], "El precio sale de la rareza")
	shop.choose(0)
	assert_eq(RunState.get_items(0), [row["id"]], "Da el objeto")
	assert_eq(RunState.get_gold(0), 1000 - row["price"])
	shop.choose(0)
	assert_eq(RunState.get_items(0).size(), 1, "Vendido: no se compra dos veces")


func test_last_stop_rerolls_and_keeps_its_own_stock() -> void:
	RunState.gold[0] = 1000
	var hub_stock: Array = _shop().rows().map(func(r: Dictionary) -> StringName: return r["id"])
	var shop := _last_stop()
	shop.choose(3)
	assert_eq(RunState.get_gold(0), 975)
	assert_eq(shop.rows()[3]["price"], 50, "Volver a tirar sube 25 cada vez")
	shop.choose(0)
	assert_eq(_last_stop().rows().map(func(r: Dictionary) -> bool: return r["sold"]).count(true), 1,
			"Si vuelve, sigue lo mismo")
	assert_eq(_shop().rows().map(func(r: Dictionary) -> StringName: return r["id"]), hub_stock,
			"La tienda de Birig Bamba no se toca")


func test_boss_stall_opens_for_the_one_who_asks() -> void:
	var stall := BossStall.new()
	add_child_autofree(stall)
	stall.setup([_player])
	var shop: ShopPanel = stall.open_shop(_player)
	assert_true(_player.menu_locked)
	assert_eq(shop.rows().size(), 5)
	shop.close()
	assert_false(_player.menu_locked)
