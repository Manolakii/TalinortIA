class_name ShopPanel
extends CanvasLayer
## El Black Market de Yole Sajor para UN jugador (GDD: cada jugador ve su propio stock):
## 4 reliquias generales, la reliquia legendaria y la rara de su personaje, la Mystery Box,
## volver a tirar el stock (25, y sube 25 cada vez) e irse.
## Aparece arriba del panel de ese jugador en el HUD. W/S o cruceta para moverse,
## Enter/E o A/X para comprar, Esc/B para irse.
## Si en esta compu juega uno solo (solo u online), en vez del panel va Yole en pantalla completa (ShopStage).

signal closed
## Para que Yole acompañe en el hub: cierra el trato o se ofende.
signal bought
signal cant_afford

const PANEL_WIDTH := 390.0
const BG := Color(0.08, 0.07, 0.1, 0.95)
const GOLD := Color(1.0, 0.82, 0.3)
const BOX_COLOR := Color(0.85, 0.6, 1.0)

var player: PlayerCharacter
## Yole antes del boss (2026-12-31): 3 objetos de sala en vez de reliquias. Se marca antes de abrir.
var last_stop: bool = false
var _rows: Array[Dictionary] = []  # {kind, id, price, label, desc, color}
var _row_nodes: Array[PanelContainer] = []
var _selected: int = 0
var _gold_label: Label
var _quote: Label
var _list: VBoxContainer
var _wait: float = 0.3
## Pantalla completa, o null si van los paneles chicos.
var _stage: ShopStage


## `column` y `columns`: en qué lugar de la fila de paneles del HUD está este jugador.
## `intro`: lo que Yole dice antes de mostrar la mercadería (solo en pantalla completa).
func open(shopper: PlayerCharacter, column: int, columns: int, intro: Array = []) -> void:
	player = shopper
	if not last_stop:
		Hints.show("tienda")
	layer = 35
	player.menu_locked = true
	player.slot.input.consume_all()
	_ensure_stock()
	if BigMenu.wanted():
		_open_stage(intro)
		return
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.offset_bottom = -UiSkin.HUD_CLEARANCE
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	for i: int in columns:
		if i == column:
			row.add_child(_build_panel())
		else:
			var spacer := Control.new()
			spacer.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
			row.add_child(spacer)
	_say(_greeting())
	_refresh()


func _greeting() -> String:
	return Dialogue.line("yole_boss_saludo" if last_stop else "yole_saludo")


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or not is_instance_valid(player):
		return
	var input: PlayerInput = player.slot.input
	if _stage != null:
		_stage_input(input)
		return
	if input.just_pressed(PlayerInput.Action.UP):
		_selected = wrapi(_selected - 1, 0, _rows.size())
		Sound.play("ui_move", -6.0, 0.0)
		_refresh()
	elif input.just_pressed(PlayerInput.Action.DOWN):
		_selected = wrapi(_selected + 1, 0, _rows.size())
		Sound.play("ui_move", -6.0, 0.0)
		_refresh()
	elif input.just_pressed(PlayerInput.Action.CONFIRM) or input.just_pressed(PlayerInput.Action.INTERACT):
		choose(_selected)
	elif (input.just_pressed(PlayerInput.Action.BACK) or input.just_pressed(PlayerInput.Action.PAUSE)):
		close()


func _open_stage(intro: Array) -> void:
	_stage = ShopStage.new()
	# Hermana del panel: al irse termina de cerrarse sola.
	get_parent().add_child(_stage)
	_stage.talk_finished.connect(func() -> void: _say(_greeting()))
	_stage.hovered.connect(_point_at)
	_stage.clicked.connect(func(index: int) -> void:
		if _stage.is_shopping():
			_point_at(index)
			choose(index))
	_stage.open(player.slot, intro)
	_refresh()


