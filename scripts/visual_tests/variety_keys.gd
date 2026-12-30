class_name VarietyKeys
extends CanvasLayer
## Teclas y lista de salas de la prueba rápida de variedad (variety_start.gd). Queda por encima de
## las escenas mientras se salta de sala en sala y de partida en partida.
##   N: pasar a la sala siguiente. Después de la última del 1-3, empieza otra partida.
##   K: bajar a los enemigos que están en la sala.

const STAGE_SCENE := "res://scenes/run/stage_run.tscn"
const RUNS_SHOWN := 3
const REPEATED := "ffb35c"

## Una lista de nombres de salas por partida, la última es la de ahora.
var runs: Array[Array] = [[]]
var _label: RichTextLabel
var _last_template: RoomTemplate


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
	(runs.back() as Array).append(run.template.template_name)
	_label.text = summary()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or _run() == null:
		return
	match key.physical_keycode:
		KEY_N:
			next_room()
		KEY_K:
			for node: Node in get_tree().get_nodes_in_group(&"enemies"):
				var info := DamageInfo.new()
				info.amount = 99999.0
				(node as Enemy).health.apply_damage(info)


func next_room() -> void:
	var run: Node = _run()
	if run == null or run._transitioning or run.in_challenge:
		return
	if run._boss_is_next() or run.room_type == RoomKind.Type.BOSS:
		runs.append([])
		RunState.start_run()
		get_tree().change_scene_to_file(STAGE_SCENE)
		return
	run.go_to(run.roll_room_type(RunState.room_rng(&"next_room")), RoomKind.Reward.ITEM)


## Las últimas partidas, por escenario. En naranja, las salas que también salieron en la anterior.
func summary() -> String:
	var text: String = "[b]Prueba de variedad[/b]\nN: sala siguiente · K: bajar enemigos\n"
	for i: int in range(maxi(runs.size() - RUNS_SHOWN, 0), runs.size()):
		text += "\n[b]Partida %d[/b]%s\n" % [i + 1, " (esta)" if i == runs.size() - 1 else ""]
		var before: Array = runs[i - 1] if i > 0 else []
		for k: int in runs[i].size():
			var room: String = runs[i][k]
			if k % 3 == 0:
				text += "1-%d: " % (k / 3 + 1)
			text += "[color=#%s]%s[/color]" % [REPEATED, room] if before.has(room) else room
			text += ", " if k % 3 < 2 and k < runs[i].size() - 1 else "\n" if k % 3 == 2 else ""
		text += "\n" if runs[i].size() % 3 != 0 else ""
	return text + "\n[color=#%s]Naranja[/color]: también salió en la partida anterior." % REPEATED


func _run() -> Node:
	return get_tree().get_first_node_in_group(&"stage_run")
