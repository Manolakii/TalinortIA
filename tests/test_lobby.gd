extends GutTest
## Selección de personaje en 3D (2026-12-31): personajes parados en el claro y un panel por persona.

const SCENE: PackedScene = preload("res://scenes/ui/join_screen.tscn")

var _screen: Control


func before_each() -> void:
	PlayerManager.reset()
	_screen = SCENE.instantiate()
	add_child_autofree(_screen)


func after_each() -> void:
	PlayerManager.reset()


func _pads(count: int) -> void:
	for i: int in count:
		_screen._join(false, 40 + i)


func test_nobody_yet() -> void:
	assert_eq(_screen.stage.layout, LobbyStage.Layout.NOBODY)
	assert_eq(_screen._panels.size(), 0)
	assert_true(_screen._invite.visible)


func test_one_person_gets_the_big_panel_with_every_ability() -> void:
	_screen._join(true, -1)
	assert_eq(_screen.stage.layout, LobbyStage.Layout.SOLO)
	var panel: LobbyPanel = _screen._panels[0]
	assert_true(panel.wide)
	assert_eq(panel._rows.size(), 5, "La pasiva y las cuatro habilidades")
	assert_eq(_screen.stage.spots[0].character, PlayerManager.slots[0].character, "Está parado en el claro")
	assert_not_null(_screen.stage.spots[0].figure.model)


func test_several_people_get_one_panel_each() -> void:
	_screen._join(true, -1)
	_pads(3)
	assert_eq(_screen.stage.layout, LobbyStage.Layout.GROUP)
	assert_eq(_screen._panels.size(), 4)
	for index: int in _screen._panels:
		assert_false(_screen._panels[index].wide)
	PlayerManager.leave(3)
	PlayerManager.leave(2)
	PlayerManager.leave(1)
	_screen._refresh()
	assert_true(_screen._panels[0].wide, "Si queda uno, vuelve el grande")
	assert_null(_screen.stage.spots[1].character)


func test_picking_a_portrait_respects_the_others() -> void:
	_screen._join(true, -1)
	_pads(1)
	var other: CharacterData = PlayerManager.slots[1].character
	var mine: CharacterData = PlayerManager.slots[0].character
	_screen._panels[0].character_picked.emit(other)
	assert_eq(PlayerManager.slots[0].character, mine, "Ese ya lo tiene otro")
	var free: CharacterData = Balance.get_character(&"champaka")
	_screen._panels[0].character_picked.emit(free)
	assert_eq(PlayerManager.slots[0].character, free)
	assert_eq(_screen.stage.spots[0].character, free)
	PlayerManager.set_ready(PlayerManager.slots[0], true)
	_screen._panels[0].character_picked.emit(mine)
	assert_eq(PlayerManager.slots[0].character, free, "Confirmado no se cambia")


func test_everything_fits_for_every_character_and_form() -> void:
	_screen._join(true, -1)
	for people: int in 2:
		for data: CharacterData in Balance.roster.characters:
			if data != PlayerManager.slots[0].character and not PlayerManager.is_character_taken(data):
				PlayerManager.choose_character(PlayerManager.slots[0], data)
				_screen._refresh()
			var panel: LobbyPanel = _screen._panels[0]
			for form: int in panel._guide["forms"].size():
				for ability: int in (1 if panel.wide else 5):
					panel.select(ability)
					await wait_process_frames(2)
					var wanted: Vector2 = panel.get_child(0).get_combined_minimum_size()
					assert_true(wanted.y <= panel.size.y and wanted.x <= panel.size.x,
							"%s %s, habilidad %d: %s en %s" % [data.id, panel.variant(), ability, wanted, panel.size])
				panel.next_form()
		if people == 0:
			_pads(1)


func test_changing_form_shows_the_other_model() -> void:
	_screen._join(true, -1)
	PlayerManager.choose_character(PlayerManager.slots[0], Balance.get_character(&"tali"))
	_screen._refresh()
	_screen._panels[0].next_form()
	assert_eq(_screen.stage.spots[0].form, &"furia")
	_screen._refresh()
	assert_eq(_screen.stage.spots[0].form, &"furia", "No se pierde al actualizar la pantalla")


func test_friends_from_other_computers_stand_there_too() -> void:
	_screen._join(true, -1)
	PlayerManager.add_remote(2, Balance.get_character(&"croco"))
	_screen._refresh()
	assert_eq(_screen._panels.size(), 1, "Solo mi panel")
	assert_true(_screen._panels[0].wide)
	assert_eq(_screen.stage.spots[2].character.id, &"croco")