func _stage_input(input: PlayerInput) -> void:
	if not _stage.is_shopping():
		_stage.handle(input)
		return
	var direction: Vector2 = BigMenu.pressed_direction(input)
	if direction != Vector2.ZERO:
		_point_at(BigMenu.next_card(_stage.centers(), _selected, direction))
	elif input.just_pressed(PlayerInput.Action.CONFIRM) or input.just_pressed(PlayerInput.Action.INTERACT):
		choose(_selected)
	elif input.just_pressed(PlayerInput.Action.BACK) or input.just_pressed(PlayerInput.Action.PAUSE):
		close()


func _point_at(index: int) -> void:
	if index == _selected:
		return
	_selected = index
	Sound.play("ui_move", -6.0, 0.0)
	_refresh()


## Elige la fila `index` (también lo usan los tests).
func choose(index: int) -> void:
	var row: Dictionary = _rows[index]
	match row["kind"]:
		&"mimic":
			RunState.mimic[player.slot.index] = String(row["id"])
			if Net.online:
				Net.players.share_loadout("mimic", String(row["id"]))
			Events.loadout_changed.emit(player.slot.index)
			Sound.play("ui_confirm", 0.0, 0.0)
			_say("¡Listo! Ahora tenés dos. Bueno, uno y medio. Bueno, dos.")
			_build_rows()
			_refresh()
		&"leave":
			close()
		&"reroll":
			_reroll()
		_:
			_buy(row)


func close() -> void:
	if is_instance_valid(player):
		player.menu_locked = false
		player.slot.input.consume_all()
		Dialogue.say("yole_boss_chau" if last_stop else "yole_chau", player.global_position + Vector3.UP * 2.6, GOLD)
	if _stage != null:
		_stage.close()
	closed.emit()
	queue_free()


# --- Stock ---

func _state() -> Dictionary:
	return _states()[player.slot.index]


func _states() -> Dictionary[int, Dictionary]:
	return RunState.boss_shop_state if last_stop else RunState.shop_state


## Stock de esta visita (se arma la primera vez que habla con Yole).
func _ensure_stock() -> void:
	var index: int = player.slot.index
	if _states().has(index) and _states()[index].get("visit", -1) == RunState.visit:
		_build_rows()
		return
	_states()[index] = {"visit": RunState.visit, "rerolls": 0}
	_roll()


func _roll() -> void:
	var state: Dictionary = _state()
	if last_stop:
		var owned: Array = RunState.get_items(player.slot.index)
		state["items"] = Balance.generic_items.offer(owned, RunState.rng, Balance.shop.boss_stall_items).map(
				func(item: GenericItem) -> Dictionary:
					return {"id": item.id, "level": GenericItemList.level_of(owned, item.id) + 1})
		state["sold"] = []
		_build_rows()
		return
	var stock: Array[SpecialItem] = Balance.shop.roll_stock(RunState.get_specials(player.slot.index),
			RunState.visit, RunState.rng)
	state["items"] = stock.map(func(item: SpecialItem) -> StringName: return item.id)
	# Dos reliquias del personaje: una rara o épica y una legendaria.
	var kit: CharacterUpgrade = Balance.upgrades.shop_upgrade_for(player.data.id,
			RunState.get_upgrades(player.slot.index), RunState.rng,
			[SpecialItem.Rarity.RARE, SpecialItem.Rarity.EPIC])
	state["kit"] = kit.id if kit != null else &""
	var yole: CharacterUpgrade = Balance.upgrades.shop_upgrade_for(player.data.id,
			RunState.get_upgrades(player.slot.index), RunState.rng, [SpecialItem.Rarity.LEGENDARY])
	state["yole"] = yole.id if yole != null else &""
	state["sold"] = []
	_build_rows()


## Tiene el Mímico y todavía no eligió qué copia (y hay algo para copiar).
func _picking_mimic() -> bool:
	var index: int = player.slot.index
	return RunState.has_special(index, &"mimico") and RunState.mimic.get(index, "") == "" \
			and not player.mimic_options().is_empty()


