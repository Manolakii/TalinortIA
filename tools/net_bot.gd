extends SceneTree
## Prueba del modo online sin gente: abre el juego, crea una partida o se une a una, y juega solo.
## Se abren dos (o más) a la vez y después se comparan sus registros con tools/net_compare.py.
##   Godot --headless --path . -s tools/net_bot.gd -- host out=a.jsonl players=2
##   Godot --headless --path . -s tools/net_bot.gd -- join out=b.jsonl
## Opciones: port=24850  char=tali  secs=60  seed=15  hp=0.25 (vida de los enemigos)  at=2,2 (escenario
## y sala donde arranca)  challenge=13 (qué desafío sale)  mortal=1  quit=20 (se va a los 20 s de jugar)
## screen=1 (entra por la pantalla de online)  lazy=1 (se queda quieto en las salas)  kill=15 (se cae a los 15 s)  shots=carpeta (una captura cada `every` segundos; sin --headless).
## shop=1 (al empezar le compra a Yole).  memory=2 (arranca recordando las salas 2, 3 y 4 de cada escenario;
## con seed=0, para ver que todos usan las del anfitrión).
## scene=res://scenes/visual_tests/stage2_prototype.tscn (arranca ahí en vez de Birig Bamba).
## finale=8 (a los 8 s de llegar al Gronk Gigante le gana el anfitrión; con guest_kills=1, el invitado)
## guest=1 (la nave del final la usa el invitado).
## Nunca escribe los progresos ni los ajustes guardados.

const A := {"attack": 0, "ability": 1, "dodge": 2, "ultimate": 3, "interact": 6, "confirm": 8,
		"right": 11, "back": 9}

var args: Dictionary = {}
var boss_time: float = 0.0
var ship_state: int = -1
var shop_time: float = 0.0
var hosting: bool = false
var net: Node
var pm: Node
var rs: Node
var dedos: RefCounted
var out: FileAccess
var time: float = 0.0
var game_time: float = 0.0
var log_timer: float = 0.0
var shot_timer: float = 0.0
var shots: int = 0
var last_serial: int = -1
var stuck: float = 0.0
var last_at: Vector3 = Vector3.ZERO
var detour: float = 0.0
var detour_way: Vector2 = Vector2.ZERO
var pulse: float = 0.0
var challenged: bool = false
var warped: bool = false
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	if not DisplayServer.get_name() == "headless":
		root.size = Vector2i(1280, 720)
	await process_frame
	for arg: String in OS.get_cmdline_user_args():
		if arg == "host":
			hosting = true
		elif arg.contains("="):
			args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	rng.seed = 7 if hosting else 11 + int(args.get("n", "1"))
	load("res://scripts/meta/meta_progress.gd").reset_for_tests()
	load("res://scripts/meta/hints.gd").save_enabled = false
	net = root.get_node("Net")
	pm = root.get_node("PlayerManager")
	rs = root.get_node("RunState")
	rs.run_log.save_enabled = false
	root.get_node("GameSettings").show_debug_overlay = false
	root.get_node("GameSettings").hints = false
	out = FileAccess.open(args.get("out", "user://bot.jsonl"), FileAccess.WRITE)
	var balance: Node = root.get_node("Balance")
	var hp: float = float(args.get("hp", "0.25"))
	for i: int in balance.difficulty.enemy_health.size():
		balance.difficulty.enemy_health[i] *= hp
	var config: Resource = balance.stage_rooms(0)
	if args.has("challenge"):
		config.challenge_door_chance = 1.0
		for i: int in config.challenge_weights.size():
			config.challenge_weights[i] = 1 if i == int(args["challenge"]) else 0
	if args.has("memory"):
		for scenario: int in 3:
			var pool: Array = config.combat_rooms(scenario)
			for i: int in 3:
				load("res://scripts/run/room_memory.gd").remember(0, scenario,
						pool[(int(args["memory"]) + i) % pool.size()].resource_path, 3)
	pm.reset()
	net.failed.connect(func(text: String) -> void: say({"failed": text}))
	net.notice.connect(func(text: String) -> void: say({"notice": text}))
	net.joined.connect(func() -> void:
		say({"joined": net.my_index})
		if not args.has("screen"):
			change_scene_to_file("res://scenes/ui/join_screen.tscn")
		create_timer(0.5).timeout.connect(enter_lobby))
	physics_frame.connect(tick)
	if hosting:
		net.host_game(false, int(args.get("port", "24850")))
	else:
		await create_timer(1.5).timeout
		if args.has("screen"):
			# Como una persona: por la pantalla de online, escribiendo la dirección.
			change_scene_to_file("res://scenes/ui/online_screen.tscn")
			await create_timer(1.5).timeout
			current_scene._code.text = "127.0.0.1:%s" % args.get("port", "24850")
			current_scene._join.pressed.emit()
			return
		net.join_game(args.get("ip", "127.0.0.1"), int(args.get("port", "24850")))


