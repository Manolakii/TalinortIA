extends SceneTree
## Mide el prototipo del Stage 2 (2026-12-30) con 4 jugadores peleando solos: las peleas y, sobre todo, los
## viajes sin pantalla de carga. SIN --headless, porque tiene que dibujar:
##   Godot_v4.7.2-stable_win64_console.exe --path . -s tools/stage2_benchmark.gd
## "Peor cuadro" es el corte más largo: hasta 17 ms no se nota; desde unos 33, sí. No guarda nada.

const CHARACTERS: Array[StringName] = [&"tali", &"croco", &"agucci", &"champaka"]
const FIGHT_DISTANCE: Array[float] = [5.0, 5.0, 2.0, 2.0]
const FIGHT_TIME := 9.0

var _game: Node
var _times: Array[float] = []
var _slow: Array[String] = []
var _enemies: int = 0
var _last: int = 0
var _clock: float = 0.0


func _initialize() -> void:
	root.size = Vector2i(1920, 1080)
	await process_frame
	var vsync: DisplayServer.VSyncMode = DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	load("res://scripts/meta/meta_progress.gd").reset_for_tests()
	load("res://scripts/meta/hints.gd").save_enabled = false
	var pm: Node = root.get_node("PlayerManager")
	pm.reset()
	for i: int in 4:
		pm.join(false, 70 + i)
	for slot: Variant in pm.active_slots():
		slot.input = load("res://scripts/visual_tests/fight_bot_input.gd").new(70 + slot.index, FIGHT_DISTANCE[slot.index])
		slot.character = root.get_node("Balance").get_character(CHARACTERS[slot.index])
	pm.joining_open = false
	root.get_node("RunState").run_log.save_enabled = false
	root.get_node("RunState").start_run(1234)
	change_scene_to_file("res://scenes/visual_tests/stage2_prototype.tscn")
	await process_frame
	await process_frame
	_game = current_scene
	for slot: Variant in pm.active_slots():
		slot.input.player = _game.players[slot.index]
	print("4 jugadores, %s, calidad %s, %s" % [root.size, root.get_node("GameSettings").current_preset_id,
			RenderingServer.get_video_adapter_name()])
	print("Momento              Promedio  1% bajo  Peor cuadro  Enemigos")
	await _run_for(2.0)
	await _reset()
	await _run_for(FIGHT_TIME)
	_report("Pelea A")
	for way: int in [0, 1, 0]:
		await _win()
		await _run_for(1.6)
		await _reset()
		var index: int = _game.index
		_game._choose(way)
		while _game.index == index:
			await _frame()
		await _run_for(0.5)
		_report("Viaje en nave" if way == 0 else "Puente")
		print("      dura %.2f s" % _game.last_trip["seconds"])
		# Recién bajados, lejos de los enemigos: se acercan caminando y los van despertando de a grupos.
		for player: Node3D in _game.players:
			player.global_position = _game.platform.position + Vector3(-11.0 + 1.3 * player.slot.index, 0, _game.platform.south() - 1.6)
			player.reset_physics_interpolation()
		await _reset()
		await _run_for(FIGHT_TIME)
		_report("Pelea %s" % "BAB"[_game.index - 1])
	DisplayServer.window_set_vsync_mode(vsync)
	quit()


func _win() -> void:
	while _game.stage == 0:
		for enemy: Node in get_nodes_in_group(&"enemies"):
			var info: RefCounted = load("res://scripts/combat/damage_info.gd").new()
			info.amount = 99999.0
			enemy.health.apply_damage(info)
		await _run_for(0.1)


## Escribir en la consola tarda unos 40 ms: se dejan pasar unos cuadros para no contarlo como un corte.
func _reset() -> void:
	for i: int in 6:
		await process_frame
	_last = Time.get_ticks_usec()
	_times.clear()
	_slow.clear()
	_enemies = 0
	_clock = 0.0


func _run_for(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await _frame()


func _frame() -> void:
	await process_frame
	var now: int = Time.get_ticks_usec()
	var frame: float = (now - _last) / 1000.0
	_last = now
	if frame > 5000.0:
		return
	_times.append(frame)
	_clock += frame / 1000.0
	if frame > 17.0:
		var next: Variant = _game._next
		var now_left: String = "falta armar %d" % next._steps.size() if is_instance_valid(next) else \
				"%d enemigos, oleada %d%s" % [get_nodes_in_group(&"enemies").size(), _game.director.wave_index + 1,
				", recién llegados" if _game._ship != null or _game._old != null else ""]
		_slow.append("%.0f ms (a los %.1f s de este momento, %s)" % [frame, _clock, now_left])
	var foes: Array[Node] = get_nodes_in_group(&"enemies")
	_enemies = maxi(_enemies, foes.size())
	for group: Array[Node] in [foes, get_nodes_in_group(&"players")] as Array[Array]:
		for node: Node in group:
			if not node.health.is_dead:
				node.health.current = node.health.max_health


func _report(title: String) -> void:
	var sorted: Array[float] = _times.duplicate()
	sorted.sort()
	var total: float = 0.0
	for t: float in sorted:
		total += t
	var worst: Array[float] = sorted.slice(int(sorted.size() * 0.99))
	var worst_total: float = 0.0
	for t: float in worst:
		worst_total += t
	print("%-20s %8.0f  %7.0f  %8.1f ms  %8d" % [title, sorted.size() * 1000.0 / total, worst.size() * 1000.0 / worst_total,
			sorted[-1], _enemies])
	if not _slow.is_empty():
		print("      más de 17 ms: ", "; ".join(_slow.slice(0, 8)))
