extends CanvasLayer
## HUD de la partida (GDD, Interfaz): un panel por jugador abajo, el estado de la sala
## arriba, nombres sobre los personajes al empezar y al revivir, y barritas de vida.
##
## Panel: retrato, nombre y oro; vida; barra propia del personaje (Furia, Hambre, arma,
## Relevo); habilidades con el cooldown encima del ícono. Si un personaje pasa por detrás,
## el panel se vuelve semitransparente.
##
## Los paneles de los personajes son los de los diseños del grupo (HudThemes); el grupo va a pasar
## el definitivo. Arriba, el cartel de pergamino con la sala (UiSkin, 2026-11-29).

const GOLD_COLOR := Color(1.0, 0.8, 0.25)
const PANEL_BG := Color(0.06, 0.06, 0.09, 0.82)
const NAME_TIME := 2.5
## Cada cuánto (s) se revisa lo que no hace falta mirar en cada cuadro: el cartel de la sala y si alguien
## pasa por detrás de un panel.
const SLOW_TIME := 0.1
## Los brillos que laten se redibujan como mucho cada tantos ms.
const PULSE_STEP := 33
## Máscara redonda para los retratos de los paneles con arte.
const CIRCLE_SHADER: Shader = preload("res://assets/shaders/circle_mask.gdshader")

## Hueco de habilidad: cooldown que baja como sombra y número encima del ícono.
class AbilitySlot:
	extends Control
	var slot_name: String = ""
	var ratio: float = 0.0
	var text: String = ""
	var accent: Color = Color.WHITE
	## Con ícono (paneles con arte): cuadrado con la imagen, sin el nombre (el grupo no lo quiere).
	var icon: Texture2D
	var frame: Color = Color(0.3, 0.3, 0.32)
	var glow: bool = false
	## Marco de imagen del tema (y el que se ve cuando está lista, si lo tiene).
	var frame_tex: Texture2D
	var ready_tex: Texture2D
	## Kanji que gira ahora (Maestro), o -1: va dibujado arriba del ícono.
	var kanji: int = -1
	var _drawn: Array = []

	func _init() -> void:
		custom_minimum_size = Vector2(84, 40)

	## Se redibuja solo si cambió algo que se vea.
	func refresh() -> void:
		var now: Array = [ceili(ratio * size.y), text, slot_name, kanji]
		if glow and ratio <= 0.0:
			now.append(Time.get_ticks_msec() / PULSE_STEP)
		if now != _drawn:
			_drawn = now
			queue_redraw()

	func _draw() -> void:
		if icon != null:
			_draw_icon()
			return
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.14, 0.14, 0.18, 0.95))
		draw_rect(Rect2(0, 0, size.x, size.y * ratio), Color(0, 0, 0, 0.55))
		draw_rect(r, accent if ratio <= 0.0 else Color(0.4, 0.4, 0.45), false, 2.0)
		var font: Font = get_theme_default_font()
		draw_string(font, Vector2(4, size.y - 5), slot_name, HORIZONTAL_ALIGNMENT_CENTER,
				size.x - 8, 12, Color(0.85, 0.85, 0.9))
		if text != "":
			draw_string(font, Vector2(0, 19), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color.WHITE)

	func _draw_icon() -> void:
		var side: float = minf(size.x, size.y)
		var box := Rect2(Vector2.ZERO, Vector2(side, side))
		var is_ready: bool = ratio <= 0.0
		# La definitiva (glow) se distingue con un brillo del color del personaje, que late al estar lista.
		if glow:
			_draw_glow(box, is_ready)
		var inner: Rect2 = box.grow(-side * 0.09) if frame_tex != null else box
		# Se recorta un poco el borde del ícono: algunos traen su propio marquito dibujado.
		var icon_size: Vector2 = icon.get_size()
		var src := Rect2(icon_size * 0.05, icon_size * 0.9)
		draw_texture_rect_region(icon, inner, src, Color.WHITE if is_ready else Color(0.55, 0.55, 0.58))
		if ratio > 0.0:
			draw_rect(Rect2(inner.position, Vector2(inner.size.x, inner.size.y * ratio)), Color(0, 0, 0, 0.6))
		if frame_tex != null:
			# La definitiva usa siempre su marco propio (el "listo" del diseño), si lo tiene.
			draw_texture_rect(ready_tex if glow and ready_tex != null else frame_tex, box, false)
		else:
			draw_rect(box, frame if ratio > 0.0 or not glow else accent, false, 3.0)
		if kanji >= 0:
			_draw_kanji(inner)
		var font: Font = get_theme_default_font()
		if text != "":
			var font_size: int = roundi(side * 0.3)
			var base := Vector2(0, side * 0.5 + font_size * 0.36)
			draw_string_outline(font, base, text, HORIZONTAL_ALIGNMENT_CENTER, side, font_size, 7,
					Color(0, 0, 0, 0.95))
			draw_string(font, base, text, HORIZONTAL_ALIGNMENT_CENTER, side, font_size, Color.WHITE)

	## El kanji que se ve ahora, en su color: apretando de nuevo sale ese.
	func _draw_kanji(inner: Rect2) -> void:
		draw_rect(inner, Color(0.93, 0.87, 0.74))
		var sign: Texture2D = KanjiSign.texture(kanji)
		var area: Rect2 = inner.grow(inner.size.x * 0.02)
		var glow_color := Color(KanjiSign.glow_color(kanji), 0.5)
		for i: int in 8:
			var offset: Vector2 = Vector2.from_angle(TAU * i / 8.0) * 1.6
			draw_texture_rect(sign, Rect2(area.position + offset, area.size), false, glow_color)
		draw_texture_rect(sign, area, false, KanjiSign.COLORS[kanji])

	## Halo alrededor del hueco: tenue mientras carga, fuerte y latiendo cuando está lista.
	func _draw_glow(box: Rect2, is_ready: bool) -> void:
		var strength: float = 0.35
		if is_ready:
			strength = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.006)
		var steps: int = 7
		for i: int in steps:
			var t: float = float(i) / steps
			draw_rect(box.grow(2.0 + i * 2.2), Color(accent, strength * 0.3 * (1.0 - t)))


