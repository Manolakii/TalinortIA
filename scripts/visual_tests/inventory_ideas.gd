extends Node
## Tres ideas para la tabla de "Lo que juntaste" (pedido del grupo, 2026-12-31), para elegir una. La del
## juego todavía no cambió. No guarda nada.
##   1, 2 y 3 (o LB / RB) cambian de idea · flechas, WASD, stick o mouse para moverse · M mucho o poco · F10 personaje

const HUB := preload("res://scenes/hub/birig_bamba.tscn")
const BACKDROP: Shader = preload("res://assets/shaders/ui/pause_backdrop.gdshader")
const CHARACTERS: Array[StringName] = [&"tali", &"agucci", &"pipo", &"champaka", &"maestro", &"croco"]
const NAMES: Array[String] = ["Tres columnas", "Tu personaje en el medio", "Qué te da cada cosa"]
const ITEMS: Dictionary = {&"cuerno_de_gronk": 3, &"ojo_del_tuerto": 2, &"botas_gastadas": 2, &"corazon_de_gronk": 1,
	&"escama": 2, &"sanguijuela": 1, &"cuchillo_oxidado": 2, &"cara_o_cruz": 1, &"reloj_uwey": 1,
	&"fragmento_cristal": 1, &"bateria_robada": 1, &"huevo_de_gronk": 1, &"ukelele_de_cantina": 1, &"pluma_de_pajaro": 1}
const MORE_ITEMS: Dictionary = {&"guantes_de_gronk": 1, &"moneda_con_agujero": 2, &"colmillo_filoso": 1, &"galletas_reserva": 1}
const RELICS: Array[StringName] = [&"statik", &"mate_birig", &"corona_lider", &"botas_agujereadas"]
const MORE_RELICS: Array[StringName] = [&"kingslayer", &"dado_yole"]
## Qué símbolos van en cada grupo de la idea 3.
const GROUPS: Array = [["Daño", ["damage", "strike"]], ["Crítico", ["crit"]], ["Velocidad", ["speed"]],
	["Vida y defensa", ["life", "defense"]], ["Habilidades", ["ultimate", "cooldown"]], ["Oro y suerte", ["gold", "luck"]]]
const TOTALS: Dictionary = {&"damage": "de daño", &"basic_damage": "de golpe común", &"attack_speed": "de vel. de ataque",
	&"move_speed": "de movimiento", &"crit_chance": "de chance", &"crit_damage": "de daño crítico",
	&"max_health": "de vida", &"heal_per_wave": "de vida por oleada", &"lifesteal": "de robo de vida",
	&"damage_reduction": "de daño recibido", &"evasion": "de esquivar golpes", &"cooldown_reduction": "de espera",
	&"ability_damage": "de daño", &"ult_charge": "de carga de definitiva", &"gold": "de oro"}
const FLAT: Array[StringName] = [&"max_health", &"heal_per_wave"]
## Estas bajan algo: en la pantalla llevan un menos.
const LOWERS: Array[StringName] = [&"damage_reduction", &"cooldown_reduction"]

var idea: int = 0
var tiles: Array[LootTile] = []
var selected: int = 0
var hub: Node
var _much: bool = false
var _character: int = 0
var _layer: CanvasLayer
var _page: Control
var _detail: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	MetaProgress.reset_for_tests()
	Hints.save_enabled = false
	_layer = CanvasLayer.new()
	_layer.layer = 60
	add_child(_layer)
	start()


func start() -> void:
	get_tree().paused = false
	if hub != null:
		hub.free()
	PlayerManager.reset()
	PlayerManager.joining_open = true
	var slot: PlayerSlot = PlayerManager.join(true)
	slot.character = Balance.get_character(CHARACTERS[_character])
	PlayerManager.joining_open = false
	RunState.start_run(15)
	RunState.run_log.save_enabled = false
	_fill(slot)
	hub = HUB.instantiate()
	add_child(hub)
	get_tree().paused = true
	show_idea(idea)