func reroll_price() -> int:
	return Balance.shop.reroll_base + Balance.shop.reroll_step * int(_state().get("rerolls", 0))


func _build_rows() -> void:
	var state: Dictionary = _state()
	var sold: Array = state.get("sold", [])
	_rows.clear()
	if last_stop:
		for entry: Dictionary in state.get("items", []):
			_rows.append(_item_row(Balance.generic_items.get_item(entry["id"]), entry["level"], sold))
		_add_last_rows()
		return
	# Mímico recién conseguido: primero elegís qué copia.
	if _picking_mimic():
		for option: Dictionary in player.mimic_options():
			_rows.append({"kind": &"mimic", "id": option["key"], "price": 0,
					"label": "Copiar: %s" % option["title"], "desc": option["description"],
					"name": option["title"], "tag": "EL MÍMICO COPIA",
					"color": option["color"], "sold": false})
		if not _rows.is_empty():
			_selected = mini(_selected, _rows.size() - 1)
			return
	for id: Variant in state.get("items", []):
		var item: SpecialItem = Balance.shop.get_item(id)
		if item == null:
			continue
		_rows.append({"kind": &"special", "id": item.id, "price": Balance.shop.price_of(item),
				"label": "[%s] %s" % [SpecialItem.RARITY_NAMES[item.rarity], item.display_name],
				"name": item.display_name, "tag": "RELIQUIA %s" % SpecialItem.RARITY_NAMES[item.rarity].to_upper(),
				"desc": item.describe_for(player.data.display_name), "color": SpecialItem.RARITY_COLORS[item.rarity], "sold": sold.has(item.id)})
	for key: String in ["yole", "kit"]:
		if state.get(key, &"") == &"":
			continue
		var upgrade: CharacterUpgrade = Balance.upgrades.get_upgrade(state[key])
		# Reliquias de personaje: solo le salen a ese personaje y nunca como premio.
		_rows.append({"kind": &"kit", "id": upgrade.id, "price": Balance.shop.price_for(upgrade.relic_rarity),
				"label": "[%s de %s] %s" % [SpecialItem.RARITY_NAMES[upgrade.relic_rarity],
						player.data.display_name, upgrade.display_name],
				"name": upgrade.display_name, "tag": "%s · SOLO PARA VOS" % SpecialItem.RARITY_NAMES[upgrade.relic_rarity].to_upper(),
				"art": CharacterGuide.art_for(player.data.id, upgrade.description),
				"desc": upgrade.description + ("" if BigMenu.wanted() else " (solo se consigue acá)"),
				"color": SpecialItem.RARITY_COLORS[upgrade.relic_rarity],
				"sold": sold.has(upgrade.id)})
	_rows.append({"kind": &"box", "id": &"mystery_box", "price": Balance.shop.mystery_box_price,
			"label": "Mystery Box", "desc": "Una reliquia al azar: casi siempre rara, a veces épica o legendaria... y a veces maldita",
			"short": "Una reliquia al azar, a veces maldita",
			"color": BOX_COLOR, "sold": false})
	_add_last_rows()


## Un objeto de sala, con el nivel al que quedaría.
func _item_row(item: GenericItem, level: int, sold: Array) -> Dictionary:
	var rarity: String = GenericItem.RARITY_NAMES[item.rarity]
	return {"kind": &"item", "id": item.id, "price": Balance.shop.item_price(item),
			"label": "[%s] %s" % [rarity, item.title_at(level)], "name": item.display_name,
			"tag": "OBJETO %s" % rarity.to_upper(), "letters": item.icon_text,
			"level": level, "max_level": item.max_level(),
			"desc": item.describe(level), "color": GenericItem.RARITY_COLORS[item.rarity], "sold": sold.has(item.id)}


