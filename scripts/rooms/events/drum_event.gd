class_name DrumEvent
extends Node3D
## Desafío "Ritmo del Bombo" (GDD, ideas de eventos; 2026-12-09): el Bombo toca una secuencia y
## se iluminan las baldosas con símbolos. Hay que repetirla pisando las baldosas en el mismo orden
## (cualquier jugador cuenta). Cada ronda es más larga. Errar o tardar mucho cuesta una vida.

signal resolved(won: bool)

const TILE_X: Array[float] = [-7.5, -2.5, 2.5, 7.5]
const TILE_Z: float = 2.5
const TILE_SIZE: float = 3.2
const DRUM_SPOT := Vector3(0, 0, -3.0)

enum Phase { SHOWING, ANSWER, PAUSE, DONE }

## Lo que se le puede pedir desde otra compu (NetRoom).
const NET_METHODS: Array[StringName] = [&"step_on", &"_mistake"]
const NET_REACH := 50.0

## Sube cada vez que se muestra la secuencia: la anterior, si seguía, se corta.
var _showing: int = 0
var _config: StageRoomsConfig
var _rng: RandomNumberGenerator
var _round: int = 0
var _sequence: Array[int] = []
var _step: int = 0
var _mistakes: int = 0
var _phase: Phase = Phase.PAUSE
var _answer_left: float = 0.0
## Qué baldosa pisaba cada jugador el frame anterior (para contar solo al entrar).
var _standing: Dictionary = {}
var _tiles: Array[MeshInstance3D] = []
var _tile_mats: Array[StandardMaterial3D] = []
var _drum: Node3D
var _label: Label


func setup(config: StageRoomsConfig, rng: RandomNumberGenerator) -> void:
	_config = config
	_rng = rng
	for i: int in TILE_X.size():
		_build_tile(i)
	_build_drum()
	EventKit.sign(self, "Escuchá al Bombo y pisá las baldosas\nen el mismo orden.", Vector3(0, 3.8, -1.0))
	_label = EventKit.top_label(self)
	_update_label()
	_next_round(1.8)


func _build_tile(index: int) -> void:
	var base := Deco.box(self, Vector3(TILE_SIZE, 0.12, TILE_SIZE), Vector3(TILE_X[index], 0.06, TILE_Z),
			Deco.material(Color(0.42, 0.4, 0.37), 0.95, 0.2, 2.0))
	var mat := Fx.flat_material(EventKit.SYMBOL_COLORS[index].darkened(0.55), 0.0)
	var glow := Deco.box(self, Vector3(TILE_SIZE - 0.4, 0.04, TILE_SIZE - 0.4), Vector3(TILE_X[index], 0.13, TILE_Z), mat)
	_tiles.append(glow)
	_tile_mats.append(mat)
	EventKit.symbol(base, index, Vector3(0, 0.12, 0), 1.6, 0.4)


func _build_drum() -> void:
	_drum = Node3D.new()
	_drum.position = DRUM_SPOT
	add_child(_drum)
	var wood := Deco.material(Color(0.42, 0.26, 0.14), 0.85, 0.25, 1.5)
	var skin := Deco.material(Color(0.85, 0.78, 0.62), 0.9, 0.1, 1.0)
	Deco.cylinder(_drum, 1.3, 1.3, 1.5, Vector3(0, 0.9, 0), wood, Vector3.ZERO, 20)
	Deco.cylinder(_drum, 1.32, 1.32, 0.06, Vector3(0, 1.66, 0), skin, Vector3.ZERO, 20)
	for k: int in 8:
		var a: float = TAU * k / 8.0
		Deco.segment(_drum, Vector3(cos(a) * 1.32, 0.2, sin(a) * 1.32), Vector3(cos(a + 0.4) * 1.32, 1.6, sin(a + 0.4) * 1.32),
				0.04, 0.04, Fx.flat_material(Color(0.8, 0.75, 0.6)))


func _update_label() -> void:
	var rounds: int = _config.drum_rounds.size()
	var lives: int = _config.drum_mistakes - _mistakes
	var text: String = "Ronda %d/%d · Vidas: %d" % [mini(_round, rounds), rounds, lives]
	if _phase == Phase.ANSWER:
		text += " · ¡Te toca! (%d/%d)" % [_step, _sequence.size()]
	elif _phase == Phase.SHOWING:
		text += " · Escuchá..."
	_label.text = text


func _next_round(wait: float) -> void:
	_round += 1
	_phase = Phase.PAUSE
	var length: int = _config.drum_rounds[_round - 1]
	_sequence.clear()
	for i: int in length:
		_sequence.append(_rng.randi_range(0, TILE_X.size() - 1))
	_update_label()
	await get_tree().create_timer(wait).timeout
	_show_sequence()


