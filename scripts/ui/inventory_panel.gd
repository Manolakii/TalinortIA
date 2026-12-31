class_name InventoryPanel
extends CanvasLayer
## Lo que juntaste en la partida (pedido del grupo; esta versión, la que eligieron de tres ideas el
## 2026-12-31): tu personaje en el medio, los objetos a la izquierda, las reliquias y las mejoras a la
## derecha, y abajo qué hace lo marcado. Misma estética que la pausa.
## Se abre con Tab (teclado) o Back / Select (joystick) y pausa a todos. Se recorre con el stick, la
## cruceta, WASD o el mouse. Se cierra con Tab / Back, B / Esc o Start.

signal closed

const BACKDROP: Shader = preload("res://assets/shaders/ui/pause_backdrop.gdshader")
const LEFT_X := 70.0
const RIGHT_X := 1290.0
const SIDE_WIDTH := 570.0
const TOP := 132.0
## Hasta dónde pueden bajar los costados.
const BOTTOM := 1000.0
const HEADER := 62.0
const SECTION_GAP := 20.0
## De más cómodo a más apretado: columnas, alto de la fila, lado del ícono y tamaño de la letra.
const FITS: Array = [[4, 142.0, 78.0, 16], [5, 118.0, 55.0, 15], [6, 104.0, 47.0, 13]]
## La tarjeta de abajo crece hacia arriba si el texto es largo.
const DETAIL_WIDTH := 600.0
const DETAIL_BOTTOM := 1012.0
const DETAIL_MIN := 150.0
const DETAIL_TEXT := 440.0

var slot: PlayerSlot
var tiles: Array[LootTile] = []
var selected: int = -1
var _root: Control
var _stage: ActorStage
var _detail: PanelContainer
var _detail_icon: LootTile
var _detail_title: Label
var _detail_tag: Label
var _detail_text: Label
var _detail_tween: Tween
var _wait: float = 0.15
var _closing: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 45


func open(owner_slot: PlayerSlot) -> void:
	slot = owner_slot
	slot.input.consume_all()
	_build()
	if tiles.is_empty():
		_show_empty()
	else:
		_select(0, false)
	Sound.play("ui_confirm", -8.0, 0.0)


func close() -> void:
	if _closing:
		return
	_closing = true
	slot.input.consume_all()
	closed.emit()
	var tween: Tween = create_tween()
	tween.tween_property(_root, "modulate:a", 0.0, 0.12)
	tween.tween_callback(queue_free)


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or slot == null or _closing:
		return
	var input: PlayerInput = slot.input
	if input.just_pressed(PlayerInput.Action.INVENTORY) or input.just_pressed(PlayerInput.Action.BACK) \
			or input.just_pressed(PlayerInput.Action.PAUSE):
		close()
	elif input.just_pressed(PlayerInput.Action.LEFT):
		_move_horizontal(-1)
	elif input.just_pressed(PlayerInput.Action.RIGHT):
		_move_horizontal(1)
	elif input.just_pressed(PlayerInput.Action.UP):
		_move_vertical(-1)
	elif input.just_pressed(PlayerInput.Action.DOWN):
		_move_vertical(1)


# --- Moverse ---

func _move_horizontal(step: int) -> void:
	_select(_next(Vector2(step, 0)))


func _move_vertical(step: int) -> void:
	_select(_next(Vector2(0, step)))


## La más cercana para ese lado. En el borde, da la vuelta: la más lejana del otro lado.
func _next(direction: Vector2) -> int:
	if tiles.is_empty():
		return -1
	var from: Vector2 = tiles[selected].get_rect().get_center()
	var best: int = -1
	var best_cost: float = INF
	var around: int = -1
	var around_cost: float = INF
	for i: int in tiles.size():
		var offset: Vector2 = tiles[i].get_rect().get_center() - from
		var ahead: float = offset.dot(direction)
		var aside: float = absf(offset.dot(direction.orthogonal())) * 2.5
		if ahead > 8.0 and ahead + aside < best_cost:
			best_cost = ahead + aside
			best = i
		elif ahead < -8.0 and ahead + aside * 4.0 < around_cost:
			around_cost = ahead + aside * 4.0
			around = i
	return best if best >= 0 else around


