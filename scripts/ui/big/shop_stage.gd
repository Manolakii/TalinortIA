class_name ShopStage
extends CanvasLayer
## Yole en pantalla completa (2026-12-30, pedido del grupo: "como un juego épico, que abra la campera y te
## muestre la tienda que tiene adentro"). Primero te habla de cerca; después la cámara se aleja, abre el
## chaleco y la mercadería aparece cosida en el forro.
##
## Solo muestra: qué se vende, los precios y las compras los maneja ShopPanel.

signal talk_finished
signal hovered(index: int)
signal clicked(index: int)

enum Phase { TALK, OPENING, SHOP, CLOSING }

const LINING: Shader = preload("res://assets/shaders/ui/coat_lining.gdshader")
const BACKDROP: Shader = preload("res://assets/shaders/ui/stage_backdrop.gdshader")
## Todo está pensado sobre 1920×1080 y va centrado si la pantalla es más ancha.
const FRAME := Vector2(1920, 1080)
const YOLE_SIZE := Vector2(1000, 1080)
const YOLE_TALK := Vector2(130, 0)
const YOLE_SHOP := Vector2(-205, 0)
## Se gira hacia la mercadería: así la cola le queda atrás y no la tapa.
const YOLE_TURN := 0.32
const SAY_TALK := Rect2(830, 640, 930, 230)
const SAY_SHOP := Rect2(700, 40, 830, 104)
const LINING_AREA := Rect2(330, 156, 1640, 840)
const POCKETS := Rect2(652, 212, 1180, 560)
const POCKET := Vector2(380, 262)
## Con una sola fila (Yole antes del boss, 3 objetos), los bolsillos usan todo el alto.
const TALL_POCKET := Vector2(380, 430)
const GAP := 20
const BARS_TOP := 800.0
const LETTERS_PER_SECOND := 48.0

var phase: Phase = Phase.TALK
var slot: PlayerSlot
var yole: ActorStage
var _frame: Control
var _backdrop: ColorRect
var _lining: ColorRect
var _back_lining: ColorRect
var _say_box: PanelContainer
var _say_text: Label
var _say_hint: Label
var _gold: Label
var _gold_shown: float = 0.0
var _gold_flash: float = 0.0
var _scroll: ScrollContainer
var _grid: GridContainer
var _bars: HBoxContainer
var _hint: Label
var _lines: Array = []
var _line: int = 0
var _letters: float = 0.0
var _babble: float = 0.0
var _cards: Array[BigCard] = []
var _shown: String = ""
var _rows: Array[Dictionary] = []
var _selected: int = 0
var _prize: BigCard
var _prize_dim: ColorRect
var _prize_left: float = 0.0


func open(owner_slot: PlayerSlot, lines: Array) -> void:
	slot = owner_slot
	layer = 36
	add_to_group(HintBanner.WAIT_GROUP)
	_lines = lines
	_build()
	yole.show_yole()
	yole.frame(Vector3(0.12, 1.02, 2.0), Vector3(0.0, 0.97, 0.0), 30.0)
	if lines.is_empty():
		_start_shop()
	else:
		yole.yole.talk()
		_show_line()


## Mientras habla o se abre, la tienda todavía no recibe botones.
func is_shopping() -> bool:
	return phase == Phase.SHOP and _prize == null


## Botones mientras habla (o mientras muestra lo que salió de la Mystery Box).
func handle(input: PlayerInput) -> void:
	var go: bool = input.just_pressed(PlayerInput.Action.CONFIRM) or input.just_pressed(PlayerInput.Action.INTERACT)
	var back: bool = input.just_pressed(PlayerInput.Action.BACK) or input.just_pressed(PlayerInput.Action.PAUSE)
	if go or back:
		advance(back)


## Sigue la charla. La primera vez completa la frase que se está escribiendo.
func advance(skip: bool = false) -> void:
	if _prize != null:
		if _prize_left < 2.2:
			_hide_prize()
		return
	if phase != Phase.TALK:
		return
	if not skip and _say_text.visible_ratio < 1.0:
		_letters = 9999.0
		return
	_line += 1
	if skip or _line >= _lines.size():
		_start_shop()
	else:
		_show_line()


