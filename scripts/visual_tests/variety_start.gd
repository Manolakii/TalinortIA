extends "res://scripts/ui/join_screen.gd"
## Atajo para probar la variedad entre partidas (2026-12-30) sin jugarlas enteras: la pantalla de
## unión de siempre, pero arranca directo en la primera sala y con teclas para saltar (VarietyKeys).
## No guarda nada: ni McoinIA, ni logros, ni registros, ni las salas recordadas del juego de verdad.

const STAGE_SCENE := "res://scenes/run/stage_run.tscn"


func _ready() -> void:
	MetaProgress.reset_for_tests()
	Hints.save_enabled = false
	RunState.run_log.save_enabled = false
	super._ready()


func _start_game() -> void:
	_starting = true
	PlayerManager.joining_open = false
	for slot: PlayerSlot in PlayerManager.active_slots():
		slot.input.consume_all()
	RunState.start_run()
	get_tree().root.add_child(VarietyKeys.new())
	get_tree().change_scene_to_file(STAGE_SCENE)
