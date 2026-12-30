class_name BrazierEvent
extends Node3D
## Desafío "Braseros de sombra" (GDD, ideas de eventos; 2026-12-09): 4 braseros con fuego de
## sombra ciegan la sala. Hay que apagarlos (pegándoles) en el orden que muestra la piedra
## pintada del fondo. Si le pegás al que no va, se prenden todos de nuevo y salen cegados de las
## sombras. Con `brazier_mistakes` errores se pierde. Al apagar el último, los cegados se despiertan.

signal resolved(won: bool)

const SPOTS: Array[Vector3] = [Vector3(-11, 0, -1.5), Vector3(11, 0, -1.5), Vector3(-6.5, 0, 5.5), Vector3(6.5, 0, 5.5)]
const FLAME := Color(0.6, 0.3, 0.95)

## Lo que se le puede pedir desde otra compu (NetRoom).
const NET_METHODS: Array[StringName] = [&"hit_brazier"]
const NET_REACH := 50.0

var _config: StageRoomsConfig
var _order: Array[int] = []
var _step: int = 0
var _mistakes: int = 0
var _done: bool = false
var _flames: Array[Node3D] = []
var _targets: Array[EventTarget] = []
## Qué símbolo tiene cada brasero.
var _symbols: Array[int] = []
var _label: Label


func setup(config: StageRoomsConfig, rng: RandomNumberGenerator) -> void:
	_config = config
	_symbols = [0, 1, 2, 3]
	_shuffle(_symbols, rng)
	_order = [0, 1, 2, 3]
	_shuffle(_order, rng)
	for i: int in SPOTS.size():
		_build_brazier(i, SPOTS[i])
	EventKit.mural(self, _order, Vector3(0, 0, -5.0))
	for i: int in config.brazier_guards:
		FakerEvent.spawn_enemy(self, &"talinorteano_cegado", Vector3(rng.randf_range(-8, 8), 0, rng.randf_range(-3, 3)))
	EventKit.sign(self, "Apagá los braseros en el orden de la piedra.\nPegale al que va.", Vector3(0, 3.4, -1.5))
	_label = EventKit.top_label(self)
	_update_label()


static func _shuffle(list: Array[int], rng: RandomNumberGenerator) -> void:
	for i: int in range(list.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = list[i]
		list[i] = list[j]
		list[j] = tmp


func _build_brazier(index: int, at: Vector3) -> void:
	var stone := Deco.material(Color(0.45, 0.43, 0.4), 0.95, 0.2, 2.0)
	var iron := Fx.flat_material(Color(0.18, 0.17, 0.18))
	var target := EventTarget.new()
	target.radius = 0.8
	target.height = 2.0
	target.position = at
	add_child(target)
	target.hit.connect(func(_by: Node3D) -> void: Net.room.do(self, &"hit_brazier", [index]))
	_targets.append(target)
	Deco.cylinder(target, 0.45, 0.6, 1.0, Vector3(0, 0.5, 0), stone)
	Deco.cylinder(target, 0.75, 0.4, 0.35, Vector3(0, 1.15, 0), iron, Vector3.ZERO, 16)
	# Fuego de sombra: unas llamas violetas que tiemblan.
	var flame := Node3D.new()
	flame.position = Vector3(0, 1.35, 0)
	target.add_child(flame)
	var fire_mat := Fx.flat_material(FLAME, 3.0)
	for k: int in 3:
		var tongue := Deco.cylinder(flame, 0.0, 0.28 - k * 0.05, 0.9 - k * 0.15,
				Vector3(sin(k * 2.1) * 0.15, 0.4, cos(k * 2.1) * 0.15), fire_mat, Vector3.ZERO, 8)
		var wobble: Tween = tongue.create_tween().set_loops()
		wobble.tween_property(tongue, "scale", Vector3(1.1, 1.25, 1.1), 0.25 + k * 0.07)
		wobble.tween_property(tongue, "scale", Vector3(0.9, 0.85, 0.9), 0.25 + k * 0.07)
	var light := OmniLight3D.new()
	light.light_color = FLAME
	light.light_energy = 1.6
	light.omni_range = 5.0
	light.position.y = 0.6
	flame.add_child(light)
	_flames.append(flame)
	# El símbolo, en el piso adelante del brasero (se lee desde la cámara).
	EventKit.symbol(target, _symbols[index], Vector3(0, 0.06, 1.2), 1.1, 0.8)


func _update_label() -> void:
	_label.text = "Braseros apagados: %d/4 · Errores: %d/%d" % [_step, _mistakes, _config.brazier_mistakes]


func hit_brazier(index: int) -> bool:
	if _done or not _flames[index].visible:
		return false
	if _symbols[index] == _order[_step]:
		_flames[index].visible = false
		_targets[index].active = false
		Fx.ring_burst(self, _targets[index].global_position + Vector3.UP, 1.4, Color(0.8, 0.8, 0.85), 0.4)
		Sound.play("pickup")
		_step += 1
		_update_label()
		if _step >= _order.size():
			_win()
		return true
	# Error: se prenden todos y salen cegados de las sombras.
	_mistakes += 1
	_step = 0
	Sound.play("roar", -6.0)
	Events.camera_shake_requested.emit(0.3)
	Events.floating_text_requested.emit(_targets[index].global_position + Vector3.UP * 2.6, "¡Ese no!",
			Color(1.0, 0.55, 0.55))
	for i: int in _flames.size():
		_flames[i].visible = true
		_targets[i].active = true
	for i: int in _config.brazier_punish if not Net.is_client else 0:
		var at: Vector3 = _targets[index].global_position + Vector3(randf_range(-2, 2), 0, randf_range(1.5, 3))
		FakerEvent.spawn_enemy(self, &"talinorteano_cegado", at)
	_update_label()
	if _mistakes >= _config.brazier_mistakes:
		_done = true
		_label.text = "Las sombras ganaron esta vez..."
		resolved.emit(false)
	return true


func _win() -> void:
	_done = true
	_label.text = "¡Se rompió la ceguera!"
	for node: Node in find_children("*", "Enemy", true, false):
		var enemy := node as Enemy
		if is_instance_valid(enemy) and not enemy.health.is_dead:
			enemy.wake_and_flee()
	resolved.emit(true)
