class_name RewardPicker
extends CanvasLayer
## Elegir 1 entre 2 (3 si es de lujo) (GDD: mejoras de personaje y objetos genéricos). Cada jugador elige en su
## propio panel, arriba de su panel del HUD: W/S o la cruceta para moverse, Enter/E o A/X
## para elegir. Mientras elige no se mueve. Cuando eligieron todos, emite `finished`.
## Si en esta compu juega uno solo (solo u online), va el menú grande con tarjetas (BigMenu).

signal finished

enum Kind { UPGRADE, ITEM }

const PANEL_WIDTH := 390.0
const BG := Color(0.07, 0.07, 0.09, 0.92)
const CARD_BG := Color(0.13, 0.13, 0.16, 0.95)
const GOLD := Color(1.0, 0.82, 0.3)
## Para que se distinga a simple vista (pedido del grupo): mejoras en dorado y cálidas,
## objetos en plateado y fríos, cada carta con su etiqueta.
const UPGRADE_BG := Color(0.2, 0.15, 0.08, 0.95)
const SILVER := Color(0.82, 0.87, 0.95)
const ITEM_BG := Color(0.09, 0.12, 0.17, 0.95)
## Si a alguien no le queda ninguna mejora para elegir, recibe este oro.
const NOTHING_LEFT_GOLD := 25
const BIG_CARD := Vector2(330, 408)

class Choice:
	var player: PlayerCharacter
	var options: Array = []  # [{id, name, description}]
	var selected: int = 0
	var done: bool = false
	var cards: Array[PanelContainer] = []
	var title: Label
	var box: VBoxContainer
	var reroll_hint: Label
	## Dado cargado de Yole (reliquia): un tiro gratis en esta elección.
	var free_reroll: bool = false

var kind: Kind = Kind.UPGRADE
var _choices: Array[Choice] = []
var _wait: float = 0.35
var _option_count: int = 2
## Objeto sorpresa: 0 = no; si no, la rareza mínima del único objeto que toca. Ponerlo antes de start().
var surprise_rarity: int = 0
## El menú grande, o null si van los paneles chicos.
var _menu: BigMenu


## `option_count`: cuántas opciones (2, o 3 si es de lujo).
func start(which: Kind, players: Array[PlayerCharacter], heading: String = "", option_count: int = 2) -> void:
	kind = which
	Hints.show("mejoras" if which == Kind.UPGRADE else "rarezas")
	_option_count = option_count
	layer = 35
	if BigMenu.wanted() and players.size() == 1:
		_start_big(players[0], heading)
		return
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.offset_bottom = -UiSkin.HUD_CLEARANCE
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)
	# Arriba: cartel de pergamino con el tipo y placa con la consigna (UiSkin).
	var kind_title: String = "Mejora de personaje" if kind == Kind.UPGRADE else \
			"Objeto sorpresa" if surprise_rarity > 0 else "Objeto"
	var heading_text: String = heading if heading != "" else 			("Elegí una: es solo para tu personaje" if kind == Kind.UPGRADE else "Elegí uno: suma estadísticas y se apila")
	var top := VBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.offset_top = 96.0
	top.add_theme_constant_override("separation", -6)
	add_child(top)
	var scroll := PanelContainer.new()
	scroll.add_theme_stylebox_override("panel", UiSkin.box("cartel"))
	scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	scroll.custom_minimum_size = Vector2(460, 0)
	top.add_child(scroll)
	var title_label := UiSkin.label(kind_title, 34, "title", UiSkin.INK, 0)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scroll.add_child(title_label)
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", UiSkin.box("placa"))
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	top.add_child(plate)
	var heading_label := UiSkin.label(heading_text, 20, "body", _accent(), 4)
	heading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.add_child(heading_label)
	for player: PlayerCharacter in players:
		var choice := Choice.new()
		choice.player = player
		choice.options = _options_for(player)
		choice.free_reroll = RunState.has_special(player.slot.index, &"dado_yole")
		_choices.append(choice)
		row.add_child(_build_panel(choice))
		if choice.options.is_empty():
			# No le queda nada para elegir: oro de consuelo.
			RunState.add_gold(player.slot.index, NOTHING_LEFT_GOLD)
			_finish_choice(choice, "Ya tenés todas: +%d de oro" % NOTHING_LEFT_GOLD)
		else:
			player.menu_locked = true
			player.slot.input.consume_all()
			_refresh(choice)
	_check_all_done()