## Barra con texto (vida, Furia, Hambre...). `marks` son rayitas (por ejemplo, el fin de la Lucidez).
class Bar:
	extends Control
	var value: float = 1.0
	var color: Color = Color.WHITE
	var label: String = ""
	var pulse: bool = false
	var marks: Array = []
	## Hitos con llama (almas del Maestro): prendida si ya se llegó, apagada si falta.
	var flames: Array = []
	var flame_tex: Texture2D
	## Escudo (0 a 1 de la barra), se dibuja celeste arriba de la vida.
	var shield: float = 0.0
	var trough: Color = Color(0.12, 0.12, 0.16, 0.95)
	var border: Color = Color(0, 0, 0, 0)
	## Barra con arte del tema: fondo (vacía) y relleno (se recorta según el valor).
	var bg_tex: Texture2D
	var fill_tex: Texture2D
	var _drawn: Array = []

	func _init() -> void:
		custom_minimum_size = Vector2(0, 18)

	## Se redibuja solo si cambió algo que se vea.
	func refresh() -> void:
		var now: Array = [ceili(value * size.x), ceili(shield * size.x), label, color, marks, pulse]
		if pulse:
			now.append(Time.get_ticks_msec() / PULSE_STEP)
		if now != _drawn:
			_drawn = now
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		if bg_tex != null and fill_tex != null:
			_draw_textured(r)
			return
		draw_rect(r, trough)
		var fill_color: Color = color
		if pulse:
			fill_color = color.lightened(0.25 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)))
		draw_rect(Rect2(0, 0, size.x * clampf(value, 0.0, 1.0), size.y), fill_color)
		if shield > 0.0:
			var w: float = size.x * clampf(shield, 0.0, 1.0)
			draw_rect(Rect2(0, 0, w, size.y * 0.4), Color(0.72, 0.88, 1.0, 0.95))
			draw_rect(Rect2(0, 0, w, size.y), Color(0.72, 0.88, 1.0), false, 2.0)
		for mark: float in marks:
			draw_line(Vector2(size.x * mark, 0), Vector2(size.x * mark, size.y), Color(1, 1, 1, 0.7), 2.0)
		if border.a > 0.0:
			draw_rect(r, border, false, 2.0)
		var font: Font = get_theme_default_font()
		draw_string_outline(font, Vector2(6, 14), label, HORIZONTAL_ALIGNMENT_LEFT, size.x - 12, 13, 4,
				Color(0, 0, 0, 0.8))
		draw_string(font, Vector2(6, 14), label, HORIZONTAL_ALIGNMENT_LEFT, size.x - 12, 13, Color.WHITE)

	## Fondo de la barra entero y el relleno recortado hasta el valor (por dentro del marco).
	func _draw_textured(r: Rect2) -> void:
		draw_texture_rect(bg_tex, r, false)
		var inner := Rect2(r.position + Vector2(r.size.x * 0.025, r.size.y * 0.2),
				Vector2(r.size.x * 0.95, r.size.y * 0.6))
		var amount: float = clampf(value, 0.0, 1.0)
		if amount > 0.0:
			var fs: Vector2 = fill_tex.get_size()
			var src := Rect2(fs.x * 0.02, fs.y * 0.18, fs.x * 0.96 * amount, fs.y * 0.64)
			var tint: Color = Color.WHITE
			if pulse:
				tint = Color.WHITE.lightened(0.0) * (1.0 + 0.25 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)))
			draw_texture_rect_region(fill_tex, Rect2(inner.position, Vector2(inner.size.x * amount, inner.size.y)),
					src, tint)
		if shield > 0.0:
			var w: float = inner.size.x * clampf(shield, 0.0, 1.0)
			draw_rect(Rect2(inner.position, Vector2(w, inner.size.y * 0.35)), Color(0.72, 0.88, 1.0, 0.9))
		for mark: float in marks:
			var x: float = inner.position.x + inner.size.x * mark
			draw_line(Vector2(x, inner.position.y), Vector2(x, inner.end.y), Color(1, 1, 1, 0.7), 2.0)
		for flame: float in (flames if flame_tex != null else []):
			var x: float = inner.position.x + inner.size.x * flame
			var tall: float = r.size.y * 0.92
			var wide: float = tall * flame_tex.get_width() / flame_tex.get_height()
			x = minf(x, inner.end.x - wide * 0.5)
			draw_texture_rect(flame_tex, Rect2(x - wide * 0.5, r.size.y * 0.5 - tall * 0.54, wide, tall), false,
					Color.WHITE if value >= flame - 0.0001 else Color(0.45, 0.5, 0.55, 0.75))
		var font: Font = get_theme_default_font()
		var y: float = r.size.y * 0.5 + 5.0
		draw_string_outline(font, Vector2(r.size.x * 0.05, y), label, HORIZONTAL_ALIGNMENT_LEFT, r.size.x * 0.9, 13, 4,
				Color(0, 0, 0, 0.85))
		draw_string(font, Vector2(r.size.x * 0.05, y), label, HORIZONTAL_ALIGNMENT_LEFT, r.size.x * 0.9, 13, Color.WHITE)


