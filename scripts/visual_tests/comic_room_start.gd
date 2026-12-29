extends "res://scripts/ui/join_screen.gd"
## Atajo para jugar la sala del 1-1 que tiene el estilo cómic (2026-12-29): es la pantalla de unión de
## siempre, pero en lugar de ir a Birig Bamba arranca directo en Piedras paradas, con una semilla fija.
## En la sala, F5 cambia entre el aspecto actual y el cómic.

## Con esta semilla la primera sala es Piedras paradas.
const SEED := 15
const STAGE_SCENE := "res://scenes/run/stage_run.tscn"


func _start_game() -> void:
	_starting = true
	PlayerManager.joining_open = false
	for slot: PlayerSlot in PlayerManager.active_slots():
		slot.input.consume_all()
	RunState.start_run(SEED)
	get_tree().change_scene_to_file(STAGE_SCENE)
