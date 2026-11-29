extends CanvasLayer
## HUD de la partida (GDD, Interfaz): un panel por jugador abajo, el estado de la sala
## arriba, nombres sobre los personajes al empezar y al revivir, y barritas de vida.
##
## Panel: retrato, nombre y oro; vida; barra propia del personaje (Furia, Hambre, arma,
## Relevo); habilidades con el cooldown encima del ícono. Si un personaje pasa por detrás,
## el panel se vuelve semitransparente.
##
## Piel (2026-11-29, docs/UI_ESTILO.md): marco de bronce grabado (UiSkin) teñido con el metal de
## cada personaje (HudThemes), aro de bronce en el retrato con una gema del color del jugador, y
## arriba el cartel de pergamino con la placa de pizarra. Lo que muestra cada panel sale del kit
## del personaje (habilidades, barra propia, chips) y del arte del grupo (retrato e íconos).

const NAME_TIME := 2.5
## Máscara redonda para los retratos.
const CIRCLE_SHADER: Shader = preload("res://assets/shaders/circle_mask.gdshader")
const PANEL_WIDTH := 450.0
const PORTRAIT_SIZE := 112.0
const SLOT_SIZE := 58.0

## Hueco de habilidad: ícono (o nombre) dentro de un marco de bronce, con el cooldown que baja
## como sombra y el número encima.
class AbilitySlot:
	extends Control
	var slot_name: String = ""
	var ratio: float = 0.0
	var text: String = ""
	var accent: Color = Color.WHITE
	var icon: Texture2D
	## La definitiva brilla cuando está lista.
	var glow: bool = false
	var _frame: StyleBox = UiSkin.box("slot")

	func _init() -> void:
		custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE + 17.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		if glow and ratio <= 0.0:
			queue_redraw()

	func _draw() -> void:
		var side: float = size.x
		var box := Rect2(Vector2.ZERO, Vector2(side, side))
		var inner: Rect2 = box.grow(-5.0)
		var ready: bool = ratio <= 0.0
		if glow and ready:
			var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
			draw_rect(box.grow(3.0 + 2.0 * pulse), Color(accent, 0.35 + 0.25 * pulse))
		draw_rect(inner, Color(0.03, 0.025, 0.02))
		var number_font: Font = UiSkin.font("number")
		if icon != null:
			draw_texture_rect(icon, inner, false, Color.WHITE if ready else Color(0.5, 0.5, 0.52))
		else:
			# Sin arte todavía: la inicial grabada, del color del jugador.
			draw_rect(inner, Color(accent, 0.18 if ready else 0.06))
			if text == "":
				draw_string(UiSkin.font("title"), Vector2(inner.position.x, inner.get_center().y + 11.0), slot_name.left(1),
						HORIZONTAL_ALIGNMENT_CENTER, inner.size.x, 30, Color(accent.lightened(0.4), 0.85 if ready else 0.35))
		if not ready:
			draw_rect(Rect2(inner.position, Vector2(inner.size.x, inner.size.y * ratio)), Color(0, 0, 0, 0.6))
		draw_style_box(_frame, box)
		if text != "":
			var y: float = side * 0.5 + 9.0
			draw_string_outline(number_font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, side, 24, 7,
					Color(0, 0, 0, 0.95))
			draw_string(number_font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, side, 24, Color.WHITE)
		var font: Font = UiSkin.font("body")
		draw_string_outline(font, Vector2(-10, side + 14), slot_name, HORIZONTAL_ALIGNMENT_CENTER, side + 20, 13, 4,
				Color(0, 0, 0, 0.9))
		draw_string(font, Vector2(-10, side + 14), slot_name, HORIZONTAL_ALIGNMENT_CENTER, side + 20, 13,
				UiSkin.TEXT if ready else UiSkin.TEXT_DIM)


