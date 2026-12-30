class_name PlayerSlot
extends RefCounted
## Un lugar de jugador (P1 a P4): su dispositivo, su color y su personaje.

var index: int = 0
var is_keyboard: bool = false
## Id del joystick. -1 si juega con teclado y mouse.
var joy_device: int = -1
var color: Color = Color.WHITE
var label: String = ""
var character: CharacterData
var is_ready: bool = false
var connected: bool = true
var input: PlayerInput
## Juega desde otra compu (online): acá es una copia que sigue lo que manda la suya.
var remote: bool = false
## Quién es en la red (1 = el anfitrión, 0 = no hay red).
var peer_id: int = 0
## Mejoras de McoinIA de ese jugador (id -> nivel): cada uno usa las de su compu.
var meta_levels: Dictionary = {}


func _init(slot_index: int, keyboard: bool, joy_id: int) -> void:
	index = slot_index
	is_keyboard = keyboard
	joy_device = joy_id
	input = PlayerInput.new(keyboard, joy_id)


func device_name() -> String:
	if remote:
		return "En otra compu"
	return "Teclado y mouse" if is_keyboard else "Joystick %d" % (joy_device + 1)