func _fill(slot: PlayerSlot) -> void:
	var items: Dictionary = ITEMS.duplicate()
	var relics: Array[StringName] = RELICS.duplicate()
	if _much:
		items.merge(MORE_ITEMS)
		relics.append_array(MORE_RELICS)
	for id: StringName in items:
		for i: int in items[id]:
			RunState.add_item(slot.index, id)
	for id: StringName in relics:
		RunState.add_special(slot.index, id)
	var left: int = 8 if _much else 6
	for upgrade: CharacterUpgrade in Balance.upgrades.upgrades:
		if left > 0 and upgrade.character == slot.character.id and not upgrade.shop_only:
			for i: int in 1 + (left % 2 if not upgrade.is_unique() else 0):
				RunState.add_upgrade(slot.index, upgrade.id)
			left -= 1


func show_idea(index: int) -> void:
	idea = index
	if _page != null:
		_page.queue_free()
	tiles.clear()
	_page = Control.new()
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_page)
	var material := ShaderMaterial.new()
	material.shader = BACKDROP
	var back := ColorRect.new()
	back.material = material
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.add_child(back)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.015, 0.45)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.add_child(shade)
	var scroll := PanelContainer.new()
	scroll.add_theme_stylebox_override("panel", UiSkin.box("cartel"))
	scroll.add_child(_text("Lo que juntaste", 40, "title", UiSkin.INK, 0))
	_put(scroll, Rect2(710, 26, 500, 84))
	UiMotion.pop_in(scroll)
	_detail = Control.new()
	_page.add_child(_detail)
	match idea:
		0: _build_columns()
		1: _build_middle()
		2: _build_groups()
	var keys: Label = _text("Idea %d: %s   ·   1, 2 y 3 cambian de idea   ·   M: %s cosas   ·   F10: otro personaje" % [idea + 1,
			NAMES[idea], "menos" if _much else "más"], 17, "body", UiSkin.TEXT_DIM)
	_put(keys, Rect2(0, 1038, 1920, 26))
	selected = -1
	select(0, false)


# --- Idea 1: todo se lee sin moverse ---

func _build_columns() -> void:
	var items: Array[Dictionary] = RunInventory.items(0)
	var half: int = maxi(ceili(items.size() / 2.0), 7)
	_header("Objetos", items.size(), Rect2(80, 132, 860, 44))
	_rows(items.slice(0, half), 80)
	_rows(items.slice(half), 520)
	_header("Reliquias", RunInventory.relics(0).size(), Rect2(980, 132, 420, 44))
	_rows(RunInventory.relics(0), 980)
	_header("Mejoras de %s" % _nickname(), RunInventory.upgrades(0).size(), Rect2(1440, 132, 420, 44))
	_rows(RunInventory.upgrades(0), 1440)
	_detail.position = Vector2(360, 924)
	_detail.size = Vector2(1200, 100)


func _rows(entries: Array[Dictionary], x: float) -> void:
	for i: int in entries.size():
		_tile(entries[i], LootTile.Look.ROW, Rect2(x, 190 + i * 80.0, 420, 76), 54.0)


# --- Idea 2: tu personaje con lo que lleva alrededor ---

func _build_middle() -> void:
	var glow := TextureRect.new()
	var ramp := GradientTexture2D.new()
	ramp.fill = GradientTexture2D.FILL_RADIAL
	ramp.fill_from = Vector2(0.5, 0.5)
	ramp.fill_to = Vector2(0.5, 0.0)
	ramp.gradient = Gradient.new()
	ramp.gradient.set_color(0, Color(1.0, 0.72, 0.35, 0.3))
	ramp.gradient.set_color(1, Color(1.0, 0.72, 0.35, 0.0))
	glow.texture = ramp
	_put(glow, Rect2(610, 130, 700, 700))
	var stage := ActorStage.new()
	_put(stage, Rect2(660, 120, 600, 690))
	stage.frame(Vector3(0, 1.45, 5.4), Vector3(0, 1.0, 0), 27.0)
	stage.show_character(PlayerManager.slots[0].character, &"", PlayerManager.slots[0].color)
	_header("Objetos", RunInventory.items(0).size(), Rect2(70, 132, 570, 44))
	_grid(RunInventory.items(0), Vector2(70, 194), 142.0)
	var relics: Array[Dictionary] = RunInventory.relics(0)
	_header("Reliquias", relics.size(), Rect2(1290, 132, 570, 44))
	_grid(relics, Vector2(1290, 194), 142.0)
	var top: float = 194.0 + ceili(relics.size() / 4.0) * 142.0 + 24.0
	_header("Mejoras de %s" % _nickname(), RunInventory.upgrades(0).size(), Rect2(1290, top, 570, 44))
	_grid(RunInventory.upgrades(0), Vector2(1290, top + 62.0), 142.0)
	_detail.position = Vector2(660, 822)
	_detail.size = Vector2(600, 190)


