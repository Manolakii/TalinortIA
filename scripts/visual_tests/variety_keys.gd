class_name VarietyKeys
extends CanvasLayer
## Teclas y lista de salas de la prueba rápida de variedad (variety_start.gd). Queda por encima de
## las escenas mientras se salta de sala en sala y de partida en partida.
##   N: pasar a la sala siguiente. Después de la última del 1-3, empieza otra partida.
##   1, 2, 3: ir a la primera sala de ese escenario.
##   L: la sala siguiente es de élite. U: es de aguante.
##   O: abrir las puertas ya mismo, sin pelear. Cada toque muestra otro par.
##   P: ganar la sala (sale el premio y después las puertas).
##   K: bajar a los enemigos que están en la sala.
##   C: un Chamán con cuatro cegados. B: ir al Gronk Gigante. Ahí, G le gana.

const STAGE_SCENE := "res://scenes/run/stage_run.tscn"
const RUNS_SHOWN := 3
const REPEATED := "ffb35c"

## Por partida (la última es la de ahora): escenario -> nombres de las salas que salieron.
var runs: Array[Dictionary] = [{}]
var _label: RichTextLabel
var _last_template: RoomTemplate
var _pair: int = 0


func _ready() -> void:
	layer = 90
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 210)
	panel.modulate.a = 0.92
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	_label = RichTextLabel.new()
	_label.bbcode_enabled = true
	_label.fit_content = true
	_label.custom_minimum_size = Vector2(330, 0)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("normal_font_size", 16)
	panel.add_child(_label)


func _process(_delta: float) -> void:
	var run: Node = _run()
	visible = run != null
	if run == null or run.template == _last_template or run.in_challenge or run.template == null \
			or not run.template.hand_made:
		return
	_last_template = run.template
	var rooms: Array = runs.back().get_or_add(RunState.scenario, [])
	rooms.append(run.template.template_name)
	_label.text = summary()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or _run() == null:
		return
	match key.physical_keycode:
		KEY_N:
			next_room()
		KEY_1, KEY_2, KEY_3:
			go_to_scenario(key.physical_keycode - KEY_1)
		KEY_O:
			show_doors()
		KEY_P:
			win_room()
		KEY_Y:
			show_boss_stall()
		KEY_L:
			next_room(RoomKind.Type.ELITE)
		KEY_U:
			next_room(RoomKind.Type.SURVIVAL)
		KEY_K:
			_kill_all()
		KEY_C:
			show_shaman()
		KEY_B:
			go_to_boss()
		KEY_G:
			beat_boss()


func _kill_all() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var info := DamageInfo.new()
		info.amount = 99999.0
		(node as Enemy).health.apply_damage(info)


## La pelea termina acá: no llegan más oleadas.
func _end_fight(run: Node) -> void:
	if run.director != null:
		run.director.state = CombatDirector.Phase.CLEARED
	_kill_all()


func win_room() -> void:
	var run: Node = _run()
	if run == null or run._transitioning or run._done or run.in_challenge:
		return
	_end_fight(run)
	run._room_done()


## Abre el par de puertas que sigue de la tabla y lleva a los jugadores al lado.
func show_doors() -> void:
	var run: Node = _run()
	if run == null or run._transitioning or run.in_challenge or run._boss_is_next() \
			or (run._done and not run._doors_shown):
		return
	_end_fight(run)
	run._done = true
	run._doors_shown = true
	for door: RoomDoor in run._exit_doors:
		door.queue_free()
	run._exit_doors.clear()
	var pair: Vector2i = run.config.door_pairs[_pair % run.config.door_pairs.size()]
	_pair += 1
	for side: Array in [[pair.x, -1.0], [pair.y, 1.0]]:
		run._exit_doors.append(run._add_reward_door(side[0], Vector3(run.DOOR_X * side[1], 0, run.DOOR_Z)))
	for player: PlayerCharacter in run.players:
		player.global_position = Vector3(player.slot.index * 1.5, 0, run.DOOR_Z + 4.5)
		player.reset_physics_interpolation()


## Yole al lado de la puerta del boss, con oro para comprarle. Funciona en cualquier sala.
func show_boss_stall() -> void:
	var run: Node = _run()
	if run == null or run._transitioning or run.in_challenge or is_instance_valid(run.boss_stall):
		return
	_end_fight(run)
	run._done = true
	for door: RoomDoor in run._exit_doors:
		door.queue_free()
	run._exit_doors.clear()
	run._show_boss_door()
	for player: PlayerCharacter in run.players:
		RunState.add_gold(player.slot.index, 400)
		player.global_position = run.boss_stall.global_position + Vector3(player.slot.index * 1.5 - 1.5, 0, 4.0)
		player.reset_physics_interpolation()


