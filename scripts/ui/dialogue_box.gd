class_name DialogueBox
extends CanvasLayer
## Cuadro de diálogo de un NPC de Birig Bamba (GDD: NPCs con cuadro de texto y retrato).
## Le habla al jugador que interactuó; avanza con E / X o Enter / A. Mientras tanto, ese
## jugador no se mueve.

signal finished

const LETTERS_PER_SECOND := 48.0

## Cuántas veces le habló cada personaje a cada NPC (para rotar las charlas).
static var _times_talked: Dictionary = {}

var player: PlayerCharacter
var _lines: Array = []
var _index: int = 0
var _text: Label
var _wait: float = 0.25
var _letters: float = 0.0
var _babble_wait: float = 0.0
var _hint: Label


## Busca la charla del NPC en data/texts/npcs.json según el personaje y la visita.
static func lines_for(npc_id: String, character_id: String, visit: int) -> Dictionary:
	var file := FileAccess.open("res://data/texts/npcs.json", FileAccess.READ)
	if file == null:
		return {}
	var all: Variant = JSON.parse_string(file.get_as_text())
	if not all is Dictionary or not (all as Dictionary).has(npc_id):
		return {}
	var npc: Dictionary = all[npc_id]
	var talks: Dictionary = npc.get("charlas", {})
	var options: Array = talks.get(character_id, talks.get("default", []))
	if options.is_empty():
		return {}
	# La primera charla va primero; después rotan cada vez que le hablás (pedido del grupo:
	# que haya varias y no se repita siempre la misma).
	var key: String = "%s:%s" % [npc_id, character_id]
	var times: int = _times_talked.get(key, 0)
	_times_talked[key] = times + 1
	return {"nombre": npc.get("nombre", "?"), "iniciales": npc.get("iniciales", "?"),
			"color": Color.html(npc.get("color", "#888888")),
			"lineas": options[(visit + times) % options.size()]}


func start(talker: PlayerCharacter, talk: Dictionary) -> void:
	player = talker
	layer = 36
	_lines = talk.get("lineas", [])
	player.menu_locked = true
	player.slot.input.consume_all()
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_bottom = -UiSkin.HUD_CLEARANCE
	panel.custom_minimum_size = Vector2(820, 0)
	panel.add_theme_stylebox_override("panel", UiSkin.frame(talk.get("color", Color.GRAY), "panel"))
	add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	# Retrato placeholder: círculo del color del NPC con sus iniciales, dentro del aro de bronce.
	var portrait := Control.new()
	portrait.custom_minimum_size = Vector2(112, 112)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var disc := Panel.new()
	disc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	disc.offset_left = 15.0
	disc.offset_top = 15.0
	disc.offset_right = -15.0
	disc.offset_bottom = -15.0
	var circle := StyleBoxFlat.new()
	circle.bg_color = (talk.get("color", Color.GRAY) as Color).darkened(0.25)
	circle.set_corner_radius_all(64)
	disc.add_theme_stylebox_override("panel", circle)
	portrait.add_child(disc)
	var initials := UiSkin.label(talk.get("iniciales", "?"), 32, "title", UiSkin.TEXT)
	initials.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	initials.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initials.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	portrait.add_child(initials)
	var ring := TextureRect.new()
	ring.texture = UiSkin.texture("aro_retrato")
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.add_child(ring)
	row.add_child(portrait)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	var name_label := Label.new()
	name_label.text = "%s  ·  le habla a %s" % [talk.get("nombre", "?"), player.data.display_name]
	UiSkin.style_label(name_label, 21, "title", (talk.get("color", Color.WHITE) as Color).lightened(0.35))
	column.add_child(name_label)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(660, 70)
	UiSkin.style_label(_text, 22, "body", UiSkin.TEXT, 4)
	column.add_child(_text)
	var hint := Label.new()
	hint.text = "E / X para seguir"
	_hint = hint
	UiSkin.style_label(hint, 14, "body", UiSkin.TEXT_DIM, 3)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(hint)
	_show_line()
	UiMotion.pop_in(panel)


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or not is_instance_valid(player):
		return
	var input: PlayerInput = player.slot.input
	if input.just_pressed(PlayerInput.Action.INTERACT) or input.just_pressed(PlayerInput.Action.CONFIRM):
		_wait = 0.15
		# La primera vez completa la frase que se está escribiendo.
		if is_writing():
			_letters = 9999.0
			return
		_index += 1
		if _index >= _lines.size():
			close()
		else:
			_show_line()
	elif (input.just_pressed(PlayerInput.Action.BACK) or input.just_pressed(PlayerInput.Action.PAUSE)):
		close()


func close() -> void:
	if is_instance_valid(player):
		player.menu_locked = false
		player.slot.input.consume_all()
	finished.emit()
	queue_free()


func is_writing() -> bool:
	return _text.visible_ratio < 1.0


func _show_line() -> void:
	_text.text = String(_lines[_index]) if _index < _lines.size() else ""
	_letters = 0.0
	_text.visible_ratio = 0.0 if _text.text != "" else 1.0


## La frase se escribe de a poco, con la voz inventada tipo balbuceo (GDD, Audio).
func _process(delta: float) -> void:
	if _text == null:
		return
	_hint.modulate.a = 0.0 if is_writing() else 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.005)
	if not is_writing():
		return
	_letters += delta * LETTERS_PER_SECOND
	_text.visible_ratio = minf(_letters / _text.text.length(), 1.0)
	_babble_wait -= delta
	if _babble_wait <= 0.0:
		_babble_wait = 0.1
		Sound.play("babble_%d" % randi_range(0, 4), -6.0, 0.05)
