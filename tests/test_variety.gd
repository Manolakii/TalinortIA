extends GutTest
## Variedad entre partidas: las salas no se repiten en una partida y las recientes salen menos.

const StageRun := preload("res://scripts/run/stage_run.gd")

var _config: StageRoomsConfig


func before_each() -> void:
	RoomMemory.reset_for_tests()
	_config = Balance.stage_rooms(0)


func after_all() -> void:
	RoomMemory.reset_for_tests()
	RunState.start_run(1)


## Las rutas de las salas de una partida entera.
func _play(seed_value: int) -> Array[String]:
	RunState.start_run(seed_value)
	var rooms: Array[String] = []
	for scenario: int in 3:
		RunState.scenario = scenario
		for i: int in _config.rooms_per_scenario:
			RunState.room_index = i
			var recent: Array = RunState.recent_rooms.get(RoomMemory.key(0, scenario), [])
			var room: PackedScene = StageRun.pick_room(_config.combat_rooms(scenario), RunState.rooms_seen,
					recent, _config.fresh_room_tickets, RunState.room_rng(&"layout"))
			RunState.note_room(room.resource_path, _config.room_memory)
			rooms.append(room.resource_path)
			RunState.rooms_played += 1
	return rooms


func test_no_room_repeats_in_a_run() -> void:
	for i: int in 200:
		var rooms: Array[String] = _play(0)
		var unique: Dictionary = {}
		for path: String in rooms:
			unique[path] = true
		assert_eq(unique.size(), 9)


func test_rooms_of_the_last_run_come_out_less() -> void:
	var before: Array[String] = _play(0)
	var repeated: int = 0
	for i: int in 400:
		var rooms: Array[String] = _play(0)
		repeated += rooms.filter(func(path: String) -> bool: return before.has(path)).size()
		before = rooms
	var average: float = repeated / 400.0
	gut.p("Salas repetidas de la partida anterior: %.2f de 9" % average)
	assert_between(average, 0.3, 2.0, "Sorteando todas por igual eran unas 3")


func test_every_room_still_comes_out() -> void:
	var seen: Dictionary = {}
	for i: int in 60:
		for path: String in _play(0):
			seen[path] = true
	assert_eq(seen.size(), 25)


func test_a_chosen_seed_always_gives_the_same_rooms() -> void:
	var first: Array[String] = _play(15)
	_play(0)
	assert_eq(_play(15), first, "La memoria no cambia una partida con semilla elegida")
	assert_eq(first[0].get_file(), "1_piedras.tscn", "comic_room_start cuenta con esta sala")


## Online, cada compu recuerda salas distintas: mandan las del anfitrión.
func test_online_everyone_uses_the_rooms_of_the_host() -> void:
	_play(0)
	var host_memory: Dictionary = RoomMemory.snapshot()
	RoomMemory.reset_for_tests()
	_play(0)
	RunState.start_run(77, host_memory)
	assert_eq(RunState.recent_rooms, host_memory)
	assert_true(RunState.uses_room_memory, "Igual anota lo que ve")


func test_memory_keeps_only_the_last_ones() -> void:
	for room: String in ["a", "b", "c", "a", "d"]:
		RoomMemory.remember(0, 0, room, 3)
	assert_eq(RoomMemory.snapshot()["0-0"], ["c", "a", "d"])
	assert_false(RoomMemory.save_enabled, "En los tests no se guarda")


func test_a_tiny_pool_never_gets_stuck() -> void:
	var pool: Array[PackedScene] = [_config.combat_rooms_1[0]]
	var seen: Array[String] = [pool[0].resource_path]
	assert_eq(StageRun.pick_room(pool, seen, [], 4, RandomNumberGenerator.new()), pool[0])