## Volver a tirar e irse.
func _add_last_rows() -> void:
	_rows.append({"kind": &"reroll", "id": &"", "price": reroll_price(), "label": "Volver a tirar el stock",
			"desc": "Yole busca otra cosa en el fondo del puesto", "short": "Yole busca otra cosa en el forro", "color": Color(0.8, 0.8, 0.85), "sold": false})
	_rows.append({"kind": &"leave", "id": &"", "price": 0, "label": "Irse",
			"desc": "", "color": Color(0.7, 0.7, 0.75), "sold": false})
	_selected = mini(_selected, _rows.size() - 1)


func _buy(row: Dictionary) -> void:
	if row["sold"]:
		return
	var index: int = player.slot.index
	if RunState.get_gold(index) < row["price"]:
		_say(Dialogue.line("yole_sin_plata"))
		Sound.play("ui_error", 0.0, 0.0)
		cant_afford.emit()
		if _stage != null:
			_stage.deny(_rows.find(row))
		return
	Sound.play("ui_confirm", 0.0, 0.0)
	RunState.add_gold(index, -row["price"])
	bought.emit()
	if _stage != null:
		_stage.deal(_rows.find(row))
	if row["kind"] == &"box":
		open_box()
		_build_rows()
		_refresh()
		return
	if row["kind"] == &"item":
		RunState.add_item(index, row["id"])
	elif row["kind"] == &"special":
		RunState.add_special(index, row["id"])
	else:
		RunState.add_upgrade(index, row["id"])
		var bought: CharacterUpgrade = Balance.upgrades.get_upgrade(row["id"])
		if bought != null and bought.is_legendary_relic():
			Achievements.unlock("cliente_vip")
	(_state()["sold"] as Array).append(row["id"])
	_say(Dialogue.line("yole_compra"))
	_build_rows()
	_refresh()


## Mystery Box: 17,5% maldita, 75% rara, 5% épica y 2,5% legendaria (2026-12-03), sacadas de un
## mazo por jugador. Las que no son malditas pueden ser generales o de SU personaje (nunca de otro).
## Devuelve el id de lo que salió.
func open_box() -> StringName:
	var index: int = player.slot.index
	if not RunState.box_bags.has(index):
		RunState.box_bags[index] = []
	var rarity: int = Balance.shop.draw_box(RunState.box_bags[index], RunState.rng)
	var owned: Array = RunState.get_specials(index)
	# Lista sin tipo: mezcla reliquias generales con la del personaje (antes era Array[SpecialItem]
	# y la del personaje no entraba nunca).
	var options: Array = []
	options.append_array(Balance.shop.pool(rarity, owned))
	if rarity != SpecialItem.Rarity.CURSED:
		var mine: CharacterUpgrade = Balance.upgrades.shop_upgrade_for(player.data.id,
				RunState.get_upgrades(index), RunState.rng, [rarity])
		if mine != null and mine.character == player.data.id:
			options.append(mine)
	if options.is_empty():
		options.append_array(Balance.shop.pool(SpecialItem.Rarity.RARE, owned))
	if options.is_empty():
		return &""
	var prize: Resource = options[RunState.rng.randi_range(0, options.size() - 1)]
	var title: String
	var shown_rarity: int
	if prize is CharacterUpgrade:
		var upgrade := prize as CharacterUpgrade
		RunState.add_upgrade(index, upgrade.id)
		shown_rarity = upgrade.relic_rarity
		title = "[%s de %s] %s" % [SpecialItem.RARITY_NAMES[shown_rarity], player.data.display_name,
				upgrade.display_name]
	else:
		var relic := prize as SpecialItem
		RunState.add_special(index, relic.id)
		shown_rarity = relic.rarity
		title = "[%s] %s" % [SpecialItem.RARITY_NAMES[relic.rarity], relic.display_name]
	# Si justo estaba a la venta en el puesto, ya no se puede comprar de nuevo.
	(_state()["sold"] as Array).append(prize.get("id"))
	var cursed: bool = prize is SpecialItem and (prize as SpecialItem).rarity == SpecialItem.Rarity.CURSED
	_say("¡Te tocó %s! %s" % [title, "Uh... devoluciones no acepto." if cursed else "¿Viste que era buena?"])
	Events.floating_text_requested.emit(player.global_position + Vector3.UP * 2.8, title,
			SpecialItem.RARITY_COLORS[shown_rarity])
	if _stage != null:
		_stage.show_prize({"name": prize.get("display_name"), "text": prize.describe_for(player.data.display_name) if prize is SpecialItem else prize.get("description"),
				"tag": SpecialItem.RARITY_NAMES[shown_rarity].to_upper(), "color": SpecialItem.RARITY_COLORS[shown_rarity],
				"art": CharacterGuide.art_for(player.data.id, prize.get("description")) if prize is CharacterUpgrade else null})
	return prize.get("id")


