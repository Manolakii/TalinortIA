extends PlayerInput
## Los "dedos" de un bot (tools/net_bot.gd): en vez de leer un joystick, usa lo que decidió el bot.

var want_move: Vector2 = Vector2.ZERO
var want_aim: Vector2 = Vector2.ZERO
## Acciones apretadas en este frame.
var want: Dictionary = {}


func _read_joypad() -> void:
	move = want_move
	aim_stick = want_aim
	for i: int in Action.size():
		_held[i] = want.get(i, false)