func say(data: Dictionary) -> void:
	data["t"] = Time.get_unix_time_from_system()
	out.store_line(JSON.stringify(data))
	out.flush()


func enter_lobby() -> void:
	var slot: RefCounted = pm.join(false, 90)
	dedos = load("res://tools/net_bot_input.gd").new(false, 90)
	slot.input = dedos
	for i: int in 8:
		if String(slot.character.id) == args.get("char", String(slot.character.id)):
			break
		pm.cycle_character(slot, 1)
	await create_timer(0.5).timeout
	pm.set_ready(slot, true)
	if not hosting:
		return
	while net.members.size() < int(args.get("players", "2")) or not net.everyone_ready():
		await process_frame
	await create_timer(0.5).timeout
	net.start_game(args.get("scene", "res://scenes/hub/birig_bamba.tscn"), int(args.get("seed", "15")))


func tick() -> void:
	var delta: float = 1.0 / 60.0
	time += delta
	if net.in_game:
		game_time += delta
	if game_time > float(args.get("secs", "60")) or time > float(args.get("secs", "60")) + 60.0:
		say({"end": true})
		quit()
		return
	if args.has("quit") and game_time > float(args["quit"]):
		say({"quit": true})
		quit()
		return
	var scene: Node = current_scene
	if scene == null or dedos == null:
		return
	if net.in_game or net.host_gone:
		play(scene, delta)
		watch(scene, delta)


# --- Jugar ---

func play(scene: Node, delta: float) -> void:
	dedos.want.clear()
	dedos.want_move = Vector2.ZERO
	dedos.want_aim = Vector2.ZERO
	pulse += delta
	var tap: bool = fmod(pulse, 0.3) < 0.1
	var me: Node3D = net.players.mine()
	if me == null or scene.get("players") == null:
		return
	# kill=15: a los 15 s de jugar se cae (para probar que lo revivan).
	if args.has("kill") and game_time > float(args["kill"]) and not me.is_downed() and scene.get("_room_root") != null:
		args.erase("kill")
		me.health.make_invulnerable(0.0)
		me.health.set("_invulnerable_time", 0.0)
		var hit: RefCounted = load("res://scripts/combat/damage_info.gd").new()
		hit.amount = 9999.0
		me.health.apply_damage(hit)
		say({"killed": me.health.is_dead})
	elif not args.has("mortal") and not me.is_downed():
		me.health.make_invulnerable(1.0)
	# finale=8: a los 8 s de estar con el Gronk Gigante, el anfitrión llama refuerzos y le gana.
	var boss: Node = get_first_node_in_group("boss")
	if args.has("finale") and hosting != args.has("guest_kills") and boss != null and not boss.health.is_dead:
		boss_time += delta
		if boss_time > float(args["finale"]):
			if hosting:
				boss._summon()
			boss.health.make_invulnerable(0.0)
			boss.health.set("_invulnerable_left", 0.0)
			var last: RefCounted = load("res://scripts/combat/damage_info.gd").new()
			last.amount = 999999.0
			last.attacker = me
			boss.receive_hit(last)
			say({"boss_beaten": boss.health.is_dead})
	if scene.get("ship") != null and ship_state != scene.ship.state:
		ship_state = scene.ship.state
		say({"ship": ship_state, "at": [scene.ship.global_position.x, scene.ship.global_position.z], "enemies_left": get_nodes_in_group("enemies").size()})
	if args.has("shop") and scene.name.begins_with("Birig") and shop_time < 9.0:
		shop(scene, me, tap, delta)
		return
	if me.menu_locked or (scene.get("_result_screen") != null and scene._result_screen.get("_active") == true):
		dedos.want[A.confirm] = tap and rng.randf() < 0.7
		return
	if args.has("at") and not warped and scene.name.begins_with("Birig"):
		warped = true
		rs.scenario = int(args["at"].get_slice(",", 0))
		rs.room_index = int(args["at"].get_slice(",", 1))
	if args.has("lazy") and scene.get("_room_root") != null:
		return
	var goal: Array = pick_goal(scene, me)
	if goal.is_empty():
		wander(delta)
		return
	var way: Vector3 = goal[0] - me.global_position
	way.y = 0
	var flat := Vector2(way.x, way.z)
	var near: float = goal[1]
	if flat.length() > 0.1:
		dedos.want_aim = flat.normalized()
	if flat.length() > near:
		dedos.want_move = flat.normalized()
		unstick(me, delta)
	match goal[2]:
		"fight":
			if flat.length() < near + 3.0:
				dedos.want[A.attack] = true
				dedos.want[A.ability] = fmod(pulse, 2.5) < 0.1
				dedos.want[A.ultimate] = fmod(pulse, 5.0) < 0.1
				dedos.want[A.dodge] = fmod(pulse, 3.3) < 0.1
		"use":
			dedos.want[A.interact] = tap and flat.length() <= near + 0.3
		"hold":
			dedos.want[A.interact] = flat.length() <= near + 0.3


