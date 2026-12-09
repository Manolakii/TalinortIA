extends "res://tests/helpers/kit_test.gd"
## Desafíos nuevos (2026-12-09): el enemigo correcto, braseros de sombra, ritmo del Bombo y la
## apuesta del Croco.

var _config: StageRoomsConfig
var _holder: Node3D
var _results: Array = []


func before_each() -> void:
	RunState.start_run(9)
	make_player(&"croco")
	_config = Balance.stage_rooms(0)
	_holder = Node3D.new()
	add_child(_holder)
	_results.clear()


func after_each() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		node.free()
	if is_instance_valid(_holder):
		_holder.free()


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	return rng


func _record(won: bool, bonus: bool = false) -> void:
	_results.append([won, bonus])


func _player_hit() -> DamageInfo:
	var info := DamageInfo.new()
	info.attacker = _player
	info.attacker_team = DamageInfo.Team.PLAYERS
	info.amount = 10.0
	return info


func _kill(enemy: Enemy) -> void:
	var info := _player_hit()
	info.amount = 99999.0
	enemy.health.apply_damage(info)


# --- Blanco de los desafíos ---

func test_event_target_only_counts_player_hits_once() -> void:
	var target := EventTarget.new()
	_holder.add_child(target)
	watch_signals(target)
	assert_true(target.receive_hit(_player_hit()))
	assert_false(target.receive_hit(_player_hit()), "Un golpe de área no cuenta dos veces")
	var enemy_hit := _player_hit()
	enemy_hit.attacker_team = DamageInfo.Team.ENEMIES
	target._cooldown = 0.0
	assert_false(target.receive_hit(enemy_hit), "Los enemigos no eligen")
	assert_signal_emit_count(target, "hit", 1)


# --- El enemigo correcto ---

func test_faker_wins_when_only_the_faker_is_left() -> void:
	var event := FakerEvent.new()
	_holder.add_child(event)
	event.setup(_config, _rng())
	event.resolved.connect(_record)
	assert_eq(event._real.size() + 1, FakerEvent.spawn_list(_config.faker_group).size())
	assert_eq(event._faker.damage_multiplier, 0.0, "El que finge pega de mentira")
	for enemy: Enemy in event._real.duplicate():
		_kill(enemy)
	assert_eq(_results, [[true, true]], "Ganado y con objeto de regalo")


func test_killing_the_faker_loses() -> void:
	var event := FakerEvent.new()
	_holder.add_child(event)
	event.setup(_config, _rng())
	event.resolved.connect(_record)
	_kill(event._faker)
	assert_eq(_results, [[false, false]])


# --- Braseros ---

func _braziers() -> BrazierEvent:
	var event := BrazierEvent.new()
	_holder.add_child(event)
	event.setup(_config, _rng())
	event.resolved.connect(_record)
	return event


## Índice del brasero que tiene el símbolo `symbol`.
func _brazier_with(event: BrazierEvent, symbol: int) -> int:
	return event._symbols.find(symbol)


func test_braziers_in_order_win() -> void:
	var event := _braziers()
	for symbol: int in event._order:
		event._on_hit(_player, _brazier_with(event, symbol))
	assert_eq(_results, [[true, false]])


func test_wrong_brazier_relights_all_and_spawns_blind_ones() -> void:
	var event := _braziers()
	event._on_hit(_player, _brazier_with(event, event._order[0]))
	var before: int = get_tree().get_nodes_in_group(&"enemies").size()
	event._on_hit(_player, _brazier_with(event, event._order[2]))
	assert_eq(event._step, 0, "Vuelve a empezar")
	for flame: Node3D in event._flames:
		assert_true(flame.visible, "Se prenden todos")
	assert_eq(get_tree().get_nodes_in_group(&"enemies").size(), before + _config.brazier_punish)
	assert_true(_results.is_empty())


func test_too_many_brazier_mistakes_lose() -> void:
	var event := _braziers()
	for i: int in _config.brazier_mistakes:
		event._on_hit(_player, _brazier_with(event, event._order[1]))
	assert_eq(_results, [[false, false]])


# --- Bombo ---