## Barra con texto (vida, Furia, Hambre...) dentro de un riel de bronce. `marks` son rayitas
## (por ejemplo, el fin de la Lucidez). La vida deja un rastro claro al bajar.
class Bar:
	extends Control
	var value: float = 1.0
	var color: Color = Color.WHITE
	var label: String = ""
	var pulse: bool = false
	var marks: Array = []
	## Escudo (0 a 1 de la barra), se dibuja celeste arriba de la vida.
	var shield: float = 0.0
	var trough: Color = Color(0.05, 0.04, 0.04)
	var trail: bool = false
	var _trail_value: float = 1.0
	var _frame: StyleBox = UiSkin.box("barra")

	func _init() -> void:
		custom_minimum_size = Vector2(0, 22)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		var target: float = clampf(value, 0.0, 1.0)
		_trail_value = target if target > _trail_value else move_toward(_trail_value, target, delta * 0.6)
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var inner: Rect2 = r.grow_individual(-4.0, -4.0, -4.0, -4.0)
		draw_rect(inner, trough)
		var fill_color: Color = color
		if pulse:
			fill_color = color.lightened(0.25 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)))
		var v: float = clampf(value, 0.0, 1.0)
		if trail and _trail_value > v:
			draw_rect(Rect2(inner.position, Vector2(inner.size.x * _trail_value, inner.size.y)), Color(1, 0.9, 0.75, 0.55))
		var fill := Rect2(inner.position, Vector2(inner.size.x * v, inner.size.y))
		draw_rect(fill, fill_color.darkened(0.15))
		# Brillo arriba, sombra abajo: que parezca líquido en un tubo.
		draw_rect(Rect2(fill.position, Vector2(fill.size.x, fill.size.y * 0.42)), fill_color.lightened(0.18))
		draw_rect(Rect2(fill.position + Vector2(0, fill.size.y * 0.8), Vector2(fill.size.x, fill.size.y * 0.2)),
				fill_color.darkened(0.4))
		if shield > 0.0:
			var w: float = inner.size.x * clampf(shield, 0.0, 1.0)
			draw_rect(Rect2(inner.position, Vector2(w, inner.size.y * 0.4)), Color(0.72, 0.88, 1.0, 0.95))
			draw_rect(Rect2(inner.position, Vector2(w, inner.size.y)), Color(0.72, 0.88, 1.0), false, 2.0)
		for mark: float in marks:
			var x: float = inner.position.x + inner.size.x * mark
			draw_line(Vector2(x, inner.position.y), Vector2(x, inner.end.y), Color(1, 1, 1, 0.75), 2.0)
		draw_style_box(_frame, r)
		var font: Font = UiSkin.font("number")
		var font_size: int = 14 if size.y >= 22.0 else 12
		var baseline: float = size.y * 0.5 + font_size * 0.36
		draw_string_outline(font, Vector2(10, baseline), label, HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, font_size, 4,
				Color(0, 0, 0, 0.85))
		draw_string(font, Vector2(10, baseline), label, HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, font_size, Color.WHITE)


## Moneda de oro dibujada (dorado = oro, colores reservados).
class Coin:
	extends Control

	func _init() -> void:
		custom_minimum_size = Vector2(18, 18)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.45
		draw_circle(c + Vector2(1, 1.5), r, Color(0, 0, 0, 0.6))
		draw_circle(c, r, Color(0.78, 0.55, 0.12))
		draw_circle(c, r * 0.78, UiSkin.GOLD)
		draw_circle(c, r * 0.5, Color(0.9, 0.66, 0.15))
		draw_circle(c + Vector2(-r * 0.35, -r * 0.35), r * 0.22, Color(1, 0.97, 0.8, 0.9))


class PlayerPanel:
	var player: PlayerCharacter
	var root: PanelContainer
	var name_label: Label
	var gold_label: Label
	var crown_label: Label
	var health: Bar
	var special: Bar
	var chips: HBoxContainer
	var slots: Array = []
	var status_label: Label
	## Estado del arte del grupo (HudThemes: "tali", "tali_furia"...); "" si no tiene.
	var theme_state: String = ""
	var portrait: TextureRect
	var initials: Label
	var ring_glow: Panel
	var basic_slot: AbilitySlot


var _panels: Array[PlayerPanel] = []
var _row: HBoxContainer
var _title_label: Label
var _sub_label: Label
var _toast_box: VBoxContainer