func _show_sequence() -> void:
	_showing += 1
	var mine: int = _showing
	if _phase in [Phase.DONE, Phase.ANSWER] or not is_inside_tree():
		return
	_phase = Phase.SHOWING
	_update_label()
	for index: int in _sequence:
		_beat(index)
		await get_tree().create_timer(_config.drum_beat_time).timeout
		if _phase == Phase.DONE or not is_inside_tree() or mine != _showing:
			return
	_phase = Phase.ANSWER
	_step = 0
	_answer_left = _config.drum_answer_time
	_standing.clear()
	# Los que ya están parados en una baldosa tienen que salir y volver a entrar.
	for player: PlayerCharacter in EventKit.standing_players(get_tree()):
		_standing[player] = _tile_under(player.global_position)
	_update_label()


## Un golpe del Bombo: suena y se prende la baldosa.
func _beat(index: int) -> void:
	Sound.play("drum", 0.0, 0.0)
	var squash: Tween = _drum.create_tween()
	_drum.scale = Vector3(1.08, 0.9, 1.08)
	squash.tween_property(_drum, "scale", Vector3.ONE, 0.2)
	_flash(index, EventKit.SYMBOL_COLORS[index])


func _flash(index: int, color: Color) -> void:
	var mat: StandardMaterial3D = _tile_mats[index]
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.0
	var fade: Tween = create_tween()
	fade.tween_interval(_config.drum_beat_time * 0.55)
	fade.tween_callback(func() -> void:
		mat.albedo_color = EventKit.SYMBOL_COLORS[index].darkened(0.55)
		mat.emission_enabled = false)


func _tile_under(at: Vector3) -> int:
	if absf(at.z - TILE_Z) > TILE_SIZE * 0.5:
		return -1
	for i: int in TILE_X.size():
		if absf(at.x - TILE_X[i]) <= TILE_SIZE * 0.5:
			return i
	return -1


func _process(delta: float) -> void:
	if _phase != Phase.ANSWER:
		return
	_answer_left -= delta
	if Net.is_client:
		return  # las pisadas las cuenta el anfitrión
	if _answer_left <= 0.0:
		Net.room.order(self, &"_mistake", ["¡Muy lento!"])
		return
	for player: PlayerCharacter in EventKit.standing_players(get_tree()):
		var tile: int = _tile_under(player.global_position)
		var before: int = _standing.get(player, -1)
		_standing[player] = tile
		if tile >= 0 and tile != before:
			Net.room.order(self, &"step_on", [tile, _step])
			if _phase != Phase.ANSWER:
				return


## Online: si acá todavía se estaba mostrando la secuencia, se corta y se pasa a responder.
func step_on(tile: int, step: int) -> void:
	if Net.is_client and _phase != Phase.DONE:
		_showing += 1
		_phase = Phase.ANSWER
		_step = step
	press(tile)


## Alguien pisó la baldosa `tile` (público para los tests).
func press(tile: int) -> void:
	if _phase != Phase.ANSWER:
		return
	if tile != _sequence[_step]:
		_flash(tile, Color(1.0, 0.45, 0.45))
		_mistake("¡Ese no era!")
		return
	Sound.play("drum", -4.0, 0.0)
	_flash(tile, EventKit.SYMBOL_COLORS[tile])
	_step += 1
	_answer_left = _config.drum_answer_time
	_update_label()
	if _step < _sequence.size():
		return
	if _round >= _config.drum_rounds.size():
		_finish(true)
		return
	Events.floating_text_requested.emit(DRUM_SPOT + Vector3.UP * 2.6, "¡Bien ahí!", Color(0.9, 0.95, 1.0))
	_next_round(1.2)


func _mistake(text: String) -> void:
	if _phase == Phase.DONE:
		return
	_mistakes += 1
	Sound.play("ui_error")
	Events.camera_shake_requested.emit(0.2)
	Events.floating_text_requested.emit(DRUM_SPOT + Vector3.UP * 2.6, text, Color(1.0, 0.55, 0.55))
	if _mistakes >= _config.drum_mistakes:
		_finish(false)
		return
	# Se repite la misma secuencia.
	_phase = Phase.PAUSE
	_update_label()
	await get_tree().create_timer(1.4).timeout
	_show_sequence()


func _finish(won: bool) -> void:
	_phase = Phase.DONE
	_label.text = "¡El Bombo está contento!" if won else "El Bombo se aburrió..."
	resolved.emit(won)