## Modo de arma (Croco) con su dibujo: el que está en uso se prende.
class WeaponChip:
	extends Control
	var tex: Texture2D
	var on: bool = false
	var accent: Color = Color.WHITE
	var border: Color = Color.WHITE

	func _init() -> void:
		custom_minimum_size = Vector2(0, 24)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.13, 0.115, 0.105, 0.96))
		if on:
			draw_rect(r, Color(accent, 0.3))
		draw_rect(r.grow(-1.0), accent if on else border.darkened(0.25), false, 2.0)
		var scale_to: float = minf((size.y - 5.0) / tex.get_height(), (size.x - 8.0) / tex.get_width())
		var shown: Vector2 = tex.get_size() * scale_to
		draw_texture_rect(tex, Rect2((size - shown) * 0.5, shown), false,
				Color.WHITE if on else Color(0.62, 0.62, 0.64))


class PlayerPanel:
	var player: PlayerCharacter
	var root: PanelContainer
	var name_label: Label
	var gold_label: Label
	var crown_label: Label
	var health: Bar
	var special: Bar
	var chips: HBoxContainer
	var weapon_chips: Array[WeaponChip] = []
	var slots: Array = []
	var status_label: Label
	## Panel con arte (HudThemes): estado actual ("tali", "tali_furia"...), retrato y estilo.
	var theme_state: String = ""
	var portrait: TextureRect
	var style: StyleBoxFlat
	var basic_slot: AbilitySlot
	## Panel con arte: marco de fondo, contenido (lo que se atenúa al caer), aro, retrato, columna
	## (nombre y barras) y fila de íconos.
	var background: NinePatchRect
	var content: Control
	var holder: Control
	var ring: TextureRect
	var column: VBoxContainer
	var slots_row: HBoxContainer
	var coin: TextureRect
	## Lo último que se mostró, para no volver a poner los colores en cada cuadro.
	var chip_shown: int = -2
	var was_out: int = -1