func _ready() -> void:
	layer = 30
	_row = HBoxContainer.new()
	_row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_row.offset_bottom = -6.0
	_row.add_theme_constant_override("separation", 8)
	add_child(_row)
	_build_title()
	Events.hit_landed.connect(_on_hit_landed)
	Events.achievement_unlocked.connect(_show_achievement)
	Events.player_revived.connect(func(p: Node3D) -> void: _show_name(p as PlayerCharacter))


## Arriba al centro: cartel de pergamino con el lugar y placa de pizarra con el resto.
func _build_title() -> void:
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.offset_top = 6.0
	column.add_theme_constant_override("separation", -6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var scroll := PanelContainer.new()
	scroll.add_theme_stylebox_override("panel", UiSkin.box("cartel"))
	scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	scroll.custom_minimum_size = Vector2(420, 0)
	column.add_child(scroll)
	_title_label = UiSkin.label("", 24, "title", UiSkin.INK, 0)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scroll.add_child(_title_label)
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", UiSkin.box("placa"))
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(plate)
	_sub_label = UiSkin.label("", 16, "body", UiSkin.TEXT, 4)
	_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.add_child(_sub_label)


func _process(_delta: float) -> void:
	_sync_panels()
	for panel: PlayerPanel in _panels:
		if is_instance_valid(panel.player):
			_update_panel(panel)
	_update_room_label()


func _sync_panels() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerCharacter
		if player == null or player.kit == null:
			continue
		var known: bool = false
		for panel: PlayerPanel in _panels:
			if panel.player == player:
				known = true
		if not known:
			_panels.append(_make_panel(player))
			_show_name(player)


# --- Panel ---

func _make_panel(player: PlayerCharacter) -> PlayerPanel:
	var panel := PlayerPanel.new()
	panel.player = player
	var color: Color = player.slot.color
	panel.root = PanelContainer.new()
	panel.root.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	panel.root.add_theme_stylebox_override("panel", UiSkin.box("panel"))
	_row.add_child(panel.root)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	panel.root.add_child(hbox)
	hbox.add_child(_make_portrait(panel, player))

	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 3)
	hbox.add_child(column)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 4)
	var tag := UiSkin.label("%s " % player.slot.label, 16, "title", color.lightened(0.3))
	top.add_child(tag)
	panel.name_label = UiSkin.label(player.data.display_name, 15, "title", UiSkin.TEXT)
	panel.name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.name_label.clip_text = true
	panel.name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(panel.name_label)
	# Corona del Líder Supremo (reportado por el grupo: no se sabía qué hacía): se ve mientras
	# esté sin usar, para saber que te va a levantar una vez.
	panel.crown_label = UiSkin.label("Corona ", 13, "body", UiSkin.GOLD, 4)
	panel.crown_label.tooltip_text = "Si caés, te levantás solo con el 40% de la vida (una vez)"
	panel.crown_label.visible = false
	top.add_child(panel.crown_label)
	var coin := Coin.new()
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(coin)
	panel.gold_label = UiSkin.label("", 17, "number", UiSkin.GOLD)
	top.add_child(panel.gold_label)
	column.add_child(top)

	panel.health = Bar.new()
	panel.health.custom_minimum_size = Vector2(0, 24)
	panel.health.color = color.lightened(0.1)
	panel.health.trail = true
	column.add_child(panel.health)

	panel.chips = HBoxContainer.new()
	panel.chips.add_theme_constant_override("separation", 4)
	column.add_child(panel.chips)
	for chip_name: String in player.kit.hud_chips():
		var chip := UiSkin.label(chip_name, 12, "body", UiSkin.TEXT_DIM, 3)
		var chip_style := StyleBoxFlat.new()
		chip_style.set_corner_radius_all(4)
		chip_style.set_border_width_all(1)
		chip_style.border_color = Color(0.55, 0.38, 0.2)
		chip_style.set_content_margin_all(2)
		chip_style.content_margin_left = 8
		chip_style.content_margin_right = 8
		chip.add_theme_stylebox_override("normal", chip_style)
		panel.chips.add_child(chip)
	panel.chips.visible = panel.chips.get_child_count() > 0

	panel.special = Bar.new()
	panel.special.custom_minimum_size = Vector2(0, 20)
	column.add_child(panel.special)

	var slots_row := HBoxContainer.new()
	slots_row.add_theme_constant_override("separation", 10)
	column.add_child(slots_row)
	panel.theme_state = HudThemes.state_for(player)
	if panel.theme_state != "":
		# El golpe común solo tiene ícono en los paneles con arte.
		panel.basic_slot = AbilitySlot.new()
		slots_row.add_child(panel.basic_slot)
	for i: int in 3:
		var slot := AbilitySlot.new()
		slot.glow = i == 2
		slot.accent = color
		slots_row.add_child(slot)
		panel.slots.append(slot)

	panel.status_label = UiSkin.label("", 28, "title", Color.WHITE, 8)
	panel.status_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.status_label.visible = false
	panel.root.add_child(panel.status_label)
	_apply_theme(panel, panel.theme_state)
	return panel


