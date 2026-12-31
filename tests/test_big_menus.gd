extends "res://tests/helpers/kit_test.gd"
## Menús de pantalla completa, solo jugando solo u online (2026-12-30): elegir premio, la tienda de Yole
## adentro del chaleco y la guía del personaje.

const CHARACTERS: Array[StringName] = [&"tali", &"croco", &"agucci", &"maestro", &"pipo", &"champaka"]


func before_each() -> void:
	PlayerManager.reset()
	RunState.start_run(8)
	make_player(&"tali")
	PlayerManager.slots[0] = _slot


func after_each() -> void:
	PlayerManager.reset()
	for child: Node in get_children():
		if child is CanvasLayer:
			child.free()


func _add_local_friend() -> void:
	PlayerManager.joining_open = true
	PlayerManager.join(true)


func _shop(intro: Array = []) -> ShopPanel:
	var shop := ShopPanel.new()
	add_child(shop)
	shop.open(_player, 0, 1, intro)
	return shop


## Pasa la charla y espera a que abra el chaleco.
func _open_coat(shop: ShopPanel) -> void:
	shop._stage.advance(true)
	await wait_until(shop._stage.is_shopping, 3.0)


func test_only_with_one_person_on_this_computer() -> void:
	assert_true(BigMenu.wanted(), "Jugando solo")
	PlayerManager.add_remote(2, Balance.get_character(&"pipo"))
	assert_true(BigMenu.wanted(), "Online: los de otras compus no cuentan")
	_add_local_friend()
	assert_false(BigMenu.wanted(), "Con un amigo en la misma compu van los paneles chicos")


func test_reward_uses_the_big_menu_and_gives_the_upgrade() -> void:
	var picker := RewardPicker.new()
	add_child(picker)
	picker.start(RewardPicker.Kind.UPGRADE, [_player] as Array[PlayerCharacter], "", 3)
	assert_not_null(picker._menu)
	assert_eq(picker._menu._cards.size(), 3)
	assert_true(_player.menu_locked)
	var wanted: StringName = picker._choices[0].options[1]["id"]
	picker._menu.chosen.emit(1)
	assert_true(RunState.get_upgrades(0).has(wanted))
	assert_false(_player.menu_locked)
	assert_true(picker.is_done())


func test_reward_keeps_the_small_panels_with_friends_here() -> void:
	_add_local_friend()
	var picker := RewardPicker.new()
	add_child(picker)
	picker.start(RewardPicker.Kind.ITEM, [_player] as Array[PlayerCharacter])
	assert_null(picker._menu)
	assert_eq(picker._choices[0].cards.size(), 2)


func test_yole_talks_opens_the_coat_and_sells() -> void:
	RunState.gold[0] = 5000
	var shop := _shop(["Hola.", "Pasá."])
	var stage: ShopStage = shop._stage
	assert_eq(stage.phase, ShopStage.Phase.TALK)
	stage.advance()
	assert_eq(stage._line, 0, "Primero completa la frase")
	stage._process(0.02)
	stage.advance()
	assert_eq(stage._line, 1, "Después pasa a la siguiente")
	await _open_coat(shop)
	assert_true(stage.is_shopping())
	assert_eq(stage._cards.size(), shop.rows().size())
	assert_string_starts_with(stage.yole.yole.current_animation(), "coat/")
	shop.choose(0)
	assert_true(shop.rows()[0]["sold"])
	assert_not_null(stage._cards[0]._stamp, "Queda con el sello de vendido")
	shop.close()
	assert_false(_player.menu_locked)
	assert_eq(stage.phase, ShopStage.Phase.CLOSING)


func test_mystery_box_prize_blocks_the_shop_until_seen() -> void:
	RunState.gold[0] = 5000
	var shop := _shop()
	await wait_until(shop._stage.is_shopping, 3.0)
	var box: int = shop.rows().map(func(r: Dictionary) -> StringName: return r["kind"]).find(&"box")
	shop.choose(box)
	assert_false(shop._stage.is_shopping(), "Primero mirás qué te tocó")
	shop._stage._prize_left = 1.0
	shop._stage.advance()
	assert_true(shop._stage.is_shopping())


