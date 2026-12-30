class_name BetEvent
extends Node3D
## Desafío "La apuesta del Croco" (2026-12-09): un timbero de Birig Bamba agarra la apuesta de
## cada jugador (`bet_amount`, o lo que tenga), esconde las monedas bajo una de 3 vasijas y las
## mezcla. El primer golpe a una vasija elige. Si acertaste, cada uno cobra su apuesta por
## `bet_payout`. Es el único desafío que da oro (excepción pedida por el grupo).

signal resolved(won: bool)

const SPOTS: Array[Vector3] = [Vector3(-4.5, 0, 3.0), Vector3(0, 0, 3.0), Vector3(4.5, 0, 3.0)]
const DEALER_SPOT := Vector3(0, 0, -1.0)

enum Phase { SHOWING, SHUFFLING, PICK, DONE }

## Lo que se le puede pedir desde otra compu (NetRoom).
const NET_METHODS: Array[StringName] = [&"pick"]
const NET_REACH := 50.0

var _config: StageRoomsConfig
var _rng: RandomNumberGenerator
var _phase: Phase = Phase.SHOWING
## Qué vasija tiene las monedas (índice en `_vases`).
var _prize: int = 0
var _vases: Array[EventTarget] = []
var _coins: Node3D
## Lo que apostó cada jugador (slot → oro).
var bets: Dictionary[int, int] = {}
var _label: Label


func setup(config: StageRoomsConfig, rng: RandomNumberGenerator) -> void:
	_config = config
	_rng = rng
	_build_dealer()
	for i: int in SPOTS.size():
		var vase := _build_vase(SPOTS[i])
		vase.hit.connect(_on_vase_hit.bind(vase))
		_vases.append(vase)
	_prize = rng.randi_range(0, SPOTS.size() - 1)
	_coins = _build_coins()
	_label = EventKit.top_label(self)
	_take_bets()
	_play()


func _take_bets() -> void:
	var total: int = 0
	for player: PlayerCharacter in EventKit.standing_players(get_tree()):
		if player.slot == null or bets.has(player.slot.index):
			continue
		var amount: int = mini(RunState.get_gold(player.slot.index), _config.bet_amount)
		bets[player.slot.index] = amount
		total += amount
		if amount > 0:
			RunState.add_gold(player.slot.index, -amount)
			Events.floating_text_requested.emit(player.global_position + Vector3.UP * 2.2, "-%d" % amount,
					Color(1.0, 0.85, 0.3))
	_label.text = "Apostaron %d de oro. Seguí la vasija con las monedas." % total


func _build_dealer() -> void:
	var dealer := Node3D.new()
	dealer.position = DEALER_SPOT
	add_child(dealer)
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.45
	capsule.height = 1.8
	body.mesh = capsule
	body.position.y = 0.9
	body.material_override = Fx.flat_material(Color(0.35, 0.45, 0.3))
	dealer.add_child(body)
	# Sombrero de timbero y una mesita.
	var felt := Fx.flat_material(Color(0.2, 0.15, 0.12))
	Deco.cylinder(dealer, 0.55, 0.55, 0.05, Vector3(0, 1.82, 0), felt, Vector3.ZERO, 16)
	Deco.cylinder(dealer, 0.3, 0.33, 0.35, Vector3(0, 2.0, 0), felt, Vector3.ZERO, 16)
	var name_tag := Label3D.new()
	name_tag.text = "El timbero"
	name_tag.font_size = 36
	name_tag.outline_size = 10
	name_tag.pixel_size = 0.012
	name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_tag.position.y = 2.7
	dealer.add_child(name_tag)


func _build_vase(at: Vector3) -> EventTarget:
	var target := EventTarget.new()
	target.radius = 0.7
	target.height = 1.4
	target.position = at
	target.active = false
	add_child(target)
	var clay := Deco.material(Color(0.62, 0.38, 0.24), 0.85, 0.2, 1.5)
	Deco.cylinder(target, 0.45, 0.4, 0.9, Vector3(0, 0.45, 0), clay, Vector3.ZERO, 16)
	Deco.cylinder(target, 0.28, 0.45, 0.25, Vector3(0, 1.02, 0), clay, Vector3.ZERO, 16)
	Deco.cylinder(target, 0.32, 0.32, 0.1, Vector3(0, 1.2, 0), clay, Vector3.ZERO, 16)
	return target