var _slow_left: float = 0.0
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
	_row.offset_bottom = -HudThemes.SCREEN_BOTTOM
	_row.add_theme_constant_override("separation", 12)
	add_child(_row)
	_build_title()
	Events.hit_landed.connect(_on_hit_landed)
	Events.achievement_unlocked.connect(_show_achievement)
	Events.player_revived.connect(func(p: Node3D) -> void: _show_name(p as PlayerCharacter))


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


func _process(delta: float) -> void:
	_sync_panels()
	for panel: PlayerPanel in _panels:
		if is_instance_valid(panel.player):
			_update_panel(panel)
	_slow_left -= delta
	if _slow_left > 0.0:
		return
	_slow_left = SLOW_TIME
	_update_room_label()
	# Si un personaje pasa por detrás del panel, el panel se vuelve semitransparente.
	var points: PackedVector2Array = _target_points()
	for panel: PlayerPanel in _panels:
		if is_instance_valid(panel.player):
			panel.root.modulate.a = 0.3 if _someone_behind(panel.root.get_global_rect(), points) else 1.0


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
	var state: String = HudThemes.state_for(player)
	if state != "":
		return _make_themed_panel(player, state)
	var panel := PlayerPanel.new()
	panel.player = player
	var color: Color = player.slot.color
	panel.root = PanelContainer.new()
	panel.root.custom_minimum_size = Vector2(390, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.border_color = color
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(8)
	panel.root.add_theme_stylebox_override("panel", style)
	_row.add_child(panel.root)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	panel.root.add_child(hbox)

	var portrait := PanelContainer.new()
	portrait.custom_minimum_size = Vector2(62, 62)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var portrait_style := StyleBoxFlat.new()
	portrait_style.bg_color = color.darkened(0.35)
	portrait_style.border_color = color.lightened(0.3)
	portrait_style.set_border_width_all(2)
	portrait_style.set_corner_radius_all(31)
	portrait.add_theme_stylebox_override("panel", portrait_style)
	var initials := Label.new()
	initials.text = player.data.initials if player.data.initials != "" else player.data.display_name.left(1)
	initials.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initials.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	initials.add_theme_font_size_override("font_size", 24)
	portrait.add_child(initials)
	hbox.add_child(portrait)

	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 4)
	hbox.add_child(column)

	var top := HBoxContainer.new()
	panel.name_label = Label.new()
	panel.name_label.text = "%s · %s" % [player.slot.label, player.data.display_name]
	panel.name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.name_label.clip_text = true
	panel.name_label.add_theme_font_size_override("font_size", 15)
	panel.name_label.add_theme_color_override("font_color", color.lightened(0.35))
	top.add_child(panel.name_label)
	# Corona del Líder Supremo (reportado por el grupo: no se sabía qué hacía): se ve mientras
	# esté sin usar, para saber que te va a levantar una vez.
	panel.crown_label = Label.new()
	panel.crown_label.text = "Corona lista "
	panel.crown_label.tooltip_text = "Si caés, te levantás solo con el 40% de la vida (una vez)"
	panel.crown_label.add_theme_font_size_override("font_size", 13)
	panel.crown_label.add_theme_color_override("font_color", GOLD_COLOR)
	panel.crown_label.visible = false
	top.add_child(panel.crown_label)
	panel.gold_label = Label.new()
	panel.gold_label.add_theme_font_size_override("font_size", 15)
	panel.gold_label.add_theme_color_override("font_color", GOLD_COLOR)
	top.add_child(panel.gold_label)
	column.add_child(top)

	panel.health = Bar.new()
	panel.health.color = color.lightened(0.15)
	column.add_child(panel.health)

	panel.chips = HBoxContainer.new()
	panel.chips.add_theme_constant_override("separation", 4)
	column.add_child(panel.chips)
	for chip_name: String in player.kit.hud_chips():
		var chip := Label.new()
		chip.text = chip_name
		chip.add_theme_font_size_override("font_size", 12)
		var chip_style := StyleBoxFlat.new()
		chip_style.set_corner_radius_all(6)
		chip_style.set_content_margin_all(3)
		chip_style.content_margin_left = 8
		chip_style.content_margin_right = 8
		chip.add_theme_stylebox_override("normal", chip_style)
		panel.chips.add_child(chip)

	panel.special = Bar.new()
	column.add_child(panel.special)

	var slots_row := HBoxContainer.new()
	slots_row.add_theme_constant_override("separation", 6)
	column.add_child(slots_row)
	for i: int in 3:
		var slot := AbilitySlot.new()
		slot.accent = color
		slots_row.add_child(slot)
		panel.slots.append(slot)

	panel.status_label = Label.new()
	panel.status_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.status_label.add_theme_font_size_override("font_size", 26)
	panel.status_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	panel.status_label.add_theme_constant_override("outline_size", 8)
	panel.status_label.visible = false
	panel.root.add_child(panel.status_label)
	return panel