## Un Chamán con su tropa, enfrente de los jugadores.
func show_shaman() -> void:
	var run: Node = _run()
	if run == null or run._transitioning or run.in_challenge or run.players.is_empty():
		return
	var center: Vector3 = run.players[0].global_position
	var side: float = -1.0 if center.z > 0.0 else 1.0
	for i: int in 5:
		var id: String = "chaman_sombra" if i == 0 else "talinorteano_cegado"
		var enemy: Enemy = load("res://scenes/enemies/%s.tscn" % id).instantiate()
		var offset := Vector3(0, 0, 11.0 * side) if i == 0 else Vector3(i * 2.4 - 6.0, 0, 8.0 * side)
		enemy.position = RoomGround.nearest(run, center + offset, 0.8)
		run.add_child(enemy)


func go_to_boss() -> void:
	var run: Node = _run()
	if run == null or run._transitioning or run.in_challenge or run.room_type == RoomKind.Type.BOSS:
		return
	run.go_to(RoomKind.Type.BOSS, RoomKind.Reward.NONE)


## Llama refuerzos y derrota al Gronk Gigante, para ver el final del stage.
func beat_boss() -> void:
	var run: Node = _run()
	var boss := get_tree().get_first_node_in_group(&"boss") as GronkGigante
	if run == null or run._transitioning or boss == null or boss.health.is_dead:
		return
	boss._summon()
	await get_tree().create_timer(1.0).timeout
	if is_instance_valid(boss) and not boss.health.is_dead:
		var info := DamageInfo.new()
		info.amount = 999999.0
		boss.health.make_invulnerable(0.0)
		boss.health.apply_damage(info)


func go_to_scenario(scenario: int) -> void:
	var run: Node = _run()
	if run == null or run._transitioning or run.in_challenge:
		return
	RunState.scenario = scenario
	RunState.room_index = -1  # al cruzar suma uno: queda en la sala 1
	run.go_to(RoomKind.Type.COMBAT, RoomKind.Reward.ITEM)


## `type`: qué sala sigue (-1 = al azar, como en el juego).
func next_room(type: int = -1) -> void:
	var run: Node = _run()
	if run == null or run._transitioning or run.in_challenge:
		return
	if run._boss_is_next() or run.room_type == RoomKind.Type.BOSS:
		runs.append({})
		RunState.start_run()
		get_tree().change_scene_to_file(STAGE_SCENE)
		return
	if type < 0:
		type = run.roll_room_type(RunState.room_rng(&"next_room"))
	run.go_to(type, RoomKind.Reward.ELITE if type == RoomKind.Type.ELITE else RoomKind.Reward.ITEM)


## Las últimas partidas, por escenario. En naranja, las salas que también salieron en la anterior.
func summary() -> String:
	var text: String = "[b]Prueba de variedad[/b]\nO: ver las puertas (cada toque, otro par)\nP: ganar la sala y cobrar el premio\nY: Yole antes del boss (con 400 de oro)\nN: sala siguiente · L: élite · U: aguante\n1, 2, 3: ir a ese escenario · K: bajar enemigos\nC: un Chamán con su tropa · B: ir al boss (ahí, G: ganarle)\n"
	text += _troop()
	for i: int in range(maxi(runs.size() - RUNS_SHOWN, 0), runs.size()):
		text += "\n[b]Partida %d[/b]%s\n" % [i + 1, " (esta)" if i == runs.size() - 1 else ""]
		for scenario: int in runs[i]:
			var before: Array = runs[i - 1].get(scenario, []) if i > 0 else []
			var names: Array = runs[i][scenario].map(func(room: String) -> String:
				return "[color=#%s]%s[/color]" % [REPEATED, room] if before.has(room) else room)
			text += "1-%d: %s\n" % [scenario + 1, ", ".join(names)]
	return text + "\n[color=#%s]Naranja[/color]: también salió en la partida anterior." % REPEATED


## Los enemigos de esta sala, tanda por tanda (cantidades de 1 jugador en Normal).
func _troop() -> String:
	var run: Node = _run()
	if run == null or run.director == null:
		return ""
	var text: String = "\n[b]Enemigos de esta sala[/b]\n"
	for wave: String in run.director.waves.waves:
		var parts: PackedStringArray = []
		for entry: RoomWaves.Entry in RoomWaves.parse_wave(wave):
			var data: EnemyData = load("res://data/enemies/%s.tres" % entry.enemy_id)
			parts.append("%d %s%s" % [entry.count, data.display_name, " (1 élite)" if entry.elites > 0 else ""])
		text += "· %s\n" % ", ".join(parts)
	return text


func _run() -> Node:
	return get_tree().get_first_node_in_group(&"stage_run")