func _drum() -> DrumEvent:
	var event := DrumEvent.new()
	_holder.add_child(event)
	event.setup(_config, _rng())
	event.resolved.connect(_record)
	# Directo a responder (sin esperar que toque).
	event._phase = DrumEvent.Phase.ANSWER
	event._step = 0
	event._answer_left = _config.drum_answer_time
	return event


func test_drum_tiles_are_found_by_position() -> void:
	var event := _drum()
	assert_eq(event._tile_under(Vector3(DrumEvent.TILE_X[2], 0, DrumEvent.TILE_Z + 0.5)), 2)
	assert_eq(event._tile_under(Vector3(0, 0, DrumEvent.TILE_Z)), -1, "Entre baldosas no hay nada")
	assert_eq(event._tile_under(Vector3(DrumEvent.TILE_X[0], 0, DrumEvent.TILE_Z + 4.0)), -1)


func test_drum_last_round_right_wins() -> void:
	var event := _drum()
	event._round = _config.drum_rounds.size()
	event._sequence = [1, 3, 0]
	for tile: int in [1, 3, 0]:
		event.press(tile)
	assert_eq(_results, [[true, false]])


func test_drum_wrong_tile_costs_a_life_and_runs_out() -> void:
	var event := _drum()
	event._sequence = [2, 2, 1]
	event.press(0)
	assert_eq(event._mistakes, 1)
	assert_true(_results.is_empty())
	for i: int in _config.drum_mistakes - 1:
		event._phase = DrumEvent.Phase.ANSWER
		event.press(0)
	assert_eq(_results, [[false, false]])


func test_drum_counts_stepping_onto_a_tile_not_standing() -> void:
	var event := _drum()
	event._sequence = [1, 1, 1]
	_player.global_position = Vector3(DrumEvent.TILE_X[1], 0, DrumEvent.TILE_Z)
	event._standing[_player] = 1
	event._process(0.01)
	assert_eq(event._step, 0, "Quedarse parado no cuenta")
	_player.global_position = Vector3(0, 0, DrumEvent.TILE_Z)
	event._process(0.01)
	_player.global_position = Vector3(DrumEvent.TILE_X[1], 0, DrumEvent.TILE_Z)
	event._process(0.01)
	assert_eq(event._step, 1, "Salir y volver a entrar sí")


# --- Apuesta ---

func test_bet_takes_gold_and_pays_double_when_right() -> void:
	RunState.add_gold(0, 50)
	var event := BetEvent.new()
	_holder.add_child(event)
	event.setup(_config, _rng())
	event.resolved.connect(_record)
	assert_eq(RunState.get_gold(0), 50 - _config.bet_amount, "Se lleva la apuesta")
	event._phase = BetEvent.Phase.PICK
	event.pick(event._prize)
	assert_eq(_results, [[true, false]])
	assert_eq(RunState.get_gold(0), 50 - _config.bet_amount + roundi(_config.bet_amount * _config.bet_payout))


func test_bet_lost_keeps_the_gold() -> void:
	RunState.add_gold(0, 10)
	var event := BetEvent.new()
	_holder.add_child(event)
	event.setup(_config, _rng())
	event.resolved.connect(_record)
	assert_eq(event.bets[0], 10, "Si tenés menos, apostás lo que tenés")
	event._phase = BetEvent.Phase.PICK
	event.pick((event._prize + 1) % 3)
	assert_eq(_results, [[false, false]])
	assert_eq(RunState.get_gold(0), 0)


func test_bet_cannot_pick_while_shuffling() -> void:
	var event := BetEvent.new()
	_holder.add_child(event)
	event.setup(_config, _rng())
	event.resolved.connect(_record)
	event.pick(0)
	assert_true(_results.is_empty(), "Mientras mezcla no se elige")


func test_new_challenges_are_in_the_deck() -> void:
	for type: int in [RoomKind.Type.FAKER, RoomKind.Type.BRAZIERS, RoomKind.Type.DRUM, RoomKind.Type.BET]:
		assert_true(RoomKind.EVENTS.has(type))
		assert_gt(_config.challenge_weights[type], 0)