## Retrato redondo: la imagen del grupo (o las iniciales), el aro de bronce encima, un brillo
## del color del personaje y abajo la gema del color del jugador.
func _make_portrait(panel: PlayerPanel, player: PlayerCharacter) -> Control:
	var color: Color = player.slot.color
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.ring_glow = Panel.new()
	panel.ring_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.ring_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(panel.ring_glow)
	var disc := Panel.new()
	disc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_inset(disc, 15.0)
	var disc_style := StyleBoxFlat.new()
	disc_style.bg_color = color.darkened(0.55)
	disc_style.set_corner_radius_all(64)
	disc.add_theme_stylebox_override("panel", disc_style)
	holder.add_child(disc)
	panel.initials = UiSkin.label(player.data.initials if player.data.initials != "" else player.data.display_name.left(1),
			30, "title", color.lightened(0.45))
	panel.initials.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.initials.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.initials.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	holder.add_child(panel.initials)
	panel.portrait = TextureRect.new()
	panel.portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_inset(panel.portrait, 15.0)
	panel.portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	panel.portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var mask := ShaderMaterial.new()
	mask.shader = CIRCLE_SHADER
	panel.portrait.material = mask
	holder.add_child(panel.portrait)
	var ring := TextureRect.new()
	ring.texture = UiSkin.texture("aro_retrato")
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	holder.add_child(ring)
	var gem := TextureRect.new()
	gem.texture = UiSkin.texture("gema")
	gem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gem.size = Vector2(24, 24)
	gem.position = Vector2(PORTRAIT_SIZE * 0.5 - 12.0, PORTRAIT_SIZE - 26.0)
	gem.modulate = color.lightened(0.15)
	holder.add_child(gem)
	return holder


func _inset(control: Control, amount: float) -> void:
	control.offset_left = amount
	control.offset_top = amount
	control.offset_right = -amount
	control.offset_bottom = -amount


## Pone el arte y los colores del personaje (también al cambiar, como Tali en Furia): el metal
## del marco toma el tono de su diseño, el brillo del aro su color y los íconos sus habilidades.
## Sin arte, bronce de siempre con las iniciales.
func _apply_theme(panel: PlayerPanel, state: String) -> void:
	panel.theme_state = state
	var has_art: bool = state != ""
	var theme: Dictionary = HudThemes.THEMES[state] if has_art else {}
	var metal: Color = Color.WHITE
	var glow: Color = Color(0, 0, 0, 0)
	if has_art:
		metal = Color.WHITE.lerp((theme["border"] as Color).lightened(0.35), 0.45)
		glow = theme["glow"]
	# Si el personaje tiene marco propio (bocetos), va sin teñir.
	var piece: String = UiSkin.piece_for("panel", String(panel.player.data.id))
	panel.root.add_theme_stylebox_override("panel", UiSkin.box(piece, metal if piece == "panel" else Color.WHITE))
	panel.name_label.add_theme_color_override("font_color", theme.get("title", UiSkin.TEXT))
	var trough: Color = theme.get("trough", Color(0.05, 0.04, 0.04))
	panel.health.trough = trough
	panel.special.trough = trough
	panel.portrait.texture = HudThemes.portrait(state) if has_art else null
	panel.portrait.visible = panel.portrait.texture != null
	panel.initials.visible = not panel.portrait.visible
	var glow_style := StyleBoxFlat.new()
	glow_style.bg_color = Color(0, 0, 0, 0)
	glow_style.set_corner_radius_all(64)
	glow_style.shadow_color = glow
	glow_style.shadow_size = 12 if glow.a > 0.0 else 0
	panel.ring_glow.add_theme_stylebox_override("panel", glow_style)
	var accent: Color = panel.player.slot.color
	if has_art and glow.a > 0.0:
		accent = Color(glow, 1.0).lightened(0.2)
	var all_slots: Array = panel.slots.duplicate()
	if panel.basic_slot != null:
		all_slots.push_front(panel.basic_slot)
	for i: int in all_slots.size():
		var slot: AbilitySlot = all_slots[i]
		slot.icon = HudThemes.icon(state, i) if has_art and panel.basic_slot != null else null
		slot.accent = accent
		slot.queue_redraw()
	if panel.basic_slot != null:
		panel.basic_slot.slot_name = theme.get("basic", "")