func _grid(entries: Array[Dictionary], from: Vector2, step: float) -> void:
	for i: int in entries.size():
		_tile(entries[i], LootTile.Look.TILE, Rect2(from + Vector2(i % 4, i / 4) * step, Vector2(138, 138)), 78.0, 16)


# --- Idea 3: agrupado por lo que hace, con el total ---

func _build_groups() -> void:
	var entries: Array[Dictionary] = RunInventory.items(0)
	entries.append_array(RunInventory.relics(0))
	for i: int in GROUPS.size():
		var area := Rect2(70 + (i % 3) * 458.0, 130 + (i / 3) * 394.0, 442, 380)
		var card := Panel.new()
		card.add_theme_stylebox_override("panel", UiSkin.card(false, UiSkin.BRONZE_LIGHT))
		card.self_modulate.a = 0.86
		_put(card, area)
		UiMotion.pop_in(card, 0.2 + i * 0.03)
		var key: String = GROUPS[i][1][0]
		var symbol := TextureRect.new()
		symbol.texture = LootSymbols.texture(key)
		symbol.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		symbol.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		symbol.modulate = LootSymbols.COLORS[key]
		_put(symbol, Rect2(area.position + Vector2(16, 14), Vector2(38, 38)))
		var mine: Array[Dictionary] = entries.filter(func(entry: Dictionary) -> bool: return GROUPS[i][1].has(entry["symbol"]))
		var title: Label = _text(GROUPS[i][0], 27, "title", UiSkin.TEXT)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_put(title, Rect2(area.position + Vector2(66, 10), Vector2(360, 44)))
		var sums: Label = _text(_sums(mine), 21, "number", LootSymbols.COLORS[key].lightened(0.2))
		sums.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		sums.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_put(sums, Rect2(area.position + Vector2(18, 60), Vector2(410, 60)))
		for j: int in mine.size():
			_tile(mine[j], LootTile.Look.CHIP, Rect2(area.position + Vector2(12 + (j % 2) * 212, 126 + (j / 2) * 61.0), Vector2(208, 58)), 42.0, 17)
	_header("Mejoras de %s" % _nickname(), RunInventory.upgrades(0).size(), Rect2(1460, 132, 400, 44))
	var ups: Array[Dictionary] = RunInventory.upgrades(0)
	for i: int in ups.size():
		_tile(ups[i], LootTile.Look.ROW, Rect2(1460, 190 + i * 88.0, 400, 78), 56.0)
	_detail.position = Vector2(360, 924)
	_detail.size = Vector2(1200, 100)


## "+27% de daño · +5% de golpe común": lo que suman entre todas.
func _sums(entries: Array[Dictionary]) -> String:
	var totals: Dictionary = {}
	for entry: Dictionary in entries:
		for stat: StringName in entry["stats"]:
			totals[stat] = totals.get(stat, 0.0) + entry["stats"][stat]
	var parts: Array[String] = []
	for stat: StringName in totals:
		var value: float = totals[stat] * (-1.0 if stat in LOWERS else 1.0)
		var shown: String = GenericItem._num(absf(value)) if stat in FLAT else GenericItem._pct(absf(value))
		parts.append("%s%s %s" % ["-" if value < 0.0 else "+", shown, TOTALS[stat]])
	if entries.is_empty():
		return "Todavía nada"
	return "  ·  ".join(parts) if not parts.is_empty() else "Efectos especiales"


# --- Piezas compartidas ---

func _nickname() -> String:
	return PlayerManager.slots[0].character.display_name


func _put(control: Control, area: Rect2) -> void:
	control.position = area.position
	control.size = area.size
	if control.mouse_filter != Control.MOUSE_FILTER_STOP or control is not LootTile:
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(control)


