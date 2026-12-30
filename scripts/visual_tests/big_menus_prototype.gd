extends Node
## Prueba de los menús grandes con los de verdad (2026-12-30), sin tener que jugar hasta encontrarlos.
## Arranca en Birig Bamba con un solo jugador. No guarda nada.
##   1 elegir mejora · 2 elegir objeto · 3 Yole (charla y tienda) · F1 guía · F10 cambia de personaje

const HUB := preload("res://scenes/hub/birig_bamba.tscn")
const CHARACTERS: Array[StringName] = [&"tali", &"agucci", &"pipo", &"champaka", &"maestro", &"croco"]

var hub: Node
var _character: int = 0
var _picker: RewardPicker


func _ready() -> void:
	MetaProgress.reset_for_tests()
	Hints.save_enabled = false
	start(0)


func start(character: int) -> void:
	_character = character
	if hub != null:
		hub.free()
	PlayerManager.reset()
	PlayerManager.joining_open = true
	var slot: PlayerSlot = PlayerManager.join(true)
	slot.character = Balance.get_character(CHARACTERS[character])
	PlayerManager.joining_open = false
	RunState.start_run(15)
	RunState.run_log.save_enabled = false
	RunState.gold[0] = 700
	RunState.rerolls_left[0] = 5
	hub = HUB.instantiate()
	add_child(hub)


func player() -> PlayerCharacter:
	return hub.players[0]


func show_picker(kind: RewardPicker.Kind) -> void:
	if player().menu_locked:
		return
	_picker = RewardPicker.new()
	add_child(_picker)
	_picker.start(kind, [player()] as Array[PlayerCharacter], "", 3)
	_picker.finished.connect(_picker.queue_free)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or get_tree().paused:
		return
	match key.physical_keycode:
		KEY_1: show_picker(RewardPicker.Kind.UPGRADE)
		KEY_2: show_picker(RewardPicker.Kind.ITEM)
		KEY_3:
			if not player().menu_locked:
				RunState.shop_state.clear()
				hub._talk(player(), "yole", null)
		KEY_F10:
			if not player().menu_locked:
				start((_character + 1) % CHARACTERS.size())