func _update_panel(panel: PlayerPanel) -> void:
	var player: PlayerCharacter = panel.player
	var kit: CharacterKit = player.kit
	panel.gold_label.text = "%d" % RunState.get_gold(player.slot.index)
	panel.crown_label.visible = RunState.has_special(player.slot.index, &"corona_lider") \
			and RunState.get_bonus(player.slot.index, &"corona_used") == 0
	panel.health.value = player.health.ratio()
	panel.health.label = "%d / %d" % [roundi(player.health.current), roundi(player.health.max_health)]
	panel.health.shield = player.health.shield / maxf(player.health.max_health, 1.0)
	if player.health.shield > 0.0:
		panel.health.label += "  +%d escudo" % ceili(player.health.shield)

	var active: int = kit.hud_chip_active()
	for i: int in panel.chips.get_child_count():
		var chip := panel.chips.get_child(i) as Label
		var chip_style := chip.get_theme_stylebox("normal") as StyleBoxFlat
		var on: bool = i == active
		chip_style.bg_color = player.slot.color.darkened(0.35) if on else Color(0.06, 0.05, 0.04, 0.9)
		chip_style.border_color = player.slot.color.lightened(0.2) if on else Color(0.45, 0.32, 0.18)
		chip.add_theme_color_override("font_color", Color.WHITE if on else UiSkin.TEXT_DIM)

	var bar: Dictionary = kit.hud_bar()
	panel.special.visible = not bar.is_empty()
	if not bar.is_empty():
		panel.special.value = bar.get("value", 0.0)
		panel.special.color = bar.get("color", Color.WHITE)
		panel.special.label = bar.get("label", "")
		panel.special.pulse = bar.get("pulse", false)
		panel.special.marks = bar.get("marks", [])
		if panel.theme_state != "" and not panel.special.pulse:
			panel.special.color = HudThemes.THEMES[panel.theme_state]["special"]

	if panel.theme_state != "":
		var state: String = HudThemes.state_for(player)
		if state != panel.theme_state:
			_apply_theme(panel, state)
	var abilities: Array[Dictionary] = kit.hud_abilities()
	for i: int in panel.slots.size():
		var slot: AbilitySlot = panel.slots[i]
		slot.visible = i < abilities.size()
		if slot.visible:
			slot.slot_name = abilities[i]["name"]
			slot.ratio = abilities[i]["ratio"]
			slot.text = abilities[i]["text"]
			slot.queue_redraw()

	# Caído o afuera
	panel.status_label.visible = player.is_downed() or player.is_out()
	# Caído o afuera: el resto del panel se atenúa para que el cartel se lea limpio.
	(panel.root.get_child(0) as Control).modulate.a = 0.25 if panel.status_label.visible else 1.0
	if panel.status_label.visible:
		if player.is_out():
			panel.status_label.text = "AFUERA"
			panel.status_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.75))
		else:
			panel.status_label.text = "¡CAÍDO! %d s" % ceili(player.down_time_left())
			panel.status_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.6))

	# Si un personaje pasa por detrás del panel, el panel se vuelve semitransparente.
	panel.root.modulate.a = 0.3 if _someone_behind(panel.root.get_global_rect()) else 1.0


