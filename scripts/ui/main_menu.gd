extends Control
## Menú de inicio (pedido del grupo, 2026-11-29): primera pantalla del juego.
## Fondo: ilustración de Talinorthland (hecha con Higgsfield) que se mueve despacito, con
## polvito flotando. A la izquierda, el título y los botones con la piel de bronce (UiSkin).
##
## Jugar va a la pantalla de unión. Se maneja con mouse, teclado (flechas, Enter, Esc) o
## cualquier joystick (cruceta o stick, A, B).

const JOIN_SCENE := "res://scenes/ui/join_screen.tscn"
const ONLINE_SCENE := "res://scenes/ui/online_screen.tscn"
const BACKGROUND := "res://assets/ui/menu/fondo_menu.jpg"
const TAGLINE := "Talinorthland, donde la supervivencia es un éxito."
## Cuánto se acerca y se corre el fondo en cada vaivén (segundos por vaivén).
const DRIFT_TIME := 24.0
const DRIFT_ZOOM := 1.08

var _background: TextureRect
var _buttons: Array[Button] = []
var _options: OptionsMenu
var _leaving: bool = false
## La primera selección (automática) no hace ruido.
var _quiet: bool = true


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Sound.music("talinorthland_explore")
	Net.stop()
	PlayerManager.reset()
	_build_background()
	_build_menu()
	_buttons[0].grab_focus.call_deferred()
	get_tree().create_timer(0.3).timeout.connect(func() -> void: _quiet = false)
	# Entrada suave.
	modulate = Color.BLACK
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.8)


func _build_background() -> void:
	var back := ColorRect.new()
	back.color = Color(0.05, 0.04, 0.03)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	_background = TextureRect.new()
	_background.texture = load(BACKGROUND) if ResourceLoader.exists(BACKGROUND) else null
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(_background)
	_background.pivot_offset = get_viewport_rect().size * 0.5
	var tween: Tween = _background.create_tween().set_loops()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_background, "scale", Vector2.ONE * DRIFT_ZOOM, DRIFT_TIME)
	tween.parallel().tween_property(_background, "position", Vector2(-40, -12), DRIFT_TIME)
	tween.tween_property(_background, "scale", Vector2.ONE, DRIFT_TIME)
	tween.parallel().tween_property(_background, "position", Vector2.ZERO, DRIFT_TIME)
	# Sombra a la izquierda para que el título y los botones se lean.
	var shade := TextureRect.new()
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.03, 0.02, 0.01, 0.85))
	gradient.set_color(1, Color(0.03, 0.02, 0.01, 0.0))
	gradient.set_offset(1, 0.55)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 256
	texture.height = 8
	shade.texture = texture
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	# Polvito dorado que flota con la luz de la tarde.
	var dust := CPUParticles2D.new()
	dust.amount = 60
	dust.lifetime = 9.0
	dust.preprocess = 9.0
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(1000, 560)
	dust.position = Vector2(960, 560)
	dust.direction = Vector2(0.4, -1.0)
	dust.spread = 40.0
	dust.gravity = Vector2.ZERO
	dust.initial_velocity_min = 8.0
	dust.initial_velocity_max = 22.0
	dust.scale_amount_min = 1.5
	dust.scale_amount_max = 3.5
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 0.85, 0.55, 0.0))
	fade.add_point(0.3, Color(1, 0.85, 0.55, 0.7))
	fade.set_color(fade.get_point_count() - 1, Color(1, 0.85, 0.55, 0.0))
	dust.color_ramp = fade
	add_child(dust)


func _build_menu() -> void:
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	column.offset_left = 120.0
	column.add_theme_constant_override("separation", 6)
	add_child(column)

	var title := UiSkin.label("TalinortIA", 96, "title", Color(1.0, 0.82, 0.45), 14)
	title.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.02))
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	title.add_theme_constant_override("shadow_offset_x", 4)
	title.add_theme_constant_override("shadow_offset_y", 6)
	column.add_child(title)
	var scroll := PanelContainer.new()
	scroll.add_theme_stylebox_override("panel", UiSkin.box("cartel"))
	scroll.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(scroll)
	var tagline := UiSkin.label(TAGLINE, 19, "title", UiSkin.INK, 0)
	scroll.add_child(tagline)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 30)
	column.add_child(spacer)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiSkin.box("panel"))
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.custom_minimum_size = Vector2(380, 0)
	column.add_child(panel)
	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	panel.add_child(buttons)
	_add_button(buttons, "Jugar", _on_play)
	_add_button(buttons, "Jugar online", _on_play_online)
	_add_button(buttons, "Opciones", _on_options)
	_add_button(buttons, "Salir", _on_quit)
	# La navegación con la cruceta da la vuelta.
	for i: int in _buttons.size():
		_buttons[i].focus_neighbor_top = _buttons[wrapi(i - 1, 0, _buttons.size())].get_path()
		_buttons[i].focus_neighbor_bottom = _buttons[wrapi(i + 1, 0, _buttons.size())].get_path()

	var footer := UiSkin.label("Versión de prueba · Hecho por el grupo para jugar entre amigos", 15, "body",
			UiSkin.TEXT_DIM, 4)
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	footer.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	footer.grow_vertical = Control.GROW_DIRECTION_BEGIN
	footer.offset_right = -24.0
	footer.offset_bottom = -16.0
	add_child(footer)


func _add_button(parent: Control, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 58)
	button.add_theme_font_override("font", UiSkin.font("title"))
	button.add_theme_font_size_override("font_size", 26)
	button.pressed.connect(action)
	button.focus_entered.connect(func() -> void:
		if not _quiet:
			Sound.play("ui_move", -6.0, 0.0))
	button.mouse_entered.connect(button.grab_focus)
	parent.add_child(button)
	_buttons.append(button)


func _on_play() -> void:
	_leave_to(JOIN_SCENE)


func _on_play_online() -> void:
	_leave_to(ONLINE_SCENE)


func _leave_to(scene: String) -> void:
	if _leaving:
		return
	_leaving = true
	Sound.play("ui_confirm", -4.0, 0.0)
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate", Color.BLACK, 0.4)
	tween.tween_callback(func() -> void: get_tree().change_scene_to_file(scene))


func _on_options() -> void:
	Sound.play("ui_confirm", -6.0, 0.0)
	# Sin foco atrás, así Enter no vuelve a apretar el botón mientras están las opciones.
	get_viewport().gui_release_focus()
	if _options == null:
		_options = OptionsMenu.new()
		add_child(_options)
		_options.closed.connect(func() -> void: _buttons[2].grab_focus())
	_options.open()


func _on_quit() -> void:
	get_tree().quit()