## Panel con el arte del personaje (piezas del grupo, 2026-12-03): marco de fondo, retrato en el
## aro, barras y huecos con sus imágenes. La vida va en la barra del tema y el número del jugador
## (P1, P2...) en su color, para que en co-op se sepa de quién es cada panel.
func _make_themed_panel(player: PlayerCharacter, state: String) -> PlayerPanel:
	var panel := PlayerPanel.new()
	panel.player = player
	var color: Color = player.slot.color
	panel.root = PanelContainer.new()
	panel.root.custom_minimum_size = HudThemes.PANEL_SIZE
	panel.root.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_row.add_child(panel.root)
	panel.background = NinePatchRect.new()
	panel.background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.root.add_child(panel.background)
	panel.content = Control.new()
	panel.content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.root.add_child(panel.content)

	# Retrato redondo dentro del aro.
	panel.holder = Control.new()
	panel.content.add_child(panel.holder)
	panel.portrait = TextureRect.new()
	panel.portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	panel.portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var mask := ShaderMaterial.new()
	mask.shader = CIRCLE_SHADER
	panel.portrait.material = mask
	panel.holder.add_child(panel.portrait)
	panel.ring = TextureRect.new()
	panel.ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	panel.ring.stretch_mode = TextureRect.STRETCH_SCALE
	panel.ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.holder.add_child(panel.ring)

	panel.column = VBoxContainer.new()
	panel.column.add_theme_constant_override("separation", 5)
	panel.content.add_child(panel.column)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 4)
	var tag := Label.new()
	tag.text = "%s · " % player.slot.label
	tag.add_theme_font_size_override("font_size", 20)
	tag.add_theme_color_override("font_color", color.lightened(0.25))
	_outline(tag)
	top.add_child(tag)
	panel.name_label = Label.new()
	panel.name_label.text = player.data.display_name
	panel.name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.name_label.clip_text = true
	panel.name_label.add_theme_font_size_override("font_size", 20)
	_outline(panel.name_label)
	top.add_child(panel.name_label)
	panel.crown_label = Label.new()
	panel.crown_label.text = "Corona "
	panel.crown_label.add_theme_font_size_override("font_size", 13)
	panel.crown_label.add_theme_color_override("font_color", GOLD_COLOR)
	panel.crown_label.visible = false
	top.add_child(panel.crown_label)
	panel.coin = TextureRect.new()
	panel.coin.custom_minimum_size = Vector2(24, 24)
	panel.coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	panel.coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top.add_child(panel.coin)
	panel.gold_label = Label.new()
	panel.gold_label.add_theme_font_size_override("font_size", 20)
	panel.gold_label.add_theme_color_override("font_color", GOLD_COLOR)
	_outline(panel.gold_label)
	top.add_child(panel.gold_label)
	panel.column.add_child(top)

	panel.health = Bar.new()
	panel.health.custom_minimum_size = Vector2(0, HudThemes.HEALTH_HEIGHT)
	panel.health.color = color.lightened(0.1)
	panel.column.add_child(panel.health)
	panel.chips = HBoxContainer.new()
	panel.chips.add_theme_constant_override("separation", 4)
	panel.column.add_child(panel.chips)
	for chip_name: String in player.kit.hud_chips():
		var chip := Label.new()
		chip.text = chip_name
		chip.add_theme_font_size_override("font_size", 12)
		var chip_style := StyleBoxFlat.new()
		chip_style.set_corner_radius_all(6)
		chip_style.set_content_margin_all(3)
		chip_style.content_margin_left = 8
		chip_style.content_margin_right = 8
		chip.add_theme_stylebox_override("normal", chip_style)
		panel.chips.add_child(chip)
	if HudThemes.piece(state, "chip_0") != null:
		_use_weapon_chips(panel, state)
	panel.chips.visible = panel.chips.get_child_count() > 0  # sin hueco vacío entre las barras
	panel.special = Bar.new()
	panel.special.custom_minimum_size = Vector2(0, HudThemes.SPECIAL_HEIGHT)
	panel.column.add_child(panel.special)

	# Íconos: fila propia a lo ancho del panel, todos del mismo tamaño (lo acomoda _apply_theme).
	panel.slots_row = HBoxContainer.new()
	panel.slots_row.add_theme_constant_override("separation", int(HudThemes.SLOT_GAP))
	panel.content.add_child(panel.slots_row)
	panel.basic_slot = AbilitySlot.new()
	panel.slots_row.add_child(panel.basic_slot)
	for i: int in 3:
		var slot := AbilitySlot.new()
		slot.glow = i == 2
		panel.slots_row.add_child(slot)
		panel.slots.append(slot)

	panel.status_label = Label.new()
	panel.status_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.status_label.add_theme_font_size_override("font_size", 26)
	panel.status_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	panel.status_label.add_theme_constant_override("outline_size", 8)
	panel.status_label.visible = false
	panel.root.add_child(panel.status_label)
	_apply_theme(panel, state)
	return panel