func _reroll() -> void:
	var index: int = player.slot.index
	var price: int = reroll_price()
	if RunState.get_gold(index) < price:
		_say(Dialogue.line("yole_sin_plata"))
		if _stage != null:
			_stage.deny(_selected)
		return
	RunState.add_gold(index, -price)
	_state()["rerolls"] = int(_state().get("rerolls", 0)) + 1
	_roll()
	_say(Dialogue.line("yole_retira"))
	_refresh()


# --- UI ---

func _build_panel() -> Control:
	var color: Color = player.slot.color
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	panel.add_theme_stylebox_override("panel", UiSkin.frame(color))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var title := Label.new()
	title.text = "Yole Sajor · última parada" if last_stop else "Yole Sajor · mercado (negro)"
	UiSkin.style_label(title, 20, "title", GOLD)
	box.add_child(title)
	_quote = Label.new()
	_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quote.custom_minimum_size = Vector2(PANEL_WIDTH - 48.0, 0)
	UiSkin.style_label(_quote, 15, "body", UiSkin.TEXT_DIM, 3)
	box.add_child(_quote)
	_gold_label = Label.new()
	UiSkin.style_label(_gold_label, 17, "number", GOLD, 4)
	box.add_child(_gold_label)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	box.add_child(_list)
	return panel


func _refresh() -> void:
	if _stage != null:
		_stage.show_rows(_rows, _selected, RunState.get_gold(player.slot.index))
		return
	if _list == null:
		return
	_gold_label.text = "%s · tu oro: %d" % [player.slot.label, RunState.get_gold(player.slot.index)]
	for child: Node in _list.get_children():
		child.queue_free()
	_row_nodes.clear()
	for i: int in _rows.size():
		var row: Dictionary = _rows[i]
		var card := PanelContainer.new()
		var selected: bool = i == _selected
		var style: StyleBoxFlat = UiSkin.card(selected, player.slot.color)
		card.add_theme_stylebox_override("panel", style)
		var inner := VBoxContainer.new()
		card.add_child(inner)
		var top := HBoxContainer.new()
		inner.add_child(top)
		var name_label := Label.new()
		name_label.text = row["label"]
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiSkin.style_label(name_label, 16, "body", row["color"], 3)
		top.add_child(name_label)
		var price := Label.new()
		price.text = "VENDIDO" if row["sold"] else ("%d de oro" % row["price"] if row["price"] > 0 else "")
		UiSkin.style_label(price, 15, "number", Color(0.6, 0.6, 0.65) if row["sold"] else GOLD, 3)
		top.add_child(price)
		if selected and row["desc"] != "":
			var desc := Label.new()
			desc.text = row["desc"]
			desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			desc.custom_minimum_size = Vector2(PANEL_WIDTH - 66.0, 0)
			desc.add_theme_font_size_override("font_size", 14)
			inner.add_child(desc)
		card.modulate.a = 0.45 if row["sold"] else 1.0
		_list.add_child(card)
		_row_nodes.append(card)


func _say(text: String) -> void:
	if _stage != null:
		_stage.say(text)
	elif _quote != null:
		_quote.text = "\"%s\"" % text


func rows() -> Array[Dictionary]:
	return _rows
