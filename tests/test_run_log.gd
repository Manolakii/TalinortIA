extends "res://tests/helpers/kit_test.gd"
## Registro de balance de la partida (RunLog).

var _log: RunLog


func before_each() -> void:
	RunState.start_run(5)
	make_player(&"croco")
	_log = RunState.run_log


func _entry() -> Dictionary:
	return _log.player_entry(0)


func test_never_writes_files_under_tests() -> void:
	assert_false(_log.save_enabled, "Con GUT no se toca la carpeta de registros")
	assert_eq(_log.finish("perdieron"), "")


func test_damage_is_split_by_source() -> void:
	var enemy := enemy_at(Vector3(0, 0, -3), 1000.0)
	var kit_hit: DamageInfo = _player.kit.make_hit(40.0)
	kit_hit.is_crit = false
	enemy.receive_hit(kit_hit)
	var relic_hit: DamageInfo = _player.kit.make_hit(25.0)
	relic_hit.is_crit = false
	relic_hit.source = &"reliquia:ejecutor"
	enemy.receive_hit(relic_hit)
	var by_source: Dictionary = _entry()["danio_por_fuente"]
	assert_almost_eq(float(by_source.get("reliquia:ejecutor", 0.0)), 25.0, 0.1)
	var kit_total: float = float(by_source.get(RunLog.BASIC, 0.0)) + float(by_source.get(RunLog.ABILITIES, 0.0))
	assert_almost_eq(kit_total, 40.0, 0.1, "El golpe del kit va a golpe común o a habilidades")


func test_item_procs_name_their_item() -> void:
	RunState.add_item(0, &"petardo_birig")
	_player.rebuild_modifiers()
	var victim := enemy_at(Vector3(0, 0, -3), 10.0)
	enemy_at(Vector3(1.5, 0, -3), 1000.0)
	var info: DamageInfo = _player.kit.make_hit(50.0)
	info.is_crit = false
	victim.receive_hit(info)
	assert_gt(float(_entry()["danio_por_fuente"].get("objeto:petardo_birig", 0.0)), 0.0,
			"La explosión del Petardo queda a nombre del Petardo")


func test_rooms_picks_gold_and_downs() -> void:
	_log.room_started("1-1 · Sala de prueba")
	RunState.add_item(0, &"cuerno_de_gronk")
	RunState.add_gold(0, 30)
	RunState.add_gold(0, -20)
	var enemy := enemy_at(Vector3(0, 0, -3))
	var bite: DamageInfo = Combat.make_hit(enemy, DamageInfo.Team.ENEMIES, 12.0, 0.0, 1.0)
	_player.receive_hit(bite)
	Events.player_downed.emit(_player)
	_log.room_finished("ganada")
	var entry: Dictionary = _entry()
	assert_eq(entry["elecciones"][0], {"tipo": "objeto", "id": "cuerno_de_gronk", "donde": "1-1 · Sala de prueba"})
	assert_eq(entry["oro_ganado"], 30)
	assert_eq(entry["oro_gastado"], 20)
	assert_gt(float(entry["recibido_por_enemigo"].get(String(enemy.enemy_id), 0.0)), 0.0)
	assert_eq(entry["caidas"][0]["quien"], String(enemy.enemy_id), "Sabe quién lo tiró")
	var room: Dictionary = _log.data["salas"][0]
	assert_eq(room["sala"], "1-1 · Sala de prueba")
	assert_eq(room["caidas"], 1)
	assert_eq(room["resultado"], "ganada")


func test_finish_adds_totals_and_result() -> void:
	RunState.add_special(0, &"piedra_suerte")
	_log.finish("ganaron")
	assert_false(_log.active)
	assert_eq(_log.data["resultado"], "ganaron")
	assert_eq(_entry()["personaje"], "croco")
	assert_true(_entry()["reliquias"].has(&"piedra_suerte"))
