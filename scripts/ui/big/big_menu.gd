class_name BigMenu
extends CanvasLayer
## Menú a pantalla completa para el único jugador de esta compu (2026-12-30: jugando solo u online).
## El juego se ve oscurecido atrás, el título arriba, las tarjetas al medio y los botones abajo. Se maneja
## con las direcciones y Enter/E (A/X), o con el mouse. Con amigos en la misma pantalla se siguen usando
## los paneles chicos, uno por jugador.

signal chosen(index: int)
signal cancelled

const DIM := Color(0.02, 0.016, 0.012, 0.72)
## Entre una tarjeta y la siguiente al entrar.
const STAGGER := 0.07

var slot: PlayerSlot
var can_cancel: bool = false
var selected: int = 0
var column: VBoxContainer
var row: HBoxContainer
var _cards: Array[BigCard] = []
var _hint: Label
var _dim: ColorRect
var _wait: float = 0.0
var _done: bool = false


## ¿Van los menús grandes? Solo si en esta compu juega uno solo.
static func wanted() -> bool:
	return PlayerManager.local_slots().size() == 1


## La tarjeta más cercana para ese lado. Si no hay, da la vuelta (a los costados, por la misma fila).
static func next_card(centers: Array[Vector2], from: int, direction: Vector2) -> int:
	var best: int = from
	var best_score: float = INF
	var wrap_to: int = from
	var wrap_score: float = INF
	for i: int in centers.size():
		if i == from:
			continue
		var offset: Vector2 = centers[i] - centers[from]
		var along: float = offset.dot(direction)
		var aside: float = absf(offset.dot(direction.orthogonal()))
		if along > 1.0 and along + aside * 2.5 < best_score:
			best_score = along + aside * 2.5
			best = i
		if along < -1.0 and along + aside * 4.0 < wrap_score:
			wrap_score = along + aside * 4.0
			wrap_to = i
	return best if best != from else wrap_to


## Dirección que se apretó recién en un menú, o Vector2.ZERO.
static func pressed_direction(input: PlayerInput) -> Vector2:
	if input.just_pressed(PlayerInput.Action.LEFT):
		return Vector2.LEFT
	if input.just_pressed(PlayerInput.Action.RIGHT):
		return Vector2.RIGHT
	if input.just_pressed(PlayerInput.Action.UP):
		return Vector2.UP
	if input.just_pressed(PlayerInput.Action.DOWN):
		return Vector2.DOWN
	return Vector2.ZERO


func open(owner_slot: PlayerSlot, title: String, subtitle: String) -> void:
	slot = owner_slot
	slot.input.consume_all()
	layer = 36
	_dim = ColorRect.new()
	_dim.color = Color(DIM, 0.0)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	create_tween().tween_property(_dim, "color:a", DIM.a, 0.2)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_bottom = -70.0
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	column = VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 24)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(column)
	var top := VBoxContainer.new()
	top.add_theme_constant_override("separation", -4)
	column.add_child(top)
	plate(top, "cartel", UiSkin.label(title, 34, "title", UiSkin.INK, 0), 460.0)
	if subtitle != "":
		plate(top, "placa", UiSkin.label(subtitle, 20, "body", UiSkin.TEXT, 4), 0.0)
	row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 26)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	_hint = UiSkin.label("", 18, "body", UiSkin.TEXT_DIM, 5)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_hint)
	top.modulate.a = 0.0
	create_tween().tween_property(top, "modulate:a", 1.0, 0.2)


func set_hint(text: String) -> void:
	_hint.text = text


## Reemplaza las tarjetas (también al volver a tirar) y las hace entrar de a una.
func set_cards(infos: Array[Dictionary], card_size: Vector2) -> void:
	for card: BigCard in _cards:
		row.remove_child(card)
		card.queue_free()
	_cards.clear()
	for i: int in infos.size():
		var card := BigCard.new().setup(infos[i], card_size, slot.color)
		row.add_child(card)
		_cards.append(card)
		card.hovered.connect(select.bind(i))
		card.clicked.connect(func() -> void:
			select(i)
			confirm())
		card.enter(0.06 + i * STAGGER)
	_wait = 0.3
	selected = 0
	select(0)


func select(index: int) -> void:
	if _done or _cards.is_empty():
		return
	if index != selected:
		Sound.play("ui_move", -6.0, 0.0)
	selected = clampi(index, 0, _cards.size() - 1)
	for i: int in _cards.size():
		_cards[i].selected = i == selected


func confirm() -> void:
	if _wait <= 0.0 and not _done and not _cards.is_empty():
		chosen.emit(selected)


## Termina: la elegida se luce, el resto se va, y al final se borra solo.
func finish(picked: int, message: String = "") -> void:
	if _done:
		return
	_done = true
	for i: int in _cards.size():
		_cards[i].leave(i == picked)
	_hint.text = message
	var tween: Tween = create_tween()
	tween.tween_interval(0.45 if message == "" else 1.1)
	tween.tween_property(_dim, "color:a", 0.0, 0.18)
	tween.parallel().tween_property(column, "modulate:a", 0.0, 0.18)
	tween.tween_callback(queue_free)


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or _done or slot == null:
		return
	var input: PlayerInput = slot.input
	var direction: Vector2 = pressed_direction(input)
	if direction != Vector2.ZERO:
		var centers: Array[Vector2] = []
		for card: BigCard in _cards:
			centers.append(card.get_global_rect().get_center())
		# Es una sola fila: arriba y abajo también la recorren.
		select(next_card(centers, selected, Vector2(direction.x + direction.y, 0.0)))
	elif input.just_pressed(PlayerInput.Action.CONFIRM) or input.just_pressed(PlayerInput.Action.INTERACT):
		confirm()
	elif can_cancel and (input.just_pressed(PlayerInput.Action.BACK) or input.just_pressed(PlayerInput.Action.PAUSE)):
		cancelled.emit()


## Cartel de madera o placa con un texto en el medio.
static func plate(parent: Control, piece: String, label: Label, width: float) -> PanelContainer:
	var holder := PanelContainer.new()
	var style: StyleBox = UiSkin.box(piece).duplicate()
	if style is StyleBoxTexture:
		# Estirada: repetida, a este ancho se nota el corte en la madera.
		(style as StyleBoxTexture).axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	holder.add_theme_stylebox_override("panel", style)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.custom_minimum_size.x = width
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	holder.add_child(label)
	parent.add_child(holder)
	return holder