func _select(index: int, sound: bool = true) -> void:
	if index == selected or index < 0 or index >= tiles.size():
		return
	selected = index
	if sound:
		Sound.play("ui_move", -8.0, 0.0)
	for i: int in tiles.size():
		tiles[i].selected = i == selected
		tiles[i].z_index = 1 if i == selected else 0
	_show_detail(tiles[selected])


# --- La tarjeta de abajo ---

func _show_detail(tile: LootTile) -> void:
	var entry: Dictionary = tile.entry
	_detail_icon.entry = entry
	_detail_icon.art = tile.art
	var color: Color = LootTile.UPGRADE_RIM if entry["kind"] == &"upgrade" else entry["color"]
	var tag: String = entry["tag"]
	if entry["max_level"] > 1:
		tag += "  ·  nivel %d de %d" % [entry["level"], entry["max_level"]]
	_fill_detail(entry["name"], tag, entry["description"], color)


func _show_empty() -> void:
	_detail_icon.visible = false
	for label: Label in [_detail_title, _detail_text]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fill_detail("Todavía no juntaste nada", "", "Elegí objetos en las salas, comprale reliquias a Yole y subí de nivel tus habilidades.",
			UiSkin.BRONZE_LIGHT)


func _fill_detail(title: String, tag: String, text: String, color: Color) -> void:
	_detail.add_theme_stylebox_override("panel", UiSkin.card(true, color))
	_detail_title.text = title
	_detail_tag.text = tag
	_detail_tag.visible = tag != ""
	_detail_tag.add_theme_color_override("font_color", color.lightened(0.2))
	_detail_text.text = text
	# Los textos largos (los hay de más de 400 letras), con letra un poco más chica.
	var font_size: int = 21 if text.length() < 170 else 18
	_detail_text.add_theme_font_size_override("font_size", font_size)
	var lines: float = UiSkin.font("body").get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, DETAIL_TEXT, font_size).y
	var height: float = maxf(lines + 92.0, DETAIL_MIN)
	_detail.size = Vector2(DETAIL_WIDTH, height)
	var at: float = DETAIL_BOTTOM - height
	if _detail_tween != null:
		_detail_tween.kill()
	_detail.position = Vector2(660, at + 10.0)
	_detail.modulate.a = 0.25
	_detail_tween = create_tween().set_parallel(true)
	_detail_tween.tween_property(_detail, "modulate:a", 1.0, 0.12)
	_detail_tween.tween_property(_detail, "position:y", at, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- Armado ---

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var material := ShaderMaterial.new()
	material.shader = BACKDROP
	material.set_shader_parameter("amount", 0.0)
	var back := ColorRect.new()
	back.material = material
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.015, 0.0)
	for rect: ColorRect in [back, shade]:
		rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(rect)
	var fade: Tween = create_tween().set_parallel(true)
	fade.tween_property(material, "shader_parameter/amount", 1.0, 0.18)
	fade.tween_property(shade, "color:a", 0.45, 0.18)

	var scroll := PanelContainer.new()
	scroll.add_theme_stylebox_override("panel", UiSkin.box("cartel"))
	scroll.add_child(_text("Lo que juntaste", 40, "title", UiSkin.INK, 0))
	_put(scroll, Rect2(710, 20, 500, 84))
	UiMotion.pop_in(scroll)
	_build_character()

	var items: Array[Dictionary] = RunInventory.items(slot.index)
	var relics: Array[Dictionary] = RunInventory.relics(slot.index)
	var upgrades: Array[Dictionary] = RunInventory.upgrades(slot.index)
	_section("Objetos", items, LEFT_X, TOP, fit_for([items.size()]))
	var fit: Array = fit_for([relics.size(), upgrades.size()])
	var below: float = _section("Reliquias", relics, RIGHT_X, TOP, fit)
	_section("Mejoras de %s" % slot.character.display_name, upgrades, RIGHT_X, below + SECTION_GAP, fit)
	_build_detail()
	_put(_text("Tab o Esc para cerrar  ·  WASD o el mouse para mirar cada cosa" if slot.is_keyboard
			else "Back o B para cerrar  ·  Stick o cruceta para mirar cada cosa", 17, "body", UiSkin.TEXT_DIM, 4),
			Rect2(0, 1032, 1920, 26))


## La medida más cómoda con la que entran estas secciones, una abajo de la otra.
static func fit_for(counts: Array) -> Array:
	for fit: Array in FITS:
		var height: float = SECTION_GAP * (counts.size() - 1)
		for count: int in counts:
			height += HEADER + maxi(ceili(count / float(fit[0])), 1) * fit[1]
		if TOP + height <= BOTTOM:
			return fit
	return FITS[-1]


