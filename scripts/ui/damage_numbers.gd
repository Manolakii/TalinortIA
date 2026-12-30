class_name DamageNumbers
extends Node3D
## Números de daño, con un pool de Label3D (no se crean nodos por golpe). Las frases van en FloatingPhrases.

const POOL_SIZE := 48
const RISE := 1.1
const LIFETIME := 0.75

const COLOR_ENEMY_HIT := Color(1.0, 1.0, 1.0)
## Cálido pero no dorado (el dorado es del oro) ni amarillo (es de P4).
const COLOR_CRIT := Color(1.0, 0.88, 0.7)
const COLOR_PLAYER_HIT := Color(1.0, 0.55, 0.55)
const COLOR_AVOIDED := Color(0.75, 0.9, 1.0)
## Golpes seguidos al mismo objetivo: se escalonan hacia arriba.
const STACK_WINDOW := 0.35
const STACK_STEP := 0.45
const STACK_MAX := 4
## El daño continuo (golpes con la etiqueta &"tick") se suma y se muestra cada tanto.
const TICK_FLUSH := 0.3

var phrases: FloatingPhrases
var _pool: Array[Label3D] = []
var _tweens: Array[Tween] = []
## id del objetivo -> [último momento, cuántos seguidos]
var _recent: Dictionary = {}
var _next: int = 0
## id del objetivo -> {"target", "amount", "time", "color"}
var _ticks: Dictionary = {}


func _ready() -> void:
	add_to_group(&"damage_numbers")
	phrases = FloatingPhrases.new()
	add_child(phrases)
	for i: int in POOL_SIZE:
		var label := Label3D.new()
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.fixed_size = true
		label.pixel_size = 0.0011
		label.font_size = 40
		label.outline_size = 14
		label.outline_modulate = Color(0.05, 0.05, 0.08, 0.9)
		label.render_priority = 10
		label.outline_render_priority = 9
		label.visible = false
		add_child(label)
		_pool.append(label)
		_tweens.append(null)
	Events.hit_landed.connect(_on_hit_landed)
	Events.hit_avoided.connect(_on_hit_avoided)
	Events.floating_text_requested.connect(func(at: Vector3, text: String, color: Color) -> void:
		show_text(at, text, color))


## Un número (o un "¡!") sale en el mundo; una frase, en la pantalla. `who`: quién la dice, si es alguien.
func show_text(world_position: Vector3, text: String, color: Color, scale_factor: float = 1.0,
		who: Node3D = null) -> void:
	if is_phrase(text):
		phrases.show_phrase(text, world_position, color, scale_factor, who)
		return
	var index: int = _next
	var label: Label3D = _pool[index]
	_next = (_next + 1) % POOL_SIZE
	var tween: Tween = _tweens[index]
	if tween != null and tween.is_valid():
		tween.kill()
	label.text = text
	label.modulate = color
	label.outline_modulate.a = 0.9
	label.global_position = world_position + Vector3(randf_range(-0.55, 0.55), 0.0, 0.0)
	label.scale = Vector3.ONE * scale_factor * 1.5
	label.visible = true
	tween = create_tween()
	_tweens[index] = tween
	tween.set_parallel(true)
	tween.tween_property(label, "scale", Vector3.ONE * scale_factor, 0.12)
	tween.tween_property(label, "global_position:y", world_position.y + RISE, LIFETIME) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(label, "modulate:a", 0.0, LIFETIME * 0.4).set_delay(LIFETIME * 0.6)
	tween.tween_property(label, "outline_modulate:a", 0.0, LIFETIME * 0.4).set_delay(LIFETIME * 0.6)
	tween.chain().tween_callback(label.hide)


## "125", "80!", "+35 oro" y "¡!" no son frases.
static func is_phrase(text: String) -> bool:
	return text.length() > 3 and not text.trim_prefix("+").left(1).is_valid_int()


func _on_hit_landed(info: DamageInfo, target: Node3D) -> void:
	if not GameSettings.damage_numbers:
		return
	if info.has_tag(&"tick"):
		_accumulate_tick(info, target)
		return
	var amount: int = roundi(info.final_amount)
	if amount <= 0:
		return
	var above: Vector3 = target.global_position + Vector3.UP * (_height_of(target) \
			+ _stack_offset(target))
	if info.attacker_team == DamageInfo.Team.ENEMIES:
		show_text(above, str(amount), COLOR_PLAYER_HIT, 1.0)
	elif info.is_crit:
		show_text(above, "%d!" % amount, COLOR_CRIT, 1.45)
	else:
		show_text(above, str(amount), COLOR_ENEMY_HIT, 1.0)


func _on_hit_avoided(target: Node3D, text: String) -> void:
	show_text(target.global_position + Vector3.UP * _height_of(target), text, COLOR_AVOIDED, 0.9)


## Si un mismo objetivo recibe varios golpes seguidos, cada número sale un poco más arriba
## (con 4 jugadores se apilaban y no se leían).
func _stack_offset(target: Node3D) -> float:
	var now: float = Time.get_ticks_msec() / 1000.0
	var id: int = target.get_instance_id()
	var entry: Array = _recent.get(id, [0.0, 0])
	var count: int = entry[1] + 1 if now - float(entry[0]) < STACK_WINDOW else 0
	_recent[id] = [now, count % STACK_MAX]
	if _recent.size() > 64:
		_recent.clear()
	return (count % STACK_MAX) * STACK_STEP


func _height_of(target: Node3D) -> float:
	var combatant := target as Combatant
	if combatant != null and combatant.hurtbox != null:
		return combatant.hurtbox.height + 0.3
	return 2.0


func _accumulate_tick(info: DamageInfo, target: Node3D) -> void:
	var id: int = target.get_instance_id()
	if not _ticks.has(id):
		var color: Color = COLOR_PLAYER_HIT if info.attacker_team == DamageInfo.Team.ENEMIES 				else COLOR_ENEMY_HIT
		_ticks[id] = {"target": target, "amount": 0.0, "time": 0.0, "color": color}
	_ticks[id]["amount"] += info.final_amount


func _process(delta: float) -> void:
	for id: int in _ticks.keys():
		var entry: Dictionary = _ticks[id]
		entry["time"] += delta
		if entry["time"] < TICK_FLUSH:
			continue
		var target: Node3D = entry["target"] if is_instance_valid(entry["target"]) else null
		var amount: int = roundi(entry["amount"])
		if target != null and amount > 0:
			show_text(target.global_position + Vector3.UP * _height_of(target), str(amount),
					entry["color"], 1.0)
		_ticks.erase(id)