func _start_big(player: PlayerCharacter, heading: String) -> void:
	var choice := Choice.new()
	choice.player = player
	choice.options = _options_for(player)
	choice.free_reroll = RunState.has_special(player.slot.index, &"dado_yole")
	_choices.append(choice)
	_menu = BigMenu.new()
	add_child(_menu)
	var is_upgrade: bool = kind == Kind.UPGRADE
	_menu.open(player.slot, "Elegí una mejora" if is_upgrade else
			"¡Objeto sorpresa!" if surprise_rarity > 0 else "Elegí un objeto", heading if heading != "" else
			("Es solo para %s" % player.data.display_name if is_upgrade else "Suma estadísticas y se apila"))
	_menu.chosen.connect(func(index: int) -> void: pick(0, index))
	if choice.options.is_empty():
		RunState.add_gold(player.slot.index, NOTHING_LEFT_GOLD)
		_finish_choice(choice, "Ya tenés todas: +%d de oro" % NOTHING_LEFT_GOLD)
		_check_all_done()
		return
	player.menu_locked = true
	player.slot.input.consume_all()
	_fill_big(choice)


func _fill_big(choice: Choice) -> void:
	var infos: Array[Dictionary] = []
	for option: Dictionary in choice.options:
		infos.append(option["big"])
	_menu.set_cards(infos, BIG_CARD)
	var hint: String = "Moverte: A / D, cruceta o mouse   ·   Elegir: Enter, E o clic (A / X)"
	if surprise_rarity > 0:
		hint = "Agarrarlo: Enter, E o clic (A / X)"
	var left: int = RunState.rerolls_left.get(choice.player.slot.index, 0)
	if choice.free_reroll:
		hint += "   ·   Q (RB): volver a tirar, gratis"
	elif left > 0:
		hint += "   ·   Q (RB): volver a tirar (te quedan %d)" % left
	_menu.set_hint(hint)


func _options_for(player: PlayerCharacter) -> Array:
	var result: Array = []
	var rng: RandomNumberGenerator = RunState.rng
	if kind == Kind.UPGRADE:
		var owned: Array = RunState.get_upgrades(player.slot.index)
		for upgrade: CharacterUpgrade in Balance.upgrades.offer(player.data.id, owned, rng, _option_count):
			var next_level: int = owned.count(upgrade.id) + 1
			var note: String = " (reemplaza al Lv %d)" % (next_level - 1) if next_level > 1 else ""
			result.append({"id": upgrade.id, "name": upgrade.title_at(next_level),
					"description": upgrade.describe(next_level) + note,
					"big": {"name": upgrade.display_name, "text": upgrade.describe(next_level),
						"tag": "MEJORA ÚNICA" if upgrade.is_unique() else "MEJORA", "color": GOLD,
						"art": CharacterGuide.art_for(player.data.id, upgrade.describe(next_level)),
						"level": next_level, "max_level": upgrade.max_level(), "footer": _owned_note(next_level)}})
	else:
		# Rareza y nivel (pedido del grupo, 2026-11-20): si ya lo tenés, se ofrece el nivel siguiente.
		var owned_items: Array = RunState.get_items(player.slot.index)
		for item: GenericItem in Balance.generic_items.offer(owned_items, rng, _option_count, surprise_rarity):
			var next_level: int = owned_items.count(item.id) + 1
			var upgrade_note: String = " (reemplaza al Lv %d)" % (next_level - 1) if next_level > 1 else ""
			result.append({"id": item.id, "name": item.title_at(next_level),
					"description": item.describe(next_level) + upgrade_note,
					"tag": "OBJETO %s" % GenericItem.RARITY_NAMES[item.rarity].to_upper(),
					"color": GenericItem.RARITY_COLORS[item.rarity],
					"big": {"name": item.display_name, "text": item.describe(next_level), "letters": item.icon_text,
						"tag": "OBJETO %s" % GenericItem.RARITY_NAMES[item.rarity].to_upper(),
						"color": GenericItem.RARITY_COLORS[item.rarity],
						"level": next_level, "max_level": item.max_level(), "footer": _owned_note(next_level)}})
	return result


static func _owned_note(next_level: int) -> String:
	return "Ya lo tenés en nivel %d: sube uno" % (next_level - 1) if next_level > 1 else ""


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	for choice: Choice in _choices:
		if choice.done or not is_instance_valid(choice.player):
			continue
		var input: PlayerInput = choice.player.slot.input
		if _menu != null:
			# Moverse y elegir los maneja el menú grande.
			if input.just_pressed(PlayerInput.Action.ULTIMATE):
				reroll(choice)
			continue
		if input.just_pressed(PlayerInput.Action.UP):
			choice.selected = wrapi(choice.selected - 1, 0, choice.options.size())
			Sound.play("ui_move", -6.0, 0.0)
			_refresh(choice)
		elif input.just_pressed(PlayerInput.Action.DOWN):
			choice.selected = wrapi(choice.selected + 1, 0, choice.options.size())
			Sound.play("ui_move", -6.0, 0.0)
			_refresh(choice)
		elif input.just_pressed(PlayerInput.Action.CONFIRM) or input.just_pressed(PlayerInput.Action.INTERACT):
			_pick(choice)
		elif input.just_pressed(PlayerInput.Action.ULTIMATE):
			reroll(choice)


