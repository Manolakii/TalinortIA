extends Node
## Prueba de "Lo que juntaste" sin tener que jugar una partida. Abre la del juego con cosas ya juntadas.
## No guarda nada.
##   M cambia cuántas cosas hay (nada, lo normal, muchísimas) · F10 cambia de personaje

const HUB := preload("res://scenes/hub/birig_bamba.tscn")
const CHARACTERS: Array[StringName] = [&"tali", &"agucci", &"pipo", &"champaka", &"maestro", &"croco"]
## Objetos con su nivel.
const ITEMS: Dictionary = {&"cuerno_de_gronk": 3, &"ojo_del_tuerto": 2, &"botas_gastadas": 2, &"corazon_de_gronk": 1,
	&"escama": 2, &"sanguijuela": 1, &"cuchillo_oxidado": 2, &"cara_o_cruz": 1, &"reloj_uwey": 1,
	&"fragmento_cristal": 1, &"bateria_robada": 1, &"huevo_de_gronk": 1, &"ukelele_de_cantina": 1, &"pluma_de_pajaro": 1}
const RELICS: Array[StringName] = [&"statik", &"mate_birig", &"corona_lider", &"botas_agujereadas"]

## 0 nada, 1 lo normal, 2 muchísimas.
var amount: int = 1
var character: int = 0
var hub: Node
var panel: InventoryPanel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	MetaProgress.reset_for_tests()
	Hints.save_enabled = false
	start()


func start() -> void:
	get_tree().paused = false
	if is_instance_valid(panel):
		panel.free()
	if hub != null:
		hub.free()
	PlayerManager.reset()
	PlayerManager.joining_open = true
	var slot: PlayerSlot = PlayerManager.join(true)
	slot.character = Balance.get_character(CHARACTERS[character])
	PlayerManager.joining_open = false
	RunState.start_run(15)
	RunState.run_log.save_enabled = false
	RunState.gold[slot.index] = 340
	_fill(slot)
	hub = HUB.instantiate()
	add_child(hub)
	get_tree().paused = true
	panel = InventoryPanel.new()
	add_child(panel)
	panel.open(slot)
	panel.closed.connect(func() -> void: get_tree().paused = false)


func _fill(slot: PlayerSlot) -> void:
	if amount == 0:
		return
	var items: Dictionary = ITEMS.duplicate()
	var relics: Array[StringName] = RELICS.duplicate()
	if amount == 2:
		for item: GenericItem in Balance.generic_items.items.slice(0, 30):
			items.get_or_add(item.id, 1)
		relics.append(&"acelerador_espiritual")  # el texto más largo
		for relic: SpecialItem in Balance.shop.items:
			if relics.size() < 10 and not relics.has(relic.id):
				relics.append(relic.id)
	for id: StringName in items:
		for i: int in items[id]:
			RunState.add_item(slot.index, id)
	for id: StringName in relics:
		RunState.add_special(slot.index, id)
	var left: int = 16 if amount == 2 else 6
	for upgrade: CharacterUpgrade in Balance.upgrades.upgrades:
		if left > 0 and upgrade.character == slot.character.id and not upgrade.shop_only:
			RunState.add_upgrade(slot.index, upgrade.id)
			left -= 1


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_M:
			amount = (amount + 1) % 3
			start()
		KEY_F10:
			character = (character + 1) % CHARACTERS.size()
			start()
