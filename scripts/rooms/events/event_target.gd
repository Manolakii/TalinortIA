class_name EventTarget
extends Node3D
## Algo de un desafío a lo que los jugadores le pegan para elegirlo o usarlo (un brasero, una
## vasija de la apuesta). Avisa con `hit`; qué pasa lo decide el desafío. Es un "objeto": se le
## puede pegar, pero el apuntado no lo busca.

signal hit(by: Node3D)

@export var radius: float = 0.6
@export var height: float = 1.4
## Mientras está apagado no recibe golpes.
var active: bool = true
## Para no contar dos veces el mismo golpe (los golpes de área tocan varias veces).
var _cooldown: float = 0.0


func _ready() -> void:
	var hurtbox := Hurtbox.new()
	hurtbox.team = DamageInfo.Team.ENEMIES
	hurtbox.radius = radius
	hurtbox.height = height
	hurtbox.is_prop = true
	add_child(hurtbox)


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)


func is_targetable() -> bool:
	return active


func receive_hit(info: DamageInfo) -> bool:
	if not active or info.attacker_team != DamageInfo.Team.PLAYERS or _cooldown > 0.0:
		return false
	if not Net.decides(info.attacker):
		return true  # el golpe de otro lo cuenta su compu
	_cooldown = 0.35
	hit.emit(info.attacker)
	return true
