extends SceneTree
## Benchmark de rendimiento (pulido, 2026-11-26): 4 jugadores en las salas más pesadas del
## Stage 1, con cada preset de calidad, y mide los cuadros por segundo de verdad.
## Pensado para correrlo en la compu del que hace de anfitrión en Remote Play.
##
## Uso (desde la carpeta del proyecto, SIN --headless, porque tiene que dibujar):
##   Godot_v4.7.2-stable_win64_console.exe --path . -s tools/benchmark.gd
##   ... -s tools/benchmark.gd -- high          (un solo preset)
##   ... -s tools/benchmark.gd -- high boss      (un preset y una sala)
##   ... -s tools/benchmark.gd -- high piedras,boss actual   (varias salas, con el aspecto anterior)
##   ... -s tools/benchmark.gd -- high 3_telaranas          (una sala hecha a mano, por su archivo)
## Salas: combate, aguante, estampida, boss. Al terminar deja el preset que tenían elegido.
## "piedras" (2026-12-29) es la sala Piedras paradas con la oleada común más grande, entera, y los 4
## jugadores peleando solos: nadie muere, así la cantidad de enemigos no cambia. Las hechas a mano se
## miden igual. Solo corren si se las pide. Tercer dato: comic (lo normal) o actual.
## Cuarto dato: quiénes juegan, si no son los de siempre (tali,pipo,champaka,maestro).

const ROOMS: Dictionary = {"combate": 0, "aguante": 10, "estampida": 8, "boss": 9}
const PRESETS: Array[StringName] = [&"low", &"medium", &"high"]
const CHARACTERS: Array[StringName] = [&"tali", &"croco", &"agucci", &"champaka"]
## Sala fija: la semilla que arma Piedras paradas de entrada y la oleada más grande del 1-1.
const FIXED_ROOM := "piedras"
const FIXED_SEED := 15
## (Es de antes de las tropas por escenario: queda para poder comparar con las mediciones viejas.)
const FIXED_WAVES := "res://data/rooms/stage1_combat_d.tres"
const FIXED_WAVE := 1
## A qué distancia pelea cada personaje.
const FIGHT_DISTANCE: Array[float] = [5.0, 5.0, 2.0, 2.0]
const WARMUP := 3.0
const MEASURE := 8.0

var _run: Node
var _results: Array[String] = []
var _cast: Array[StringName] = CHARACTERS.duplicate()


func _initialize() -> void:
	root.size = Vector2i(1920, 1080)
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var presets: Array[StringName] = PRESETS.duplicate()
	if args.size() > 0:
		presets = [StringName(args[0])]
	var rooms: Array = ROOMS.keys()
	if args.size() > 1:
		rooms = Array(args[1].split(","))
	var fighting: bool = rooms.any(_is_fixed)
	var comic: bool = args.size() < 3 or args[2] == "comic"
	if args.size() > 3:
		_cast.assign(Array(args[3].split(",")))
	var settings: Node = root.get_node("GameSettings")
	var original_preset: StringName = settings.current_preset_id
	# Sin sincronía vertical, para ver el margen real (no el tope de refresco del monitor).
	var original_vsync: DisplayServer.VSyncMode = DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	load("res://scripts/meta/meta_progress.gd").reset_for_tests()
	load("res://scripts/meta/hints.gd").save_enabled = false
	var pm: Node = root.get_node("PlayerManager")
	pm.reset()
	var balance: Node = root.get_node("Balance")
	for i: int in 4:
		pm.join(false, 70 + i)
	var input_script: GDScript = load("res://tools/benchmark_input.gd")
	for slot: Variant in pm.active_slots():
		if fighting:
			slot.input = load("res://scripts/visual_tests/fight_bot_input.gd").new(70 + slot.index,
					FIGHT_DISTANCE[slot.index])
		else:
			slot.input = input_script.new(false, 70 + slot.index)
		slot.character = balance.get_character(_cast[slot.index])
	pm.joining_open = false
	var rs: Node = root.get_node("RunState")
	rs.start_run(FIXED_SEED if fighting else 1234)
	rs.run_log.save_enabled = false
	_run = load("res://scenes/run/stage_run.tscn").instantiate()
	root.add_child(_run)
	if fighting:
		for slot: Variant in pm.active_slots():
			slot.input.player = _run.players[slot.index]
	_run.comic_look.set_on(comic)
	await _wait(1.0)
	print("Benchmark: 4 jugadores (%s), ventana %s, %s" % [", ".join(_cast), root.size,
			RenderingServer.get_video_adapter_name()])
	for preset: StringName in presets:
		settings.set_quality(preset)
		for room_name: Variant in rooms:
			await _measure(String(preset), String(room_name), ROOMS.get(room_name, 0), _is_fixed(room_name))
	settings.set_quality(original_preset)
	DisplayServer.window_set_vsync_mode(original_vsync)
	print("\nResultados (objetivo: 60 fps; '1% bajo' = los peores cuadros, lo que se siente como tirones)")
	print("Preset  Sala       Promedio  1% bajo  Llamadas de dibujo  Objetos  Enemigos")
	for line: String in _results:
		print(line)
	quit()