func _someone_behind(rect: Rect2) -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return false
	var area: Rect2 = rect.grow(16.0)
	for node: Node in get_tree().get_nodes_in_group(&"enemy_targets"):
		var body := node as Node3D
		if body == null or camera.is_position_behind(body.global_position):
			continue
		if area.has_point(camera.unproject_position(body.global_position + Vector3.UP)):
			return true
	return false


## El cartel lleva el lugar; la placa, el resto (sala, premio, dificultad y oleada).
func _update_room_label() -> void:
	var director := get_tree().get_first_node_in_group(&"combat_director") as CombatDirector
	var difficulty: String = Balance.difficulty.names[RunState.difficulty]
	var stage_run: Node = get_tree().get_first_node_in_group(&"room_title")
	var parts: PackedStringArray
	if stage_run != null:
		parts = (stage_run.room_title() as String).split(" · ")
		parts.append(difficulty)
		if director != null and director.wave_index >= 0 and director.state != CombatDirector.Phase.CLEARED:
			parts.append("Oleada %d de %d" % [director.wave_index + 1, director.total_waves()])
	elif director != null:
		parts = PackedStringArray([director.waves.room_name, difficulty,
				"Oleada %d de %d" % [maxi(director.wave_index + 1, 1), director.total_waves()]])
	else:
		parts = PackedStringArray(["Sala de prueba", difficulty, "F7 más enemigos · F8 menos · F9 matar a todos"])
	var title: String = parts[0]
	# "1-2" va arriba con el nombre del lugar.
	var rest: Array = Array(parts).slice(1)
	if rest.size() > 0 and title.length() <= 4 and title.contains("-"):
		title = "%s · %s" % [title, rest.pop_front()]
	_title_label.text = title
	_sub_label.text = " · ".join(PackedStringArray(rest))


# --- Mundo: nombres y barritas de vida ---

## El nombre aparece al empezar la sala y al revivir (sin carteles fijos, GDD Interfaz).
func _show_name(player: PlayerCharacter) -> void:
	if player == null:
		return
	var label := Label3D.new()
	label.text = "%s · %s" % [player.slot.label, player.data.display_name]
	label.font = UiSkin.font("title")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = true
	label.pixel_size = 0.0011
	label.font_size = 34
	label.outline_size = 10
	label.outline_modulate = Color(0.05, 0.05, 0.08, 0.9)
	label.modulate = player.slot.color.lightened(0.35)
	label.position.y = player.hurtbox.height + 0.9
	player.add_child(label)
	var tween: Tween = label.create_tween()
	tween.tween_interval(NAME_TIME)
	tween.tween_property(label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(label.queue_free)


## Cartelito de logro desbloqueado, arriba a la derecha.
func _show_achievement(title: String, how: String) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiSkin.box("panel_chico"))
	panel.custom_minimum_size = Vector2(440, 0)
	if _toast_box == null:
		# Los cartelitos se apilan uno abajo del otro, arriba a la derecha.
		_toast_box = VBoxContainer.new()
		_toast_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		_toast_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_toast_box.offset_right = -20.0
		_toast_box.offset_top = 190.0
		_toast_box.add_theme_constant_override("separation", 8)
		add_child(_toast_box)
	var column := VBoxContainer.new()
	column.add_child(UiSkin.label("¡Logro! %s" % title, 19, "title", UiSkin.GOLD))
	var how_label := UiSkin.label(how, 15, "body", UiSkin.TEXT, 3)
	how_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(how_label)
	panel.add_child(column)
	_toast_box.add_child(panel)
	var tween: Tween = panel.create_tween()
	panel.modulate.a = 0.0
	tween.tween_property(panel, "modulate:a", 1.0, 0.25)
	tween.tween_interval(3.5)
	tween.tween_property(panel, "modulate:a", 0.0, 0.5)
	tween.tween_callback(panel.queue_free)


func _on_hit_landed(_info: DamageInfo, target: Node3D) -> void:
	var combatant := target as Combatant
	if combatant == null or combatant.health == null:
		return
	var bar := combatant.get_node_or_null("HealthBar3D") as HealthBar3D
	if bar == null:
		bar = HealthBar3D.new()
		bar.name = "HealthBar3D"
		combatant.add_child(bar)
		bar.setup(combatant)
	bar.reveal()
