class_name BigMenu
extends CanvasLayer
## Menú a pantalla completa para UN jugador (jugando solo u online): el juego se ve oscurecido atrás,
## el título arriba, las tarjetas al medio y los botones abajo. Izquierda y derecha para moverse,
## Enter/E o A/X para elegir, y también con el mouse.

signal chosen(index: int)
signal cancelled

const DIM := Color(0.02, 0.016, 0.012, 0.8)

var slot: PlayerSlot
var can_cancel: bool = true
var selected: int = 0
var column: VBoxContainer
var _cards: Array[Control] = []
var _hint: Label
var _wait: float = 0.3


func open(owner_slot: PlayerSlot, title: String, subtitle: String, hint: String) -> void:
	slot = owner_slot
	slot.input.consume_all()
	layer = 46
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	column = VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 20)
	center.add_child(column)
	var top := VBoxContainer.new()
	top.add_theme_constant_override("separation", -4)
	column.add_child(top)
	_plate(top, "cartel", UiSkin.label(title, 46, "title", UiSkin.INK, 0), 620.0)
	if subtitle != "":
		_plate(top, "placa", UiSkin.label(subtitle, 23, "body", UiSkin.TEXT, 4), 0.0)
	_hint = UiSkin.label(hint, 21, "body", UiSkin.TEXT_DIM, 5)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Llamar después de agregar lo del medio: pone los botones abajo y marca la primera tarjeta.
func finish() -> void:
	column.add_child(_hint)
	select(0)
	column.modulate.a = 0.0
	create_tween().tween_property(column, "modulate:a", 1.0, 0.15)


func new_row(separation: int = 28) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", separation)
	column.add_child(row)
	return row


## Algo que se puede elegir: una BigCard o un botón de abajo.
func add_choice(parent: Control, card: BigCard) -> void:
	var index: int = _cards.size()
	_cards.append(card)
	parent.add_child(card)
	card.hovered.connect(select.bind(index))
	card.clicked.connect(func() -> void:
		select(index)
		confirm())


func select(index: int) -> void:
	if _cards.is_empty():
		return
	if index != selected:
		Sound.play("ui_move", -6.0, 0.0)
	selected = wrapi(index, 0, _cards.size())
	for i: int in _cards.size():
		(_cards[i] as BigCard).selected = i == selected


func confirm() -> void:
	if _wait <= 0.0 and not _cards.is_empty():
		Sound.play("ui_confirm", 0.0, 0.0)
		chosen.emit(selected)


func close() -> void:
	slot.input.consume_all()
	queue_free()


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or slot == null:
		return
	var input: PlayerInput = slot.input
	if input.just_pressed(PlayerInput.Action.LEFT):
		select(selected - 1)
	elif input.just_pressed(PlayerInput.Action.RIGHT):
		select(selected + 1)
	elif input.just_pressed(PlayerInput.Action.UP) or input.just_pressed(PlayerInput.Action.DOWN):
		_change_row()
	elif input.just_pressed(PlayerInput.Action.CONFIRM) or input.just_pressed(PlayerInput.Action.INTERACT):
		confirm()
	elif can_cancel and (input.just_pressed(PlayerInput.Action.BACK) or input.just_pressed(PlayerInput.Action.PAUSE)):
		cancelled.emit()


## Arriba / abajo: a la tarjeta más cercana de la otra fila (si hay).
func _change_row() -> void:
	var here: Control = _cards[selected] if not _cards.is_empty() else null
	var best: int = -1
	for i: int in _cards.size():
		if _cards[i].get_parent() != here.get_parent() and (best < 0 or _x_gap(i, here) < _x_gap(best, here)):
			best = i
	if best >= 0:
		select(best)


func _x_gap(index: int, from: Control) -> float:
	return absf(_cards[index].get_global_rect().get_center().x - from.get_global_rect().get_center().x)


func _plate(parent: Control, piece: String, label: Label, width: float) -> void:
	var plate := PanelContainer.new()
	var style: StyleBox = UiSkin.box(piece).duplicate()
	if style is StyleBoxTexture:
		# Estirada: repetida, a este ancho se nota el corte en la madera.
		(style as StyleBoxTexture).axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	plate.add_theme_stylebox_override("panel", style)
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plate.custom_minimum_size.x = width
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.add_child(label)
	parent.add_child(plate)
