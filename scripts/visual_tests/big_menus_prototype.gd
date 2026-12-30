extends Node
## PROTOTIPO (2026-12-30) de los menús grandes, para ver si es lo que pidió el grupo. Son Tali y las
## mejoras, objetos, reliquias y precios de verdad, pero elegir no hace nada. No guarda nada.
##   1 mejora · 2 objeto · 3 tienda · F1 guía del personaje · Esc cierra

const STAGE := preload("res://scenes/run/stage_run.tscn")
const SEED := 15
## Con qué palabra se sabe de qué habilidad es una mejora de Tali, para ponerle su dibujo.
const TALI_ART: Array = [["Tropezón", "tali", 2], ["Revole", "tali_furia", 3], ["Zarpazo", "tali_furia", 0],
		["Aplastón", "tali_furia", 1], ["Llamado", "tali", 1], ["Bestia", "tali", 3], ["Piedrazo", "tali", 0]]

var slot: PlayerSlot
var _menu: BigMenu
var _run: Node


func _ready() -> void:
	MetaProgress.reset_for_tests()
	Hints.save_enabled = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	PlayerManager.reset()
	slot = PlayerManager.join(true)
	slot.character = Balance.get_character(&"tali")
	PlayerManager.joining_open = false
	RunState.start_run(SEED)
	RunState.run_log.save_enabled = false
	_run = STAGE.instantiate()
	_run.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_run)
	show_menu(1)


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_1, KEY_2, KEY_3:
			show_menu(key.physical_keycode - KEY_0)
			get_viewport().set_input_as_handled()
		KEY_F1:
			show_menu(0 if _menu is CharacterGuide else 4)
			get_viewport().set_input_as_handled()


## 0 = cerrar.
func show_menu(which: int) -> void:
	if is_instance_valid(_menu):
		_menu.close()
	_menu = null
	get_tree().paused = which > 0
	match which:
		1: _open_reward(true)
		2: _open_reward(false)
		3: _open_shop()
		4: _open_guide()
	if _menu != null:
		_menu.cancelled.connect(show_menu.bind(0))
		_menu.chosen.connect(func(_index: int) -> void: show_menu(0))


func _new_menu(menu: BigMenu) -> void:
	_menu = menu
	add_child(menu)


func _open_reward(upgrade: bool) -> void:
	_new_menu(BigMenu.new())
	_menu.open(slot, "Mejora de personaje" if upgrade else "Objeto",
			"Elegí una: es solo para tu personaje" if upgrade else "Elegí uno: suma estadísticas y se apila",
			"A / D, la cruceta o el mouse: moverte   ·   Enter, E o clic (A / X): elegir   ·   Q (RB): volver a tirar")
	var row: HBoxContainer = _menu.new_row(36)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var cards: Array = []
	if upgrade:
		for option: CharacterUpgrade in Balance.upgrades.offer(&"tali", [], rng, 3):
			cards.append({"name": option.display_name, "text": option.describe(1), "tag": "MEJORA DE TALI",
					"color": UiSkin.GOLD, "level": 1, "max_level": option.max_level(), "art": _art_for(option.describe(1))})
	else:
		for item: GenericItem in Balance.generic_items.offer([], rng, 3):
			cards.append({"name": item.display_name, "text": item.describe(1),
					"tag": "OBJETO %s" % GenericItem.RARITY_NAMES[item.rarity].to_upper(),
					"color": GenericItem.RARITY_COLORS[item.rarity], "letters": item.icon_text,
					"level": 1, "max_level": item.max_level()})
	for info: Dictionary in cards:
		_menu.add_choice(row, BigCard.new().setup(info, Vector2(440, 660), 350.0, slot.color, 25))
	_menu.finish()


func _open_shop() -> void:
	_new_menu(BigMenu.new())
	_menu.open(slot, "Yole Sajor · mercado (negro)", "\"%s\"" % Dialogue.line("yole_saludo"),
			"A / D, W / S, la cruceta o el mouse: moverte   ·   Enter, E o clic (A / X): comprar   ·   Esc (B): irte")
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var gold: int = 420
	var purse := UiSkin.label("Tu oro: %d" % gold, 32, "number", UiSkin.GOLD, 6)
	purse.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu.column.add_child(purse)
	var row: HBoxContainer = _menu.new_row(16)
	for item: SpecialItem in Balance.shop.roll_stock([], 0, rng):
		_shop_card(row, item.display_name, item.description, "RELIQUIA %s" % SpecialItem.RARITY_NAMES[item.rarity].to_upper(),
				SpecialItem.RARITY_COLORS[item.rarity], Balance.shop.price_of(item), gold)
	for rarities: Array in [[SpecialItem.Rarity.RARE, SpecialItem.Rarity.EPIC], [SpecialItem.Rarity.LEGENDARY]]:
		var relic: CharacterUpgrade = Balance.upgrades.shop_upgrade_for(&"tali", [], rng, rarities)
		_shop_card(row, relic.display_name, relic.description, "%s DE TALI" % SpecialItem.RARITY_NAMES[relic.relic_rarity].to_upper(),
				SpecialItem.RARITY_COLORS[relic.relic_rarity], Balance.shop.price_for(relic.relic_rarity), gold, _art_for(relic.description))
	var bottom: HBoxContainer = _menu.new_row(16)
	for info: Array in [["Mystery Box  ·  %d de oro" % Balance.shop.mystery_box_price, "Una reliquia al azar... a veces maldita"],
			["Volver a tirar  ·  %d de oro" % Balance.shop.reroll_base, "Yole busca otra cosa en el fondo del puesto"],
			["Irse", "Por ahora"]]:
		_menu.add_choice(bottom, _bar_card(info[0], info[1]))
	_menu.finish()


func _shop_card(row: Control, title: String, text: String, tag: String, color: Color, price: int, gold: int,
		art: Texture2D = null) -> void:
	var can_pay: bool = gold >= price
	_menu.add_choice(row, BigCard.new().setup({"name": title, "text": text, "tag": tag, "color": color, "art": art,
			"footer": "%d de oro" % price, "footer_color": UiSkin.GOLD if can_pay else Color(0.9, 0.42, 0.36)},
			Vector2(286, 500), 165.0, slot.color, 19))


## Opción baja y ancha, sin dibujo.
func _bar_card(title: String, text: String) -> BigCard:
	return BigCard.new().setup({"name": title, "text": text}, Vector2(480, 0), 0.0, slot.color, 18)


func _open_guide() -> void:
	var guide := CharacterGuide.new()
	_new_menu(guide)
	guide.open_for(slot)


func _art_for(text: String) -> Texture2D:
	for entry: Array in TALI_ART:
		if text.contains(entry[0]):
			return HudThemes.icon(entry[1], entry[2])
	return HudThemes.portrait("tali_furia" if text.contains("Furia") else "tali")