## Los modos de arma, con su dibujo en vez del nombre.
func _use_weapon_chips(panel: PlayerPanel, state: String) -> void:
	for i: int in panel.chips.get_child_count():
		panel.chips.get_child(i).queue_free()
	for i: int in panel.player.kit.hud_chips().size():
		var chip := WeaponChip.new()
		chip.tex = HudThemes.piece(state, "chip_%d" % i)
		chip.accent = Color(HudThemes.THEMES[state]["glow"], 1.0)
		chip.border = HudThemes.THEMES[state]["border"]
		panel.weapon_chips.append(chip)
		panel.chips.add_child(chip)


## Pone el arte del tema (también al cambiar, como Tali en Furia): marco, aro, retrato, barras,
## huecos e íconos, y acomoda el retrato en el hueco del marco.
func _apply_theme(panel: PlayerPanel, state: String) -> void:
	panel.theme_state = state
	var theme: Dictionary = HudThemes.THEMES[state]
	var size: Vector2 = HudThemes.PANEL_SIZE
	panel.name_label.add_theme_color_override("font_color", theme["title"])
	# Marco entero estirado al tamaño del panel (todos tienen más o menos la misma proporción); se ve
	# semitransparente para que se vea el juego detrás. Retrato, barras e íconos van opacos.
	var panel_tex: Texture2D = HudThemes.piece(state, "panel")
	panel.background.texture = panel_tex
	panel.background.self_modulate.a = HudThemes.BG_OPACITY
	panel.background.patch_margin_left = 0
	panel.background.patch_margin_top = 0
	panel.background.patch_margin_right = 0
	panel.background.patch_margin_bottom = 0
	# Retrato: en el hueco que trae dibujado el marco (Champaka, Tali) o en el lugar de siempre.
	var center: Vector2 = HudThemes.PORTRAIT_CENTER
	var radius: float = HudThemes.PORTRAIT_RADIUS
	if theme.has("hole") and panel_tex != null:
		var hole: Array = theme["hole"]
		var fit := Vector2(size.x / panel_tex.get_width(), size.y / panel_tex.get_height())
		center = Vector2(hole[0], hole[1]) * fit
		radius = hole[2] * (fit.x + fit.y) * 0.5
	panel.holder.position = center - Vector2(radius, radius)
	panel.holder.size = Vector2(radius, radius) * 2.0
	panel.portrait.offset_left = 0.0
	panel.portrait.offset_top = 0.0
	panel.portrait.offset_right = 0.0
	panel.portrait.offset_bottom = 0.0
	panel.portrait.texture = HudThemes.portrait(state)
	# Aro: escalado para que su círculo de adentro pise apenas el borde del retrato (y tape el hueco
	# dibujado en el marco, si lo hay).
	var ring_tex: Texture2D = HudThemes.piece(state, "ring")
	panel.ring.texture = ring_tex
	var ring_right: float = center.x + radius * 1.4
	var ring_bottom: float = center.y + radius * 1.4
	if ring_tex != null:
		var inner: Array = theme["ring_inner"]
		var k: float = radius * 0.96 / float(inner[2])
		var ring_center := Vector2(inner[0], inner[1]) * k
		panel.ring.position = Vector2(radius, radius) - ring_center
		panel.ring.size = ring_tex.get_size() * k
		ring_right = center.x + panel.ring.size.x - ring_center.x
		ring_bottom = center.y + panel.ring.size.y - ring_center.y
	# Nombre, oro y barras: a la derecha del retrato.
	var left: float = ring_right + 6.0
	var top: float = theme.get("top", HudThemes.COLUMN_TOP)
	panel.column.position = Vector2(left, top)
	panel.column.size = Vector2(size.x - left - HudThemes.SIDE_MARGIN + 6.0, HudThemes.SLOTS_TOP - top)
	# Nombres largos (Capitán Champaka): la letra se achica hasta entrar al lado del oro.
	var name_font: Font = panel.name_label.get_theme_font("font")
	var room: float = panel.column.size.x - 135.0
	var name_size: int = 20
	while name_size > 14 and name_font.get_string_size(panel.name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			name_size).x > room:
		name_size -= 1
	panel.name_label.add_theme_font_size_override("font_size", name_size)
	# Íconos: abajo, a lo ancho, todos del mismo tamaño.
	# Misma altura en todos los paneles (antes el aro más grande los empujaba más abajo).
	var slots_top: float = HudThemes.SLOTS_TOP
	var side: float = minf((size.x - HudThemes.SIDE_MARGIN * 2.0 - HudThemes.SLOT_GAP * 3.0) / 4.0,
			size.y - slots_top - 24.0)
	panel.slots_row.position = Vector2(HudThemes.SIDE_MARGIN, slots_top)
	panel.slots_row.size = Vector2(size.x - HudThemes.SIDE_MARGIN * 2.0, side)
	for slot: AbilitySlot in [panel.basic_slot] + panel.slots:
		slot.custom_minimum_size = Vector2(side, side)
	panel.coin.texture = HudThemes.piece(state, "coin")
	for bar: Bar in [panel.health, panel.special]:
		bar.queue_redraw()
		bar.trough = theme["trough"]
		bar.border = (theme["border"] as Color).darkened(0.2)
	panel.health.bg_tex = HudThemes.piece(state, "health_bg")
	panel.health.fill_tex = HudThemes.piece(state, "health_fill")
	panel.special.bg_tex = HudThemes.piece(state, "special_bg")
	panel.special.fill_tex = HudThemes.piece(state, "special_fill")
	panel.special.flame_tex = HudThemes.piece(state, "flame")
	var frame: Color = (theme["border"] as Color).darkened(0.1)
	var all_slots: Array = [panel.basic_slot] + panel.slots
	for i: int in all_slots.size():
		var slot: AbilitySlot = all_slots[i]
		slot.icon = HudThemes.icon(state, i)
		slot.frame = frame
		slot.frame_tex = HudThemes.piece(state, "slot")
		slot.ready_tex = HudThemes.piece(state, "slot_ready")
		# Color del brillo de la definitiva: el del tema, o el de la barra propia si el tema no tiene.
		var glow: Color = theme["glow"]
		slot.accent = Color(glow, 1.0).lightened(0.15) if glow.a > 0.0 else (theme["special"] as Color).lightened(0.2)
		slot.queue_redraw()
	panel.basic_slot.slot_name = theme["basic"]


