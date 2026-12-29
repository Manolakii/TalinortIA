class_name FightBotInput
extends PlayerInput
## Jugador manejado solo, para la pelea de la escena de prueba cómic (2026-12-29).
## Aprieta los mismos botones que apretaría una persona: se acerca al enemigo más cercano, le
## pega, cada tanto usa la habilidad fuerte y esquiva.

## A qué distancia se planta cada uno (los de lejos, más atrás).
var keep_distance: float = 2.0
var player: PlayerCharacter
var _clock: float = 0.0


func _init(joy_id: int, distance: float) -> void:
	super(false, joy_id)
	keep_distance = distance
	# Desfasados, para que no hagan todos lo mismo a la vez.
	_clock = joy_id * 0.7


func update(_viewport: Viewport) -> void:
	for i: int in Action.size():
		_prev[i] = _held[i]
		_held[i] = false
	move = Vector2.ZERO
	if not is_instance_valid(player) or not player.is_inside_tree():
		return
	_clock += player.get_physics_process_delta_time()
	var target: Enemy = _closest_enemy()
	if target == null:
		return
	var to: Vector3 = target.global_position - player.global_position
	var flat := Vector2(to.x, to.z)
	var toward: Vector2 = flat.normalized()
	aim_stick = toward
	if flat.length() > keep_distance + 0.4:
		move = toward
	elif flat.length() < keep_distance - 0.8:
		move = -toward
	else:
		# Rodea despacio.
		move = toward.orthogonal() * 0.35
	# Si se aleja del centro, vuelve: la pelea queda en el medio del cuadro.
	var home := Vector2(player.global_position.x / 6.5, player.global_position.z / 3.6)
	if home.length() > 1.0:
		move = (move - home.normalized() * 1.5).limit_length(1.0)
	_held[Action.ATTACK] = flat.length() < keep_distance + 1.5
	_held[Action.ABILITY] = fmod(_clock, 4.0) < 0.1
	_held[Action.DODGE] = fmod(_clock + 2.0, 5.5) < 0.1


func _closest_enemy() -> Enemy:
	var best: Enemy = null
	for node: Node in player.get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy != null and (best == null or player.global_position.distance_squared_to(enemy.global_position)
				< player.global_position.distance_squared_to(best.global_position)):
			best = enemy
	return best
