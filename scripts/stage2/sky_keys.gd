class_name SkyKeys
extends CanvasLayer
## Teclas y datos de la prueba del Stage 2. Online, las usa el que creó la partida.
##   K: bajar a los enemigos.  V: una ráfaga ya mismo.  N: empezar de nuevo.

var game: SkyPrototype
var _label: Label


func _ready() -> void:
	layer = 41
	_label = Label.new()
	_label.position = Vector2(16, 190)
	_label.add_theme_font_size_override("font_size", 16)
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_label.add_theme_constant_override("outline_size", 6)
	add_child(_label)


func _process(_delta: float) -> void:
	var text: String = "K: ganar la pelea · V: viento (en la B) · N: de nuevo"
	if not game.last_trip.is_empty():
		text += "\nÚltimo viaje, en %s: %.1f s, peor cuadro %.0f ms" % [game.last_trip["way"], game.last_trip["seconds"],
				game.last_trip["worst_ms"]]
	_label.text = text


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or Net.is_client:
		return
	match key.physical_keycode:
		KEY_K:
			for node: Node in get_tree().get_nodes_in_group(&"enemies"):
				var info := DamageInfo.new()
				info.amount = 99999.0
				(node as Enemy).health.apply_damage(info)
		KEY_V:
			game.gust()
		KEY_N:
			if Net.online:
				Net.start_game(game.scene_file_path)
			else:
				RunState.start_run()
				get_tree().change_scene_to_file(game.scene_file_path)
