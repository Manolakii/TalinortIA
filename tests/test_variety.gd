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


# --- Tropas por escenario ---

## La tabla que aprobó el grupo: en cuántos de los 4 grupos de combate está cada enemigo.
const TABLE: Array[Dictionary] = [
	{&"talinorteano_cegado": 4, &"hondero_cegado": 4, &"gronk": 2},
	{&"talinorteano_cegado": 4, &"soldado_agucci": 4, &"tirador_agucci": 4, &"chaman_sombra": 1},
	{&"talinorteano_cegado": 4, &"hondero_cegado": 4, &"chaman_sombra": 4, &"gronk": 1, &"soldado_agucci": 1},
]


func _enemies_of(waves: RoomWaves) -> Dictionary:
	var found: Dictionary = {}
	for wave: String in waves.waves:
		for entry: RoomWaves.Entry in RoomWaves.parse_wave(wave):
			found[entry.enemy_id] = int(found.get(entry.enemy_id, 0)) + entry.count
	return found


func _life(waves: RoomWaves) -> float:
	var total: float = 0.0
	for wave: String in waves.waves:
		for entry: RoomWaves.Entry in RoomWaves.parse_wave(wave):
			var data: EnemyData = load("res://data/enemies/%s.tres" % entry.enemy_id)
			total += data.max_health * (entry.count - entry.elites + entry.elites * Balance.elite.health_multiplier)
	return total


func test_each_scenario_has_the_enemies_of_the_table() -> void:
	for scenario: int in 3:
		var groups: Array[RoomWaves] = _config.waves_for(RoomKind.Type.COMBAT, scenario)
		assert_eq(groups.size(), 4)
		var count: Dictionary = {}
		for group: RoomWaves in groups:
			for id: StringName in _enemies_of(group):
				count[id] = int(count.get(id, 0)) + 1
		assert_eq(count, TABLE[scenario], "1-%d" % (scenario + 1))
		for type: int in [RoomKind.Type.ELITE, RoomKind.Type.SURVIVAL]:
			for group: RoomWaves in _config.waves_for(type, scenario):
				for id: StringName in _enemies_of(group):
					assert_true(TABLE[scenario].has(id), "%s en 1-%d" % [id, scenario + 1])


## Antes, en promedio: 2075 de vida por combate y 2635 por élite (sin escalar).
func test_fights_are_about_as_long_as_before() -> void:
	for scenario: int in 3:
		for pair: Array in [[RoomKind.Type.COMBAT, 2075.0], [RoomKind.Type.ELITE, 2635.0]]:
			var groups: Array[RoomWaves] = _config.waves_for(pair[0], scenario)
			var total: float = 0.0
			for group: RoomWaves in groups:
				total += _life(group)
			var ratio: float = total / groups.size() / pair[1]
			gut.p("1-%d %s: %d de vida (%d%%)" % [scenario + 1, "combate" if pair[0] == 0 else "élite",
					total / groups.size(), ratio * 100.0])
			assert_between(ratio, 0.85, 1.1)


func test_elite_rooms_have_elites_and_never_a_chaman() -> void:
	for scenario: int in 3:
		for group: RoomWaves in _config.waves_for(RoomKind.Type.ELITE, scenario):
			var elites: int = 0
			for wave: String in group.waves:
				for entry: RoomWaves.Entry in RoomWaves.parse_wave(wave):
					elites += entry.elites
					assert_false(entry.enemy_id == &"chaman_sombra" and entry.elites > 0)
			assert_between(elites, 1, 2, "GDD: 1 o 2 élites")


## Se colgaba (2026-12-30): en el aguante no hay oleadas, y el árbol vigía no sabía a quién llamar.
func test_watch_tree_calls_for_help_in_every_kind_of_fight() -> void:
	for type: int in [RoomKind.Type.COMBAT, RoomKind.Type.ELITE, RoomKind.Type.SURVIVAL]:
		var director := CombatDirector.new()
		director.waves = _config.waves_for(type, 2)[0]
		director.survival_time = 40.0 if type == RoomKind.Type.SURVIVAL else 0.0
		add_child(director)
		director._on_alarm()
		assert_eq(director._pending.size(), CombatDirector.ALARM_REINFORCEMENTS)
		for spec: Dictionary in director._pending:
			assert_true(ResourceLoader.exists("res://scenes/enemies/%s.tscn" % spec["id"]))
		director.free()


## --- Puertas (mejora 3) ---

func _doors(room_index: int, seed_value: int) -> Array[int]:
	var run = StageRun.new()
	run.config = _config
	RunState.room_index = room_index
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var rolled: Array[int] = run.roll_doors(rng)
	run.free()
	return rolled


func test_doors_follow_the_table() -> void:
	var count: Dictionary = {}
	var on_the_left: int = 0
	for i: int in 4000:
		var doors: Array[int] = _doors(0, i)
		assert_true(doors.size() == 2 and doors[0] != doors[1])
		for reward: int in doors:
			count[reward] = count.get(reward, 0) + 1
		if doors[0] == RoomKind.Reward.ITEM:
			on_the_left += 1
	assert_almost_eq(count[RoomKind.Reward.ITEM] / 4000.0, 0.6, 0.04)
	assert_almost_eq(count[RoomKind.Reward.GOLD] / 4000.0, 0.5, 0.04)
	assert_almost_eq(count[RoomKind.Reward.SURPRISE] / 4000.0, 0.45, 0.04)
	assert_almost_eq(count[RoomKind.Reward.ELITE] / 4000.0, 0.45, 0.04)
	assert_almost_eq(on_the_left / float(count[RoomKind.Reward.ITEM]), 0.5, 0.05, "Cambian de lado")


func test_no_elite_door_to_the_first_room_of_a_scenario() -> void:
	for i: int in 300:
		assert_false(_doors(_config.rooms_per_scenario - 1, i).has(RoomKind.Reward.ELITE))


func test_elite_fights_are_never_hidden() -> void:
	assert_eq(_config.room_weights[RoomKind.Type.ELITE], 0)


func test_surprise_item_is_always_rare_or_better() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var seen: Dictionary = {}
	for i: int in 500:
		var options: Array[GenericItem] = Balance.generic_items.offer([], rng, 1, _config.surprise_min_rarity)
		assert_eq(options.size(), 1)
		assert_gte(options[0].rarity, 1)
		seen[options[0].rarity] = true
	assert_eq(seen.size(), 3, "Salen raros, épicos y legendarios")


func test_every_door_says_why_to_choose_it() -> void:
	var run = StageRun.new()
	run.config = _config
	RunState.scenario = 0
	RunState.room_index = 0
	for pair: Vector2i in _config.door_pairs:
		for reward: int in [pair.x, pair.y]:
			assert_ne(run.door_note(reward), "")
	assert_string_contains(run.door_note(RoomKind.Reward.GOLD), "45 a 60")
	run.free()