func _outline(label: Label) -> void:
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("outline_size", 6)


func _update_panel(panel: PlayerPanel) -> void:
	var player: PlayerCharacter = panel.player
	var kit: CharacterKit = player.kit
	panel.gold_label.text = ("%d" if panel.coin != null else "● %d") % RunState.get_gold(player.slot.index)
	panel.crown_label.visible = player.crown_ready()
	panel.health.value = player.health.ratio()
	panel.health.label = "%d / %d" % [roundi(player.health.current), roundi(player.health.max_health)]
	panel.health.shield = player.health.shield / maxf(player.health.max_health, 1.0)
	if player.health.shield > 0.0:
		panel.health.label += "  +%d escudo" % ceili(player.health.shield)
	panel.health.refresh()

	var active: int = kit.hud_chip_active()
	if not panel.weapon_chips.is_empty():
		if active != panel.chip_shown:
			for i: int in panel.weapon_chips.size():
				panel.weapon_chips[i].on = i == active
				panel.weapon_chips[i].queue_redraw()
	else:
		_show_chips(panel, active)
	panel.chip_shown = active

	var bar: Dictionary = kit.hud_bar()
	panel.special.visible = not bar.is_empty()
	if not panel.weapon_chips.is_empty():
		panel.chips.visible = bar.is_empty()  # cargando el Contrato o en el Riel, la barra va en su lugar
	if not bar.is_empty():
		panel.special.value = bar.get("value", 0.0)
		panel.special.color = bar.get("color", Color.WHITE)
		panel.special.label = bar.get("label", "")
		panel.special.pulse = bar.get("pulse", false)
		panel.special.marks = bar.get("marks", [])
		panel.special.flames = bar.get("flames", [])
		if panel.theme_state != "" and not panel.special.pulse and panel.special.fill_tex == null:
			panel.special.color = HudThemes.THEMES[panel.theme_state]["special"]
		panel.special.refresh()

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
			slot.kanji = abilities[i].get("kanji", -1)
			slot.refresh()

	# Caído o afuera
	panel.status_label.visible = player.is_downed() or player.is_out()
	# Caído o afuera: el resto del panel se atenúa para que el cartel se lea limpio.
	var dimmed: Control = panel.content if panel.content != null else panel.root.get_child(0) as Control
	dimmed.modulate.a = 0.25 if panel.status_label.visible else 1.0
	if panel.status_label.visible:
		var is_out: bool = player.is_out()
		panel.status_label.text = "AFUERA" if is_out else "¡CAÍDO! %d s" % ceili(player.down_time_left())
		if int(is_out) != panel.was_out:
			panel.was_out = int(is_out)
			panel.status_label.add_theme_color_override("font_color",
					Color(0.7, 0.7, 0.75) if is_out else Color(1.0, 0.6, 0.6))


