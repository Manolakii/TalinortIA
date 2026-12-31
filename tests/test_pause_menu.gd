extends GutTest
## Menú de pausa (2026-12-31): una lista por la que se baja y se sube, y se elige.

const PAUSE_MENU: Script = preload("res://scripts/ui/pause_menu.gd")

var _pause: CanvasLayer
var _slot: PlayerSlot


func before_each() -> void:
	PlayerManager.reset()
	PlayerManager.join(false, 90)
	_slot = PlayerManager.local_slots()[0]
	_pause = PAUSE_MENU.new()
	add_child_autofree(_pause)
	_pause.set_physics_process(false)


func after_each() -> void:
	get_tree().paused = false
	PlayerManager.reset()


func _tap(action: PlayerInput.Action) -> void:
	_slot.input._prev[action] = false
	_slot.input._held[action] = true
	_pause._physics_process(1.0 / 60.0)
	_slot.input._held[action] = false
	_slot.input._prev[action] = false


func test_moves_through_the_list_and_wraps() -> void:
	_tap(PlayerInput.Action.PAUSE)
	assert_true(get_tree().paused)
	assert_eq(_pause._menu.selected_id(), &"resume", "Arranca en seguir jugando")
	_tap(PlayerInput.Action.DOWN)
	assert_eq(_pause._menu.selected_id(), &"options")
	assert_eq(_pause._note.text, _pause.NOTES[&"options"], "La línea de abajo explica la marcada")
	_tap(PlayerInput.Action.UP)
	_tap(PlayerInput.Action.UP)
	assert_eq(_pause._menu.selected_id(), &"exit", "De la primera pasa a la última")


## Pedido del grupo: la guía y lo que juntaste se abren jugando, no desde la pausa.
func test_only_pause_things_are_listed() -> void:
	_tap(PlayerInput.Action.PAUSE)
	assert_eq(_pause._menu.entry_ids(), [&"resume", &"options", &"exit"] as Array[StringName])


func test_choosing_resume_or_going_back_unpauses() -> void:
	for action: PlayerInput.Action in [PlayerInput.Action.CONFIRM, PlayerInput.Action.INTERACT,
			PlayerInput.Action.BACK, PlayerInput.Action.PAUSE]:
		_tap(PlayerInput.Action.PAUSE)
		assert_true(get_tree().paused)
		_tap(action)
		assert_false(get_tree().paused, "Vuelve al juego")


func test_no_button_leaves_the_run_without_asking() -> void:
	_tap(PlayerInput.Action.PAUSE)
	_tap(PlayerInput.Action.UP)
	_tap(PlayerInput.Action.CONFIRM)
	assert_true(_pause._confirming, "Pregunta")
	assert_eq(_pause._menu.selected_id(), &"stay", "Con el no marcado")
	_tap(PlayerInput.Action.CONFIRM)
	assert_true(get_tree().paused, "Vuelve a la pausa")
	assert_eq(_pause._menu.selected_id(), &"exit", "Donde estaba")


func test_a_lost_joystick_only_lets_you_leave() -> void:
	_slot.connected = false
	_pause._on_device_disconnected(_slot)
	assert_eq(_pause._menu.entry_ids(), [&"exit"])
	_tap(PlayerInput.Action.BACK)
	assert_true(get_tree().paused, "Hasta que vuelva no se puede seguir")
	_slot.connected = true
	_pause._on_device_reconnected(_slot)
	_tap(PlayerInput.Action.CONFIRM)
	assert_false(get_tree().paused)