## shop=1: apenas llega a Birig Bamba le compra unas cosas a Yole y se va de la tienda.
func shop(scene: Node, me: Node3D, tap: bool, delta: float) -> void:
	if shop_time == 0.0:
		rs.add_gold(me.slot.index, 1500)
		scene._talk(me, "yole", null)
	shop_time += delta
	if shop_time < 8.0:
		dedos.want[A.confirm] = tap
		dedos.want[A.right] = not tap and fmod(pulse, 1.2) < 0.25
	else:
		dedos.want[A.back] = tap
	if shop_time >= 9.0:
		say({"shopped": rs.shop_state.get(me.slot.index, {}).get("sold", []).size(), "gold_left": rs.get_gold(me.slot.index),
				"locked": me.menu_locked})


func unstick(me: Node3D, delta: float) -> void:
	if detour > 0.0:
		detour -= delta
		dedos.want_move = detour_way
		return
	stuck = stuck + delta if me.global_position.distance_to(last_at) < 0.04 else 0.0
	last_at = me.global_position
	if stuck > 0.4:
		stuck = 0.0
		detour = rng.randf_range(0.4, 1.1)
		detour_way = dedos.want_move.rotated(rng.randf_range(1.2, 2.2) * (1 if rng.randf() < 0.5 else -1))


func wander(delta: float) -> void:
	detour -= delta
	if detour <= 0.0:
		detour = 1.0
		detour_way = Vector2.from_angle(rng.randf() * TAU)
	dedos.want_move = detour_way


## [adónde, a qué distancia, qué hacer]
func pick_goal(scene: Node, me: Node3D) -> Array:
	if scene.get("platform") != null:
		var sky: Array = pick_sky_goal(scene, me)
		if not sky.is_empty():
			return sky
	for player: Node3D in scene.players:
		if is_instance_valid(player) and player != me and player.is_downed():
			return [player.global_position, 1.0, "hold"]
	if scene.get("_ship") != null:
		return [scene._ship.global_position, 1.5, "use"] if hosting or args.has("pushy") else [scene._ship.global_position, 3.0, ""]
	if scene.get("ship") != null:
		return [scene.ship.global_position, 4.2, "use" if hosting != args.has("guest") else ""]
	var enemy: Node3D = nearest(me, get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return not e.health.is_dead))
	if enemy != null:
		return [enemy.global_position, 1.8, "fight"]
	if scene.get("_doors_shown"):
		var doors: Array = scene.find_children("*", "RoomDoor", true, false).filter(func(d: Node) -> bool: return d.is_open)
		for door: Node3D in doors:
			if door.reward == 3 and args.has("challenge") and not challenged:
				return [door.global_position + Vector3(0, 0, 1.2), 0.8, "use"]
		doors = doors.filter(func(d: Node) -> bool: return d.reward != 3)
		var chosen: Node3D = nearest(me, doors)
		if chosen != null:
			return [chosen.global_position + Vector3(0, 0, 1.2), 0.8, "use"]
	if scene.get("in_challenge"):
		challenged = true
	for type: String in ["PrisonerCage", "Chest", "EscortCart"]:
		var thing: Node3D = nearest(me, scene.find_children("*", type, true, false).filter(func(c: Node) -> bool:
			return not c.get("is_open") and not c.get("is_opened") and not c.get("freed")))
		if thing != null:
			return [thing.global_position, 1.4, "hold" if type == "PrisonerCage" else "use"]
	return []