## Segunda opinión (McoinIA): vuelve a tirar las opciones de este jugador.
func reroll(choice: Choice) -> void:
	var index: int = choice.player.slot.index
	if choice.done:
		return
	if choice.free_reroll:
		choice.free_reroll = false
	elif RunState.rerolls_left.get(index, 0) > 0:
		RunState.rerolls_left[index] -= 1
	else:
		return
	choice.options = _options_for(choice.player)
	choice.selected = 0
	Sound.play("ui_confirm", -4.0, 0.0)
	if _menu != null:
		_fill_big(choice)
		return
	_build_cards(choice)
	_refresh(choice)


## Elige la opción marcada (también lo usan los tests).
func pick(player_index: int, option: int) -> void:
	var choice: Choice = _choices[player_index]
	choice.selected = option
	_pick(choice)


func _pick(choice: Choice) -> void:
	if choice.done:
		return
	var option: Dictionary = choice.options[choice.selected]
	if kind == Kind.UPGRADE:
		RunState.add_upgrade(choice.player.slot.index, option["id"])
	else:
		RunState.add_item(choice.player.slot.index, option["id"])
	Sound.play("ui_confirm", 0.0, 0.0)
	_finish_choice(choice, ("Te tocó: %s" if surprise_rarity > 0 else "Elegiste: %s") % option["name"])
	_check_all_done()


func _finish_choice(choice: Choice, text: String) -> void:
	choice.done = true
	if is_instance_valid(choice.player):
		choice.player.menu_locked = false
		choice.player.slot.input.consume_all()
	if _menu != null:
		_menu.finish(choice.selected, "" if not choice.options.is_empty() else text)
		return
	choice.title.text = text
	if choice.reroll_hint != null:
		choice.reroll_hint.visible = false
	for i: int in choice.cards.size():
		choice.cards[i].modulate.a = 1.0 if i == choice.selected else 0.25


func _check_all_done() -> void:
	for choice: Choice in _choices:
		if not choice.done:
			return
	set_physics_process(false)
	var tween: Tween = create_tween()
	tween.tween_interval(0.9 if _menu == null else 0.7)
	tween.tween_callback(func() -> void: finished.emit())


func is_done() -> bool:
	for choice: Choice in _choices:
		if not choice.done:
			return false
	return true


# --- UI ---

func _build_panel(choice: Choice) -> Control:
	var color: Color = choice.player.slot.color
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	panel.add_theme_stylebox_override("panel", UiSkin.frame(color))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	choice.title = Label.new()
	choice.title.text = "%s · %s" % [choice.player.slot.label, choice.player.data.display_name]
	UiSkin.style_label(choice.title, 19, "title", color.lightened(0.3))
	choice.title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(choice.title)
	choice.box = box
	choice.reroll_hint = Label.new()
	UiSkin.style_label(choice.reroll_hint, 13, "body", UiSkin.TEXT_DIM, 3)
	box.add_child(choice.reroll_hint)
	_build_cards(choice)
	return panel


func _build_cards(choice: Choice) -> void:
	for card: PanelContainer in choice.cards:
		card.queue_free()
	choice.cards.clear()
	var left: int = RunState.rerolls_left.get(choice.player.slot.index, 0)
	choice.reroll_hint.text = "Q / RB: volver a tirar (Dado cargado: gratis)" if choice.free_reroll 			else "Q / RB: volver a tirar (Segunda opinión: quedan %d)" % left
	choice.reroll_hint.visible = (left > 0 or choice.free_reroll) and not choice.done
	for option: Dictionary in choice.options:
		var card := PanelContainer.new()
		var inner := VBoxContainer.new()
		card.add_child(inner)
		var tag := Label.new()
		tag.text = option.get("tag", "MEJORA" if kind == Kind.UPGRADE else "OBJETO")
		tag.add_theme_font_size_override("font_size", 12)
		tag.add_theme_color_override("font_color", option.get("color", _accent()).darkened(0.15))
		inner.add_child(tag)
		var name_label := Label.new()
		name_label.text = option["name"]
		UiSkin.style_label(name_label, 18, "title", option.get("color", _accent()), 4)
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		inner.add_child(name_label)
		var description := Label.new()
		description.text = option["description"]
		description.add_theme_font_size_override("font_size", 15)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.custom_minimum_size = Vector2(PANEL_WIDTH - 66.0, 0)
		inner.add_child(description)
		choice.box.add_child(card)
		choice.cards.append(card)


func _refresh(choice: Choice) -> void:
	for i: int in choice.cards.size():
		var selected: bool = i == choice.selected
		var base: Color = UPGRADE_BG if kind == Kind.UPGRADE else ITEM_BG
		var style: StyleBoxFlat = UiSkin.card(selected, choice.player.slot.color, base)
		choice.cards[i].add_theme_stylebox_override("panel", style)


func _accent() -> Color:
	return GOLD if kind == Kind.UPGRADE else SILVER