## Lo que dice Yole con la tienda abierta.
func say(text: String) -> void:
	_say_text.text = "“%s”" % text
	_letters = 0.0
	_say_text.visible_ratio = 0.0


func show_rows(rows: Array[Dictionary], selected: int, gold: int) -> void:
	_rows = rows
	_selected = selected
	if phase == Phase.TALK or phase == Phase.OPENING:
		_gold_shown = gold
		_set_gold(gold)
		return
	_set_gold(gold)
	var key: String = "|".join(rows.map(func(r: Dictionary) -> String: return "%s:%s:%s" % [r["kind"], r["id"], r["price"]]))
	if key != _shown:
		_shown = key
		_rebuild(gold)
	for i: int in _cards.size():
		_cards[i].selected = i == selected
		if rows[i]["sold"]:
			_cards[i].set_sold(true)
		elif _cards[i].footer != null and rows[i]["price"] > 0:
			_cards[i].footer.add_theme_color_override("font_color",
					UiSkin.GOLD if gold >= rows[i]["price"] else Color(0.95, 0.45, 0.38))
	if selected < _cards.size() and _cards[selected].get_parent() == _grid:
		_scroll.ensure_control_visible(_cards[selected])


## Centros de las tarjetas, para moverse con las direcciones.
func centers() -> Array[Vector2]:
	var result: Array[Vector2] = []
	for card: BigCard in _cards:
		result.append(card.get_global_rect().get_center())
	return result


func deal(index: int) -> void:
	yole.yole.deal()
	if index < _cards.size():
		_cards[index].kick()


func deny(index: int) -> void:
	yole.yole.react()
	_gold_flash = 1.0
	if index < _cards.size():
		_cards[index].deny()


## Lo que salió de la Mystery Box, bien grande.
func show_prize(info: Dictionary) -> void:
	_prize_dim = ColorRect.new()
	_prize_dim.color = Color(0, 0, 0, 0.0)
	_prize_dim.position = -Vector2(2000, 2000)
	_prize_dim.size = FRAME + Vector2(4000, 4000)
	_prize_dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			advance())
	_frame.add_child(_prize_dim)
	create_tween().tween_property(_prize_dim, "color:a", 0.62, 0.15)
	_prize = BigCard.new().setup(info, Vector2(350, 420), info.get("color", UiSkin.GOLD))
	_prize.position = Vector2(POCKETS.get_center().x - 175, 290)
	_prize.selected = true
	_prize.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_prize)
	_prize.enter(0.05)
	_prize_left = 2.8
	Sound.play("chest", -2.0, 0.0)


## Cierra el chaleco, se va y se borra solo.
func close() -> void:
	if phase == Phase.CLOSING:
		return
	phase = Phase.CLOSING
	yole.yole.idle()
	for card: BigCard in _cards:
		card.leave(false)
	Sound.play("dodge", -6.0, 0.0)
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_method(_set_open, 1.0, 0.0, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(_frame, "modulate:a", 0.0, 0.2).set_delay(0.12)
	tween.tween_property(_backdrop, "modulate:a", 0.0, 0.2).set_delay(0.12)
	tween.chain().tween_callback(queue_free)


func _process(delta: float) -> void:
	_frame.position = (get_viewport().get_visible_rect().size - FRAME) * 0.5
	_type(delta)
	if _gold != null:
		_gold_flash = move_toward(_gold_flash, 0.0, delta * 1.6)
		_gold.add_theme_color_override("font_color", UiSkin.GOLD.lerp(Color(1.0, 0.3, 0.25), _gold_flash))
	if _prize != null:
		_prize_left -= delta
		if _prize_left <= 0.0:
			_hide_prize()


## La frase se escribe de a poco, con el balbuceo.
func _type(delta: float) -> void:
	if _say_text.text == "" or _say_text.visible_ratio >= 1.0:
		_say_hint.modulate.a = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.005)
		return
	_letters += delta * LETTERS_PER_SECOND
	_say_text.visible_ratio = minf(_letters / _say_text.text.length(), 1.0)
	_say_hint.modulate.a = 0.0
	_babble -= delta
	if _babble <= 0.0:
		_babble = 0.1
		Sound.play("babble_%d" % randi_range(0, 4), -8.0, 0.06)


