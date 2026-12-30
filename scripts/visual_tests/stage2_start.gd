extends "res://scripts/ui/join_screen.gd"
## Prueba del Stage 2 (2026-12-30): la pantalla de unión de siempre, pero arranca directo en las dos
## plataformas flotantes. Con O se va a la pantalla de online: el que crea la partida arranca la prueba.
## No guarda nada: ni McoinIA, ni logros, ni registros.

const PROTOTYPE_SCENE := "res://scenes/visual_tests/stage2_prototype.tscn"


func _ready() -> void:
	MetaProgress.reset_for_tests()
	Hints.save_enabled = false
	RunState.run_log.save_enabled = false
	super._ready()
	var note := Label.new()
	note.text = "Prueba del Stage 2 · O: jugarla online"
	note.position = Vector2(16, 12)
	note.add_theme_font_size_override("font_size", 20)
	add_child(note)


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_O and not _starting:
		_starting = true
		game_scene = PROTOTYPE_SCENE
		get_tree().change_scene_to_file(ONLINE_SCENE)
		return
	super._input(event)


func _start_game() -> void:
	_starting = true
	PlayerManager.joining_open = false
	for slot: PlayerSlot in PlayerManager.active_slots():
		slot.input.consume_all()
	RunState.start_run()
	get_tree().change_scene_to_file(PROTOTYPE_SCENE)