## Prototipo del Stage 2: bajar de la nave o cruzar el puente, y elegir una vez cada salida.
func pick_sky_goal(scene: Node, me: Node3D) -> Array:
	var platform: Node3D = scene.platform
	if scene.stage in [2, 3, 5]:
		return [me.global_position, 1.0, ""]
	if scene.stage == 4:
		return [Vector3(9, 0, me.global_position.z - 3.0) if absf(me.global_position.x - 9.0) < 1.0 else Vector3(9, 0, platform.position.z + platform.north() + 1.5), 0.3, ""]
	if scene.stage == 0 and me.global_position.z > platform.position.z + platform.south() - 2.0:
		return [Vector3(me.global_position.x, 0, me.global_position.z - 4.0), 0.3, ""]
	if scene.stage == 1 and not scene._exits.is_empty():
		var way: int = scene.index % 2
		for sign: Node3D in scene._exits:
			if sign.way == way:
				return [sign.global_position + Vector3(0, 0, 0.6), 0.8, "use" if args.has("pushy") or (hosting and not args.has("shy")) else ""]
		return [me.global_position, 1.0, ""]
	return []


func nearest(me: Node3D, nodes: Array) -> Node3D:
	var best: Node3D = null
	for node: Node3D in nodes:
		if best == null or node.global_position.distance_to(me.global_position) < best.global_position.distance_to(me.global_position):
			best = node
	return best


# --- Registro ---

func watch(scene: Node, delta: float) -> void:
	if scene.get("_room_root") != null and net.room.serial != last_serial and net.room.built:
		last_serial = net.room.serial
		say({"layout": layout(scene._room_root), "serial": last_serial, "type": scene.room_type,
				"title": scene.room_title(), "variants": str(scene.variants)})
	if args.has("shots"):
		shot_timer -= delta
		if shot_timer <= 0.0:
			shot_timer = float(args.get("every", "4"))
			shots += 1
			var number: int = shots
			RenderingServer.frame_post_draw.connect(func() -> void:
				root.get_texture().get_image().save_png("%s/%s_%02d.png" % [args["shots"], "a" if hosting else "b%d" % net.my_index, number]), CONNECT_ONE_SHOT)
	log_timer -= delta
	if log_timer > 0.0:
		return
	log_timer = 0.25
	var foes: Dictionary = {}
	for enemy: Node in get_nodes_in_group("enemies"):
		if not enemy.health.is_dead:
			foes[str(enemy.net_id)] = [String(enemy.enemy_id), snappedf(enemy.global_position.x, 0.01),
					snappedf(enemy.global_position.z, 0.01), snappedf(enemy.health.current, 0.1)]
	var people: Dictionary = {}
	for player: Node in scene.get("players"):
		if is_instance_valid(player):
			people[str(player.slot.index)] = [snappedf(player.global_position.x, 0.01), snappedf(player.global_position.z, 0.01),
					snappedf(player.health.current, 0.1), player.is_downed(), player.is_out(),
					rs.get_gold(player.slot.index), rs.get_items(player.slot.index).size(), rs.get_upgrades(player.slot.index).size()]
	if scene.get("platform") != null and is_instance_valid(scene.platform):
		var next: Variant = scene._next
		say({"sky": [scene.index, scene.stage], "platform": snappedf(scene.platform.position.z, 0.01),
				"next": snappedf(next.position.z, 0.01) if is_instance_valid(next) else null,
				"wind": [scene.wind.phase, scene.wind.direction.x] if is_instance_valid(scene.wind) else null, "trip": scene.last_trip,
				"floors": scene.void_zone.floors.size()})
	say({"serial": net.room.serial, "scene": scene.name, "type": scene.get("room_type"), "done": scene.get("_done"),
			"challenge": scene.get("in_challenge"), "failed_run": scene.get("_failed"), "paused": paused,
			"waiting": net.room.is_waiting, "enemies": foes, "players": people, "ping": roundi(net.worst_ping() * 1000.0),
			"scenario": rs.scenario, "room": rs.room_index, "fps": Engine.get_frames_per_second(), "gone": net.host_gone})


## Lo que hay en la sala y dónde, para ver si todas las compus armaron la misma.
func layout(room: Node) -> Array:
	var result: Array = []
	for node: Node in room.find_children("*", "Node3D", true, false):
		var script: Script = node.get_script()
		if script == null or script.get_global_name() == &"" or node.is_in_group("enemies"):
			continue
		var at: Vector3 = node.global_position
		result.append("%s %.1f %.1f" % [script.get_global_name(), at.x + 0.001, at.z + 0.001])
	result.sort()
	return result