func test_arrows_reach_every_card_of_the_shop() -> void:
	var centers: Array[Vector2] = []
	for y: int in 3:
		for x: int in 3:
			centers.append(Vector2(x * 400, y * 280))
	assert_eq(BigMenu.next_card(centers, 0, Vector2.RIGHT), 1)
	assert_eq(BigMenu.next_card(centers, 1, Vector2.DOWN), 4)
	assert_eq(BigMenu.next_card(centers, 2, Vector2.RIGHT), 0, "Da la vuelta en la misma fila")
	assert_eq(BigMenu.next_card(centers, 7, Vector2.DOWN), 1, "Y en la misma columna")


## Ningún texto del juego estira su tarjeta.
func test_every_text_fits_its_card() -> void:
	var cards: Array[BigCard] = []
	var add := func(info: Dictionary, card_size: Vector2, look: BigCard.Look) -> void:
		var card := BigCard.new().setup(info, card_size, Color.BLUE, look)
		add_child_autofree(card)
		cards.append(card)
	for upgrade: CharacterUpgrade in Balance.upgrades.upgrades:
		var info: Dictionary = {"name": upgrade.display_name, "text": upgrade.description, "tag": "LEGENDARIA · SOLO PARA VOS", "footer": "600 de oro"}
		if upgrade.shop_only:
			add.call(info, ShopStage.POCKET, BigCard.Look.POCKET)
			continue
		for level: int in range(1, upgrade.max_level() + 1):
			add.call({"name": upgrade.display_name, "text": upgrade.describe(level), "tag": "MEJORA", "level": level,
					"max_level": upgrade.max_level(), "footer": RewardPicker._owned_note(level)}, RewardPicker.BIG_CARD, BigCard.Look.TALL)
	for item: GenericItem in Balance.generic_items.items:
		for level: int in range(1, item.max_level() + 1):
			add.call({"name": item.display_name, "text": item.describe(level), "tag": "OBJETO", "level": level,
					"max_level": item.max_level(), "footer": RewardPicker._owned_note(level)}, RewardPicker.BIG_CARD, BigCard.Look.TALL)
	for relic: SpecialItem in Balance.shop.items:
		add.call({"name": relic.display_name, "text": relic.describe_for("Mercenario Croco"), "tag": "RELIQUIA", "footer": "62 de oro"}, ShopStage.POCKET, BigCard.Look.POCKET)
	await wait_process_frames(3)
	assert_gt(cards.size(), 60)
	for card: BigCard in cards:
		if card.body.size.y > card.custom_minimum_size.y + 1.0:
			fail_test("No entra (%d px de más): %s" % [card.body.size.y - card.custom_minimum_size.y,
					card.body.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)])
	pass_test("Revisadas")


func test_guide_of_every_character() -> void:
	for id: StringName in CHARACTERS:
		_slot.character = Balance.get_character(id)
		var guide := CharacterGuide.new()
		add_child(guide)
		guide.open(_slot)
		for form: int in guide._guide["forms"].size():
			guide._show_form(form)
			await wait_process_frames(1)
			for i: int in 5:
				guide.select(i)
				await wait_process_frames(2)
				var what: String = "%s, %s" % [id, guide._title.text]
				var texts: String = guide._text.text
				for chip: Node in guide._facts.get_children():
					texts += (chip.get_child(0) as Label).text
				assert_false(texts.contains("{") or texts.contains("null"), "%s: números de los datos" % what)
				var clip: Control = guide._detail.get_parent()
				assert_lte(guide._detail.get_combined_minimum_size().y, clip.size.y, "%s: entra el texto" % what)
				for animation: String in guide.stage._figure._moves:
					if guide.stage.current_model() != null:
						assert_gt(guide.stage.current_model().length_of(StringName(animation)), 0.0, "%s: existe %s" % [what, animation])
		guide.free()


func test_dialogue_writes_itself_and_first_press_completes() -> void:
	var box := DialogueBox.new()
	add_child(box)
	box.start(_player, {"nombre": "Pocho", "lineas": ["Una frase bastante larga para escribir.", "Otra."]})
	box._process(0.1)
	assert_true(box.is_writing())
	assert_gt(box._text.visible_ratio, 0.0)
	box._letters = 9999.0
	box._process(0.01)
	assert_false(box.is_writing())


func test_relic_text_shows_only_your_character() -> void:
	var relic: SpecialItem = Balance.shop.items.filter(func(r: SpecialItem) -> bool: return r.description.contains("Tali: "))[0]
	for id: StringName in CHARACTERS:
		var text: String = relic.describe_for(Balance.get_character(id).display_name)
		assert_string_starts_with(text, "Mejora la definitiva de tu personaje. ")
		assert_lt(text.length(), 130, "Solo la parte de %s: %s" % [id, text])