func _show_chips(panel: PlayerPanel, active: int) -> void:
	for i: int in (panel.chips.get_child_count() if active != panel.chip_shown else 0):
		var chip := panel.chips.get_child(i) as Label
		var chip_style := chip.get_theme_stylebox("normal") as StyleBoxFlat
		var on: bool = i == active
		chip_style.bg_color = panel.player.slot.color.darkened(0.2) if on else Color(0.16, 0.16, 0.2)
		chip.add_theme_color_override("font_color", Color.WHITE if on else Color(0.6, 0.6, 0.65))


## Dónde están en la pantalla los personajes.
func _target_points() -> PackedVector2Array:
	var points := PackedVector2Array()
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return points
	for node: Node in get_tree().get_nodes_in_group(&"enemy_targets"):
		var body := node as Node3D
		if body != null and not camera.is_position_behind(body.global_position):
			points.append(camera.unproject_position(body.global_position + Vector3.UP))
	return points


func _someone_behind(rect: Rect2, points: PackedVector2Array) -> bool:
	var area: Rect2 = rect.grow(16.0)
	for point: Vector2 in points:
		if area.has_point(point):
			return true
	return false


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
	var numbers := get_tree().get_first_node_in_group(&"damage_numbers") as DamageNumbers
	if numbers != null:
		numbers.phrases.show_phrase("%s · %s" % [player.slot.label, player.data.display_name], player.global_position,
				player.slot.color.lightened(0.35), 1.0, player, NAME_TIME)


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