func _is_fixed(room_name: String) -> bool:
	return not ROOMS.has(room_name)


func _measure(preset: String, room_name: String, type: int, fixed: bool) -> void:
	_run._transitioning = false
	_run._failed = false
	root.get_node("RunState").rooms_seen.clear()
	if fixed and room_name != FIXED_ROOM:
		var one: Array[PackedScene] = [load("res://scenes/rooms/hand/%s.tscn" % room_name)]
		var scenario: int = int(room_name.left(1))
		root.get_node("RunState").scenario = scenario - 1
		_run.config = _run.config.duplicate()
		_run.config.set("combat_rooms_%d" % scenario, one)
	_run.build_room(type)
	if fixed:
		print("Sala: %s" % _run.template.template_name)
		_run.director.waves = load(FIXED_WAVES)
		_run.director.wave_index = FIXED_WAVE - 1
	var times: Array[float] = []
	var draw_calls: int = 0
	var objects: int = 0
	var enemies: int = 0
	var spikes: Array[String] = []
	var nodes_before: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var elapsed: float = 0.0
	var last: int = Time.get_ticks_usec()
	while elapsed < WARMUP + MEASURE:
		await process_frame
		var now: int = Time.get_ticks_usec()
		var frame: float = (now - last) / 1_000_000.0
		last = now
		elapsed += frame
		_keep_alive(&"players")
		if fixed:
			_keep_alive(&"enemies")
		if elapsed < WARMUP:
			continue
		times.append(frame)
		var nodes_now: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		if frame > 0.025 and spikes.size() < 6:
			spikes.append("%.0f ms (nodos %+d, física %.1f ms)" % [frame * 1000.0, nodes_now - nodes_before,
					Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
		nodes_before = nodes_now
		draw_calls = maxi(draw_calls, RenderingServer.get_rendering_info(
				RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		objects = maxi(objects, RenderingServer.get_rendering_info(
				RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME))
		enemies = maxi(enemies, get_nodes_in_group(&"enemies").size())
	times.sort()
	var total: float = 0.0
	for t: float in times:
		total += t
	var average_fps: float = times.size() / total if total > 0.0 else 0.0
	var worst: Array[float] = times.slice(int(times.size() * 0.99))
	var worst_avg: float = 0.0
	for t: float in worst:
		worst_avg += t
	var low_fps: float = worst.size() / worst_avg if worst_avg > 0.0 else 0.0
	var line: String = "%-7s %-10s %8.0f  %7.0f  %18d  %7d  %8d" % [preset, room_name, average_fps,
			low_fps, draw_calls, objects, enemies]
	_results.append(line)
	print(line)
	if not spikes.is_empty():
		print("   tirones: ", "; ".join(spikes))


func _keep_alive(group: StringName) -> void:
	for node: Node in get_nodes_in_group(group):
		var health: Variant = node.get("health")
		if health != null and not health.is_dead:
			health.current = health.max_health


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
