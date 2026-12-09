class_name FakerEvent
extends Node3D
## Desafío "El enemigo correcto" (GDD, ideas de eventos; 2026-12-09): entre un grupo de
## Talinorteanos cegados hay uno que está consciente y finge para que no lo descubran. Si lo
## matás, se pierde. Si bajás a todos los demás y él sigue vivo, se presenta y te da un objeto.
## Pistas: sus golpes no hacen daño (pega "de mentira") y cada tanto susurra "psst...".

signal resolved(won: bool, bonus_item: bool)

const PSST: Array[String] = ["psst...", "(no me pegues...)", "psst, soy yo...", "(¡ay, casi!)"]

var _faker: Enemy
var _real: Array[Enemy] = []
var _clue_left: float = 2.0
var _config: StageRoomsConfig
var _rng: RandomNumberGenerator
var _done: bool = false
var _label: Label


static func spawn_list(spec: String) -> Array[StringName]:
	var out: Array[StringName] = []
	for part: String in spec.split(",", false):
		var bits: PackedStringArray = part.strip_edges().split(":")
		var count: int = int(bits[1]) if bits.size() > 1 else 1
		for i: int in count:
			out.append(StringName(bits[0].strip_edges()))
	return out


static func spawn_enemy(parent: Node3D, id: StringName, at: Vector3) -> Enemy:
	var enemy: Enemy = load("res://scenes/enemies/%s.tscn" % id).instantiate()
	enemy.position = at
	enemy.drops_gold = false
	parent.add_child(enemy)
	return enemy


func setup(config: StageRoomsConfig, rng: RandomNumberGenerator) -> void:
	_config = config
	_rng = rng
	var ids: Array[StringName] = spawn_list(config.faker_group)
	# El que finge es uno de los Talinorteanos (no el hondero).
	var candidates: Array[int] = []
	for i: int in ids.size():
		if ids[i] == &"talinorteano_cegado":
			candidates.append(i)
	var faker_index: int = candidates[rng.randi_range(0, candidates.size() - 1)] if not candidates.is_empty() else 0
	for i: int in ids.size():
		var angle: float = TAU * i / ids.size() + rng.randf_range(-0.2, 0.2)
		var at := Vector3(cos(angle) * 5.5, 0, -3.0 + sin(angle) * 4.0)
		var enemy: Enemy
		if i == faker_index:
			enemy = load("res://scenes/enemies/%s.tscn" % ids[i]).instantiate()
			enemy.position = at
			enemy.drops_gold = false
			# Pega de mentira: sus golpes no hacen nada.
			enemy.damage_multiplier = 0.0
			add_child(enemy)
			_faker = enemy
			enemy.died.connect(_on_faker_died)
		else:
			enemy = spawn_enemy(self, ids[i], at)
			_real.append(enemy)
			enemy.died.connect(_on_real_died.bind(enemy))
	EventKit.sign(self, "Uno de ellos está despierto y finge.\nNo lo mates.", Vector3(0, 3.2, -3.0))
	_label = EventKit.top_label(self)
	_update_label()


func _process(delta: float) -> void:
	if _done or not is_instance_valid(_faker) or _faker.health.is_dead:
		return
	_clue_left -= delta
	if _clue_left <= 0.0:
		_clue_left = _rng.randf_range(_config.faker_clue_interval.x, _config.faker_clue_interval.y)
		Events.floating_text_requested.emit(_faker.global_position + Vector3.UP * 2.3,
				PSST[_rng.randi_range(0, PSST.size() - 1)], Color(0.85, 0.92, 1.0))


func _alive_real() -> int:
	var count: int = 0
	for enemy: Enemy in _real:
		if is_instance_valid(enemy) and not enemy.health.is_dead:
			count += 1
	return count


func _update_label() -> void:
	_label.text = "Cegados que quedan: %d · Uno finge: ¡no lo mates!" % _alive_real()


func _on_real_died(_info: DamageInfo, _enemy: Enemy) -> void:
	if _done:
		return
	_update_label()
	if _alive_real() == 0:
		_done = true
		_label.text = "¡Lo encontraron!"
		if is_instance_valid(_faker):
			Events.floating_text_requested.emit(_faker.global_position + Vector3.UP * 2.4,
					"¡Gracias! Tomá, me lo afané de los Aguccis", Color(1.0, 0.85, 0.35))
			_faker.wake_and_flee()
		resolved.emit(true, true)


func _on_faker_died(_info: DamageInfo) -> void:
	if _done:
		return
	_done = true
	_label.text = "Era el que fingía..."
	Events.floating_text_requested.emit(_faker.global_position + Vector3.UP * 2.4,
			"¡Era yo, el bueno!", Color(1.0, 0.6, 0.5))
	# Los demás se dispersan.
	for enemy: Enemy in _real:
		if is_instance_valid(enemy) and not enemy.health.is_dead:
			enemy.wake_and_flee()
	resolved.emit(false, false)