## Las monedas (dorado: oro y recompensa) que se ven antes de taparlas.
func _build_coins() -> Node3D:
	var pile := Node3D.new()
	add_child(pile)
	var gold := Fx.flat_material(Color(1.0, 0.8, 0.25), 1.2)
	for k: int in 5:
		Deco.cylinder(pile, 0.18, 0.18, 0.05, Vector3(sin(k * 1.7) * 0.12, 0.03 + k * 0.05, cos(k * 1.7) * 0.12), gold,
				Vector3.ZERO, 12)
	return pile


func _play() -> void:
	# Muestra dónde están las monedas: la vasija se levanta un rato.
	var vase: EventTarget = _vases[_prize]
	_coins.position = vase.position
	vase.position.y = 1.4
	await get_tree().create_timer(2.2).timeout
	if not is_inside_tree():
		return
	var drop: Tween = create_tween()
	drop.tween_property(vase, "position:y", 0.0, 0.25)
	await drop.finished
	_coins.visible = false
	_phase = Phase.SHUFFLING
	_label.text = "¡Ojo que mezcla!"
	await get_tree().create_timer(0.4).timeout
	for i: int in _config.bet_swaps:
		if not is_inside_tree():
			return
		var t: float = float(i) / maxf(_config.bet_swaps - 1, 1)
		var time: float = lerpf(_config.bet_swap_time.x, _config.bet_swap_time.y, t)
		await _swap(_rng.randi_range(0, 2), time)
	if _phase == Phase.DONE:
		return
	_phase = Phase.PICK
	_label.text = "¿Dónde están las monedas? Pegale a una vasija."
	for target: EventTarget in _vases:
		target.active = true


## Cambia de lugar dos vasijas, una por arriba y la otra por abajo (en profundidad).
func _swap(first: int, time: float) -> void:
	var a: EventTarget = _vases[first]
	var b: EventTarget = _vases[(first + 1 + _rng.randi_range(0, 1)) % 3]
	var from_a: Vector3 = a.position
	var from_b: Vector3 = b.position
	var tween: Tween = create_tween().set_parallel()
	tween.tween_method(func(k: float) -> void:
		a.position = from_a.lerp(from_b, k) + Vector3(0, 0, -sin(k * PI) * 1.4)
		b.position = from_b.lerp(from_a, k) + Vector3(0, 0, sin(k * PI) * 1.4), 0.0, 1.0, time)
	Sound.play("swing", -8.0)
	await tween.finished
	a.position = from_b
	b.position = from_a


func _on_vase_hit(_by: Node3D, vase: EventTarget) -> void:
	if _phase == Phase.PICK:
		Net.room.do(self, &"pick", [_vases.find(vase)])


## Elige la vasija `index` (público para los tests).
func pick(index: int) -> bool:
	# Si lo dice el anfitrión vale aunque acá todavía esté terminando de mezclar.
	if _phase == Phase.DONE or (_phase != Phase.PICK and not Net.is_client):
		return false
	_phase = Phase.DONE
	for target: EventTarget in _vases:
		target.active = false
	var chosen: EventTarget = _vases[index]
	var lift: Tween = create_tween()
	lift.tween_property(chosen, "position:y", 1.4, 0.25)
	var won: bool = index == _prize
	if won:
		_coins.position = Vector3(chosen.position.x, 0, chosen.position.z)
		_coins.visible = true
		Sound.play("coin")
		for slot_index: int in bets:
			var payout: int = roundi(bets[slot_index] * _config.bet_payout)
			if payout > 0:
				RunState.add_gold(slot_index, payout)
		_label.text = "¡Acertaron! Cobran el doble."
	else:
		var real: EventTarget = _vases[_prize]
		var reveal: Tween = create_tween()
		reveal.tween_interval(0.6)
		reveal.tween_property(real, "position:y", 1.4, 0.25)
		_coins.position = Vector3(real.position.x, 0, real.position.z)
		reveal.tween_callback(func() -> void: _coins.visible = true)
		Sound.play("ui_error")
		_label.text = "Nada... el timbero se queda con todo."
	resolved.emit(won)
	return true
