class_name RemoteInput
extends PlayerInput
## Los controles de un jugador que está en otra compu. Acá no hay ningún dispositivo: lo que mantiene
## apretado llega con su estado. Los toques (just_pressed) no se repiten nunca: lo que hace un toque
## (atacar, abrir una puerta) lo decide la compu de ese jugador y llega como una acción.

func _init() -> void:
	super._init(false, -1)


func update(_viewport: Viewport) -> void:
	pass


func just_pressed(_action: Action) -> bool:
	return false


func just_released(_action: Action) -> bool:
	return false


func consume_all() -> void:
	pass


func set_held_bits(bits: int) -> void:
	for i: int in Action.size():
		_held[i] = bits & (1 << i) != 0
		_prev[i] = _held[i]


static func held_bits(input: PlayerInput) -> int:
	var bits: int = 0
	for i: int in Action.size():
		if input.is_held(i as Action):
			bits |= 1 << i
	return bits