func _build_character() -> void:
	var ramp := GradientTexture2D.new()
	ramp.fill = GradientTexture2D.FILL_RADIAL
	ramp.fill_from = Vector2(0.5, 0.5)
	ramp.fill_to = Vector2(0.5, 0.0)
	ramp.gradient = Gradient.new()
	ramp.gradient.set_color(0, Color(1.0, 0.72, 0.35, 0.3))
	ramp.gradient.set_color(1, Color(1.0, 0.72, 0.35, 0.0))
	var glow := TextureRect.new()
	glow.texture = ramp
	_put(glow, Rect2(610, 130, 700, 700))
	_stage = ActorStage.new()
	_put(_stage, Rect2(660, 140, 600, 690))
	_stage.frame(Vector3(0, 1.45, 5.4), Vector3(0, 1.0, 0), 27.0)
	_stage.show_character(slot.character, &"", slot.color)
	UiMotion.pop_in(_stage)
	_put(_text("%s  ·  Oro: %d" % [slot.label, RunState.get_gold(slot.index)], 22, "number", UiSkin.GOLD),
			Rect2(660, 108, 600, 30))


## Título, cantidad y las cosas. Devuelve hasta dónde llegó.
func _section(title: String, entries: Array[Dictionary], x: float, top: float, fit: Array) -> float:
	var area := Rect2(x, top, SIDE_WIDTH, 44)
	var label: Label = _text(title, 28, "title", WordMenu.PICKED)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_put(label, area)
	var number: Label = _text(str(entries.size()), 26, "number", UiSkin.TEXT_DIM)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_put(number, area)
	var line := ColorRect.new()
	line.color = Color(WordMenu.PICKED_LOW, 0.55)
	_put(line, Rect2(x, area.end.y, SIDE_WIDTH, 2))
	line.scale.x = 0.0
	line.create_tween().tween_property(line, "scale:x", 1.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var step := Vector2(SIDE_WIDTH / fit[0], fit[1])
	if entries.is_empty():
		_put(_text("Todavía nada", 19, "body", UiSkin.TEXT_DIM), Rect2(x, top + HEADER, SIDE_WIDTH, step.y * 0.5))
	for i: int in entries.size():
		var tile := LootTile.new()
		tile.entry = entries[i]
		tile.look = LootTile.Look.TILE
		tile.icon_side = fit[2]
		tile.name_size = fit[3]
		tile.delay = 0.05 + minf(tiles.size() * 0.014, 0.45)
		if entries[i]["kind"] == &"upgrade":
			tile.art = CharacterGuide.art_for(slot.character.id, entries[i]["description"])
		tile.hovered.connect(_select.bind(tiles.size()))
		tile.position = Vector2(x, top + HEADER) + Vector2(i % int(fit[0]), i / int(fit[0])) * step
		tile.size = step - Vector2(4, 4)
		_root.add_child(tile)
		tiles.append(tile)
	return top + HEADER + maxi(ceili(entries.size() / float(fit[0])), 1) * step.y


func _build_detail() -> void:
	_detail = PanelContainer.new()
	_put(_detail, Rect2(660, DETAIL_BOTTOM - DETAIL_MIN, DETAIL_WIDTH, DETAIL_MIN))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_detail.add_child(row)
	_detail_icon = LootTile.new()
	_detail_icon.icon_side = 72.0
	_detail_icon.custom_minimum_size = Vector2(104, 84)
	row.add_child(_detail_icon)
	_detail_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 0)
	row.add_child(column)
	_detail_title = UiSkin.label("", 26, "title", WordMenu.PICKED)
	_detail_tag = UiSkin.label("", 17, "body")
	_detail_text = UiSkin.label("", 21, "body")
	_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Sin un ancho de entrada, al partir los renglones pide una altura enorme.
	_detail_text.custom_minimum_size.x = DETAIL_TEXT
	for label: Label in [_detail_title, _detail_tag, _detail_text]:
		column.add_child(label)
	for control: Control in [row, column]:
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _put(control: Control, area: Rect2) -> void:
	control.position = area.position
	control.size = area.size
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(control)


func _text(text: String, font_size: int, kind: String, color: Color, outline: int = 6) -> Label:
	var label: Label = UiSkin.label(text, font_size, kind, color, outline)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label