func _show_line() -> void:
	_letters = 0.0
	_say_text.visible_ratio = 0.0
	_say_text.text = String(_lines[_line])


func _hide_prize() -> void:
	var card: BigCard = _prize
	var dim: ColorRect = _prize_dim
	_prize = null
	card.leave(true)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween: Tween = create_tween()
	tween.tween_property(dim, "color:a", 0.0, 0.3)
	tween.tween_interval(0.35)
	tween.tween_callback(card.queue_free)
	tween.tween_callback(dim.queue_free)


# --- Abrir el chaleco ---

func _start_shop() -> void:
	phase = Phase.OPENING
	_say_hint.visible = false
	talk_finished.emit()
	yole.yole.open_coat()
	yole.frame(Vector3(0.05, 0.86, 3.0), Vector3(0.05, 0.8, 0.0), 27.0, 0.6)
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(yole.yole, "rotation:y", PI + YOLE_TURN, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(yole, "position", YOLE_SHOP, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_say_box, "position", SAY_SHOP.position, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_say_box, "size", SAY_SHOP.size, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	# El forro sale con el tirón del brazo.
	tween.tween_callback(func() -> void: Sound.play("swing_heavy", -5.0, 0.0)).set_delay(YoleSajor.COAT_PULL)
	tween.tween_method(_set_open, 0.0, 1.0, 0.5).set_delay(YoleSajor.COAT_PULL) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_enter_shop).set_delay(YoleSajor.COAT_PULL + 0.24)


func _set_open(value: float) -> void:
	for cloth: ColorRect in [_lining, _back_lining]:
		cloth.visible = value > 0.01
		(cloth.material as ShaderMaterial).set_shader_parameter("open", clampf(value, 0.0, 1.05))


func _enter_shop() -> void:
	if phase != Phase.OPENING:
		return
	phase = Phase.SHOP
	for node: Control in [_gold.get_parent(), _hint]:
		node.modulate.a = 0.0
		node.visible = true
		create_tween().tween_property(node, "modulate:a", 1.0, 0.25)
	show_rows(_rows, _selected, roundi(_gold_shown))


func _rebuild(gold: int) -> void:
	for card: BigCard in _cards:
		card.get_parent().remove_child(card)
		card.queue_free()
	_cards.clear()
	var pockets: int = 0
	var goods: int = _rows.filter(func(r: Dictionary) -> bool: return not r["kind"] in [&"box", &"reroll", &"leave"]).size()
	var one_row: bool = goods <= _grid.columns
	var pocket: Vector2 = TALL_POCKET if one_row else POCKET
	_scroll.position.y = POCKETS.position.y - 16.0 + (44.0 if one_row else 0.0)
	for i: int in _rows.size():
		var data: Dictionary = _rows[i]
		var is_bar: bool = data["kind"] in [&"box", &"reroll", &"leave"]
		var info: Dictionary = {"name": data.get("name", data["label"]), "text": data.get("short", data["desc"]), "color": data["color"],
				"tag": data.get("tag", ""), "art": data.get("art"), "letters": data.get("letters", ""),
				"level": data.get("level", 0), "max_level": data.get("max_level", 0),
				"footer": "%d de oro" % data["price"] if data["price"] > 0 else "",
				"footer_color": UiSkin.GOLD if gold >= data["price"] else Color(0.95, 0.45, 0.38)}
		var card := BigCard.new().setup(info, Vector2(POCKET.x, 116) if is_bar else pocket, slot.color,
				BigCard.Look.BAR if is_bar else (BigCard.Look.LONG_POCKET if one_row else BigCard.Look.POCKET))
		(_bars if is_bar else _grid).add_child(card)
		if data["sold"]:
			card.set_sold(false)
		card.hovered.connect(func() -> void: hovered.emit(i))
		card.clicked.connect(func() -> void: clicked.emit(i))
		card.enter((0.3 if is_bar else 0.0) + pockets * 0.055)
		pockets += 1
		_cards.append(card)


func _set_gold(gold: int) -> void:
	if _gold == null or gold == roundi(_gold_shown):
		if _gold != null:
			_gold.text = "Tu oro: %d" % gold
		return
	var tween: Tween = create_tween()
	tween.tween_method(func(value: float) -> void:
		_gold_shown = value
		_gold.text = "Tu oro: %d" % roundi(value), _gold_shown, float(gold), 0.35)


# --- Armado ---

func _build() -> void:
	_backdrop = ColorRect.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.material = _shader(BACKDROP)
	add_child(_backdrop)
	_frame = Control.new()
	_frame.size = FRAME
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	# El otro lado del chaleco, atrás y a la izquierda.
	_back_lining = _cloth(Rect2(-120, 236, 480, 700), 150.0, 0.5)
	_back_lining.pivot_offset = _back_lining.size * 0.5
	_back_lining.scale.x = -1.0
	_lining = _cloth(LINING_AREA, 250.0, 0.17)
	_scroll = ScrollContainer.new()
	_scroll.position = POCKETS.position - Vector2(16, 16)
	_scroll.size = POCKETS.size + Vector2(32, 32)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_frame.add_child(_scroll)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_PASS
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	_scroll.add_child(margin)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	_grid.add_theme_constant_override("h_separation", GAP)
	_grid.add_theme_constant_override("v_separation", GAP)
	margin.add_child(_grid)
	_bars = HBoxContainer.new()
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.add_theme_constant_override("separation", GAP)
	_bars.position = Vector2(POCKETS.position.x, BARS_TOP)
	_frame.add_child(_bars)
	yole = ActorStage.new()
	yole.size = YOLE_SIZE
	yole.position = YOLE_TALK
	_frame.add_child(yole)
	_build_say_box()
	var purse := BigMenu.plate(_frame, "placa", UiSkin.label("", 28, "number", UiSkin.GOLD, 6), 250.0)
	purse.position = Vector2(1580, 66)
	purse.visible = false
	_gold = purse.get_child(0)
	_hint = UiSkin.label("Moverte: WASD, cruceta o mouse   ·   Comprar: Enter, E o clic (A / X)   ·   Irte: Esc (B)",
			18, "body", UiSkin.TEXT_DIM, 5)
	_hint.position = Vector2(POCKETS.position.x + 120, 1010)
	_hint.visible = false
	_frame.add_child(_hint)
	_backdrop.modulate.a = 0.0
	_frame.modulate.a = 0.0
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(_backdrop, "modulate:a", 1.0, 0.25)
	tween.tween_property(_frame, "modulate:a", 1.0, 0.2)
	tween.tween_property(yole, "position", YOLE_TALK, 0.45).from(YOLE_TALK - Vector2(260, 0)) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _build_say_box() -> void:
	_say_box = PanelContainer.new()
	_say_box.add_theme_stylebox_override("panel", UiSkin.box("panel_chico"))
	_say_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_say_box.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			advance())
	_frame.add_child(_say_box)
	_say_box.position = SAY_TALK.position
	_say_box.size = SAY_TALK.size
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	_say_box.add_child(box)
	_say_text = UiSkin.label("", 27, "body", UiSkin.TEXT, 5)
	_say_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_say_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_say_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_say_text)
	_say_hint = UiSkin.label("E o Enter (A / X): seguir   ·   Esc (B): directo a la mercadería", 17, "body", UiSkin.TEXT_DIM, 4)
	_say_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(_say_hint)
	var name_plate := BigMenu.plate(_say_box, "cartel", UiSkin.label("Yole Sajor", 26, "title", UiSkin.INK, 0), 260.0)
	name_plate.top_level = false
	# Afuera del panel: el cartel con el nombre va colgado del borde de arriba.
	_say_box.remove_child(name_plate)
	var hook := Control.new()
	hook.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_say_box.add_child(hook)
	hook.add_child(name_plate)
	name_plate.position = Vector2(6, -62)


func _cloth(area: Rect2, rise: float, rise_width: float) -> ColorRect:
	var cloth := ColorRect.new()
	cloth.position = area.position
	cloth.size = area.size
	cloth.visible = false
	cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cloth.material = _shader(LINING)
	(cloth.material as ShaderMaterial).set_shader_parameter("size", area.size)
	(cloth.material as ShaderMaterial).set_shader_parameter("rise", rise)
	(cloth.material as ShaderMaterial).set_shader_parameter("rise_width", rise_width)
	_frame.add_child(cloth)
	return cloth


func _shader(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	return material