func _text(text: String, font_size: int, kind: String, color: Color, outline: int = 6) -> Label:
	var label: Label = UiSkin.label(text, font_size, kind, color, outline)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _header(title: String, count: int, area: Rect2) -> void:
	var label: Label = _text(title, 28, "title", WordMenu.PICKED)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_put(label, area)
	var number: Label = _text(str(count), 26, "number", UiSkin.TEXT_DIM)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_put(number, area)
	var line := ColorRect.new()
	line.color = Color(WordMenu.PICKED_LOW, 0.55)
	_put(line, Rect2(area.position + Vector2(0, area.size.y), Vector2(area.size.x, 2)))
	line.scale.x = 0.0
	line.create_tween().tween_property(line, "scale:x", 1.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _tile(entry: Dictionary, look: LootTile.Look, area: Rect2, icon: float, name_size: int = 21) -> void:
	var tile := LootTile.new()
	tile.entry = entry
	tile.look = look
	tile.icon_side = icon
	tile.name_size = name_size
	tile.delay = 0.06 + tiles.size() * 0.016
	if entry["kind"] == &"upgrade":
		tile.art = CharacterGuide.art_for(PlayerManager.slots[0].character.id, entry["description"])
	tile.hovered.connect(func() -> void: select(tiles.find(tile)))
	_put(tile, area)
	tile.mouse_filter = Control.MOUSE_FILTER_STOP
	tiles.append(tile)


func select(index: int, sound: bool = true) -> void:
	if index == selected or index < 0 or index >= tiles.size():
		return
	selected = index
	if sound:
		Sound.play("ui_move", -8.0, 0.0)
	for i: int in tiles.size():
		tiles[i].selected = i == selected
		tiles[i].z_index = 1 if i == selected else 0
	_show_detail(tiles[selected])


func _show_detail(tile: LootTile) -> void:
	for child: Node in _detail.get_children():
		child.queue_free()
	var entry: Dictionary = tile.entry
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiSkin.card(true, tile.UPGRADE_RIM if entry["kind"] == &"upgrade" else entry["color"]))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	panel.add_child(row)
	var icon := LootTile.new()
	icon.entry = entry
	icon.art = tile.art
	icon.icon_side = 72.0
	icon.custom_minimum_size = Vector2(104, 84)
	row.add_child(icon)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 0)
	row.add_child(column)
	var title: Label = UiSkin.label(entry["name"], 26, "title", WordMenu.PICKED)
	column.add_child(title)
	var tag: String = entry["tag"]
	if entry["max_level"] > 1:
		tag += "  ·  nivel %d de %d" % [entry["level"], entry["max_level"]]
	column.add_child(UiSkin.label(tag, 17, "body", (entry["color"] as Color).lightened(0.2)))
	var text: Label = UiSkin.label(entry["description"], 21, "body")
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Sin un ancho de entrada, al partir los renglones pedía una altura enorme.
	text.custom_minimum_size.x = _detail.size.x - 160.0
	column.add_child(text)
	panel.reset_size()
	panel.size = _detail.size
	panel.modulate.a = 0.0
	panel.position.y = 10.0
	var tween: Tween = panel.create_tween().set_parallel(true)
	tween.tween_property(panel, "modulate:a", 1.0, 0.12)
	tween.tween_property(panel, "position:y", 0.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Al más cercano para ese lado, estén como estén acomodadas.
func move(direction: Vector2) -> void:
	if tiles.is_empty():
		return
	var from: Vector2 = tiles[selected].get_rect().get_center()
	var best: int = -1
	var best_cost: float = INF
	for i: int in tiles.size():
		var offset: Vector2 = tiles[i].get_rect().get_center() - from
		var ahead: float = offset.dot(direction)
		if i == selected or ahead < 8.0:
			continue
		var cost: float = ahead + absf(offset.dot(direction.orthogonal())) * 2.5
		if cost < best_cost:
			best_cost = cost
			best = i
	select(best)


func _physics_process(_delta: float) -> void:
	if PlayerManager.slots.is_empty():
		return
	var input: PlayerInput = PlayerManager.slots[0].input
	for pair: Array in [[PlayerInput.Action.LEFT, Vector2.LEFT], [PlayerInput.Action.RIGHT, Vector2.RIGHT],
			[PlayerInput.Action.UP, Vector2.UP], [PlayerInput.Action.DOWN, Vector2.DOWN]]:
		if input.just_pressed(pair[0]):
			move(pair[1])


func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventJoypadButton
	if button != null and button.pressed and button.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		show_idea(wrapi(idea + (1 if button.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1), 0, 3))
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_1: show_idea(0)
		KEY_2: show_idea(1)
		KEY_3: show_idea(2)
		KEY_M:
			_much = not _much
			start()
		KEY_F10:
			_character = (_character + 1) % CHARACTERS.size()
			start()
