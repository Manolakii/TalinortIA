class_name Enemy
extends Combatant
## Base de los enemigos: datos, cuerpo placeholder (colores apagados + contorno),
## aviso de ataque, muerte y estados que pueden imponer los jugadores.

const OUTLINE_SHADER: Shader = preload("res://assets/shaders/outline.gdshader")

@export var enemy_id: StringName = &"talinorteano_cegado"

const ENEMY_BULLET_COLOR := Color(0.85, 0.55, 1.0)
## Los de distancia retroceden a esta parte de su velocidad.
const RETREAT_SPEED := 0.6
## Afijos de élite (GDD, Élites).
const AFFIXES: Array[StringName] = [&"armored", &"fast", &"shadowy", &"explosive"]
const AFFIX_NAMES: Dictionary = {
	&"armored": "Blindado", &"fast": "Veloz", &"shadowy": "Sombrío", &"explosive": "Explosivo",
}
## Dorado = oro y recompensa (GDD, colores reservados): siempre con brillo y forma de rombo.
const BOUNTY_COLOR := Color(1.0, 0.78, 0.2)


var data: EnemyData
## Multiplicadores de vida y daño. Negativo = se calculan solos según la dificultad
## y la cantidad de jugadores (Scaling).
var health_multiplier: float = -1.0
var damage_multiplier: float = -1.0
var is_elite: bool = false
## Cuánto daño extra recibe mientras está vulnerable (el más alto que le pusieron).
var vulnerable_bonus: float = 0.0
## Quién le dio el último golpe (lo llena al morir; lo usan las mejoras de "rematar").
var last_hitter: Node3D
## Los invocados (por ejemplo, por un boss) no sueltan oro.
var drops_gold: bool = true
## Chance de soltar oro siendo común (-1 = la de la economía). El director la baja cuando hay
## más enemigos que la base, para que el oro de cada uno no dependa de cuántos juegan.
var gold_chance: float = -1.0
## Si siendo élite paga el oro de élite (los élites extra pagan como un común).
var elite_gold: bool = true
var affixes: Array[StringName] = []
## Lleva la Recompensa del Croco (rombo dorado).
var has_bounty: bool = false
## Despertó (Chamán muerto) y se va sin pelear.
var awake: bool = false
## Dormido (Laberinto de los Gronks): no hace nada hasta que lo despiertan.
var asleep: bool = false
## Esperando en su puesto (salas estilo Hades): quieto hasta que se acerca un jugador, le pegan o
## lo despierta un compañero.
var waiting: bool = false
var alert_radius: float = 8.0
var group_alert_radius: float = 5.0
## Entra caminando desde el borde (refuerzos): sin el "pop" de aparecer.
var arrives_walking: bool = false
signal alerted
## Si está puesto, va por este objetivo (por ejemplo, la carreta del evento).
var focus_target: Node3D = null
## Objetivos que ignora (si no, la carreta se lleva a todos los enemigos).
var ignored_targets: Array[Node3D] = []
signal woke_up
var facing: Vector3 = Vector3.FORWARD
var visual: Node3D
var telegraph: Telegraph
## Mientras está agarrado o volando (Revoleo de Tali), la IA no hace nada.
var is_controlled: bool = false
## Desde dónde viene el miedo (para escaparse hacia el otro lado).
var fear_origin: Vector3 = Vector3.ZERO

var _body_material: StandardMaterial3D
## Modelo 3D (si los datos tienen uno). Si no, la forma simple de siempre.
var model: EnemyModel
var _move_velocity: Vector3 = Vector3.ZERO
var _puddle_timer: float = 0.0
var _bounty_marker: MeshInstance3D


func _ready() -> void:
	data = Balance.get_enemy(enemy_id)
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 1 << 3  # enemies
	collision_mask = 1 | 512  # paredes y rocas
	add_to_group(&"enemies")
	if health_multiplier < 0.0:
		health_multiplier = Scaling.current_health_multiplier()
	if damage_multiplier < 0.0:
		damage_multiplier = Scaling.current_damage_multiplier()
	if is_elite:
		health_multiplier *= Balance.elite.health_multiplier
	_build_body()
	setup_combatant(DamageInfo.Team.ENEMIES, data.max_health * health_multiplier,
			data.body_radius, data.body_height, visual)
	register_flash_material(_body_material)
	_maybe_scenario_shield()
	telegraph = Telegraph.new()
	telegraph.name = "Telegraph"
	add_child(telegraph)
	if model != null:
		telegraph.started.connect(model.play_attack)
		hit_taken.connect(func(_info: DamageInfo) -> void: model.play_hit())
	died.connect(_on_died)
	status.effect_started.connect(_on_status_started)
	if is_elite:
		_build_elite_marks()
	if not waiting and not arrives_walking:
		_play_spawn()
	_maybe_bark()


func _physics_process(delta: float) -> void:
	if health.is_dead or is_controlled:
		return
	_age_time += delta
	if asleep:
		stop(delta)
		# Dormido en un puesto: si un jugador le pasa muy cerca, se despierta.
		if waiting and _player_within(SLEEPER_WAKE_RADIUS):
			wake_up()
			alert()
		return
	if waiting:
		stop(delta)
		_watch_for_players()
		visual.rotation.y = atan2(-facing.x, -facing.z)
		if model != null:
			model.update(0.0, delta)
		return
	if not combat_tick(delta):
		return
	if awake:
		_flee_awake(delta)
	else:
		_think(delta)
	if affixes.has(&"shadowy"):
		_drop_puddles(delta)
	if _bounty_marker != null:
		_bounty_marker.rotate_y(delta * 2.5)
	visual.rotation.y = atan2(-facing.x, -facing.z)
	if model != null:
		model.update(Vector2(velocity.x, velocity.z).length(), delta)
	_update_stun_pose(delta)


## IA de cada enemigo.
func _think(_delta: float) -> void:
	pass


# --- Élites ---

## Convierte a este enemigo en élite. Hay que llamarlo antes de agregarlo al árbol.
func make_elite(affix_count: int, rng: RandomNumberGenerator = null) -> void:
	is_elite = true
	var pool: Array[StringName] = AFFIXES.duplicate()
	affixes.clear()
	for i: int in mini(affix_count, pool.size()):
		var index: int = rng.randi_range(0, pool.size() - 1) if rng != null \
				else randi_range(0, pool.size() - 1)
		affixes.append(pool[index])
		pool.remove_at(index)


## Marca a este élite con la Recompensa del Croco.
func set_bounty() -> void:
	has_bounty = true
	if is_node_ready():
		_build_bounty_marker()


func _build_elite_marks() -> void:
	var names: Array[String] = []
	for affix: StringName in affixes:
		names.append(AFFIX_NAMES[affix])
	var label := Label3D.new()
	label.text = " · ".join(names)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = true
	label.pixel_size = 0.0009
	label.font_size = 30
	label.outline_size = 10
	label.outline_modulate = Color(0.05, 0.05, 0.08, 0.9)
	label.position.y = data.body_height * Balance.elite.scale + 0.5
	add_child(label)
	# Brillo de borde: se distingue de los comunes.
	var rim_materials: Array[StandardMaterial3D] = [_body_material]
	if model != null:
		rim_materials = model.materials
	for material: StandardMaterial3D in rim_materials:
		material.rim_enabled = true
		material.rim = 0.8
		material.rim_tint = 0.2
	if has_bounty:
		_build_bounty_marker()


func _build_bounty_marker() -> void:
	if _bounty_marker != null:
		return
	_bounty_marker = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 0.6
	_bounty_marker.mesh = box
	_bounty_marker.rotation = Vector3(PI * 0.25, 0.0, PI * 0.25)
	_bounty_marker.position.y = data.body_height * body_scale() + 1.5
	_bounty_marker.material_override = Fx.flat_material(BOUNTY_COLOR, 2.5)
	_bounty_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bounty_marker)


func _drop_puddles(delta: float) -> void:
	_puddle_timer -= delta
	if _puddle_timer > 0.0 or _move_velocity.length() < 0.5:
		return
	_puddle_timer = Balance.elite.puddle_interval
	var puddle := ShadowZone.new()
	puddle.radius = Balance.elite.puddle_radius
	puddle.slow_time = 0.3
	puddle.lifetime = Balance.elite.puddle_duration
	get_parent().add_child(puddle)
	puddle.global_position = Vector3(global_position.x, 0.0, global_position.z)


## Paga la Recompensa si lo mató el Croco.
func _pay_bounty(info: DamageInfo) -> void:
	if not has_bounty or not is_instance_valid(info.attacker):
		return
	var killer := info.attacker as PlayerCharacter
	if killer == null or not (killer.kit is CrocoKit):
		return
	var gold: int = roundi(Balance.economy.croco_bounty_gold * (1.0 + 0.15 * MetaProgress.level(&"croco_recompensa")))
	RunState.add_gold(killer.slot.index, gold)
	if killer.kit.has_upgrade(&"croco_recompensa_cura"):
		killer.health.heal(killer.kit.upgrade_value(&"croco_recompensa_cura"))
	Events.floating_text_requested.emit(global_position + Vector3.UP * 3.0,
			"+%d oro" % gold, BOUNTY_COLOR)


# --- Ayudas para la IA ---

## Tiempos de ataque según la dificultad (en Difícil avisan y atacan más rápido).
func windup_time() -> float:
	return data.windup * Scaling.current_windup()


func recovery_time() -> float:
	return data.recovery * Scaling.current_attack_pace() * _rooted_pace()


func attack_interval_time() -> float:
	return data.attack_interval * Scaling.current_attack_pace() * _rooted_pace()


## Enraizado (Floración de Champaka, 2026-12-03): ataca más lento (los tiempos entre ataques se estiran).
func _rooted_pace() -> float:
	return 1.0 / (1.0 - _root_data().root_attack_slow) if status.has(StatusEffects.ROOTED) else 1.0


## Números del enraizado (están en el kit de Champaka).
static func _root_data() -> ChampakaKitData:
	return Balance.get_character(&"champaka").kit_data as ChampakaKitData


## Recibe `bonus` más de daño por `seconds` (si ya tenía uno más alto, se queda con ese).
func make_vulnerable(bonus: float, seconds: float) -> void:
	if not status.has(StatusEffects.VULNERABLE):
		vulnerable_bonus = 0.0
	vulnerable_bonus = maxf(vulnerable_bonus, bonus)
	status.apply(StatusEffects.VULNERABLE, seconds)


## Velocidad con modificadores: dificultad, élite Veloz, aura del Chamán.
func speed_multiplier() -> float:
	var multiplier: float = Scaling.current_enemy_speed()
	if affixes.has(&"fast"):
		multiplier *= Balance.elite.fast_speed_multiplier
	if status.has(StatusEffects.SHADOW_HASTE):
		multiplier *= 1.0 + Balance.get_enemy(&"chaman_sombra").aura_speed_bonus
	if status.has(StatusEffects.SLOW):
		multiplier *= 0.8
	if status.has(StatusEffects.ROOTED):
		multiplier *= 1.0 - _root_data().root_slow
	return multiplier


## Un golpe de este enemigo, con el daño escalado por la dificultad.
func make_attack(amount_multiplier: float = 1.0) -> DamageInfo:
	var info := DamageInfo.new()
	info.amount = data.damage * damage_multiplier * amount_multiplier
	# Enraizado (Floración de Champaka): pega menos.
	if status.has(StatusEffects.ROOTED):
		info.amount *= 1.0 - _root_data().root_damage_reduction
	info.attacker = self
	info.attacker_team = DamageInfo.Team.ENEMIES
	info.origin = global_position
	info.knockback = data.attack_knockback
	info.hitstop = Balance.combat.hitstop_light
	return info


## Mantiene una distancia con el objetivo; `strafe` (-1 a 1) lo hace moverse de costado.
func keep_distance(target: Node3D, preferred: float, delta: float, strafe: float = 0.0) -> void:
	var to_target: Vector3 = flat_direction_to(target.global_position)
	var distance: float = flat_distance_to(target.global_position)
	var side := Vector3(-to_target.z, 0.0, to_target.x) * strafe
	var radial := Vector3.ZERO
	if distance > preferred + 1.5:
		radial = to_target
	elif distance < preferred - 1.5:
		radial = -to_target
	var wanted: Vector3 = radial + side
	if wanted.length_squared() < 0.01:
		stop(delta)
		turn_towards(to_target, delta)
		return
	# Retroceden más lento de lo que avanzan: si los perseguís, los alcanzás.
	var speed: float = data.move_speed * speed_multiplier()
	if distance < preferred - 1.5:
		speed *= RETREAT_SPEED
	steer(wanted.normalized(), speed, delta)
	turn_towards(to_target, delta)


## Pool compartido de proyectiles enemigos.
func enemy_projectiles() -> ProjectilePool:
	var pool := get_tree().get_first_node_in_group(&"enemy_projectiles") as ProjectilePool
	if pool == null:
		pool = ProjectilePool.new()
		pool.name = "EnemyProjectiles"
		pool.add_to_group(&"enemy_projectiles")
		get_tree().root.add_child(pool)
		var mesh := SphereMesh.new()
		mesh.radius = 0.16
		mesh.height = 0.32
		pool.setup(mesh, Fx.flat_material(ENEMY_BULLET_COLOR, 2.0), 32)
	return pool


func facing_angle() -> float:
	return atan2(-facing.x, -facing.z)

## El objetivo más cercano del lado de los jugadores (jugadores, compañeros, señuelos), o null.
## Los nodos del grupo "enemy_targets" implementan can_be_targeted_by_enemies() y target_priority().
func nearest_target() -> Node3D:
	if status.has(StatusEffects.CONFUSED):
		return _nearest_other_enemy()
	if is_instance_valid(focus_target) and focus_target.can_be_targeted_by_enemies():
		return focus_target
	var best: Node3D = null
	var best_score: float = INF
	for node: Node in get_tree().get_nodes_in_group(&"enemy_targets"):
		var target := node as Node3D
		if target == null or not target.can_be_targeted_by_enemies() or ignored_targets.has(target):
			continue
		var score: float = flat_distance_to(target.global_position) * target.target_priority()
		if score < best_score:
			best_score = score
			best = target
	return best


func flat_distance_to(point: Vector3) -> float:
	return Vector2(global_position.x - point.x, global_position.z - point.z).length()


func flat_direction_to(point: Vector3) -> Vector3:
	var d := Vector3(point.x - global_position.x, 0.0, point.z - global_position.z)
	return d.normalized() if d.length_squared() > 0.0001 else facing


## Se mueve hacia `direction` a `speed`, girando de a poco y separándose de los demás.
func steer(direction: Vector3, speed: float, delta: float) -> void:
	var wanted: Vector3 = _navigate((direction + _separation() * 1.2).normalized()) * speed \
			if direction != Vector3.ZERO else Vector3.ZERO
	_move_velocity = _move_velocity.move_toward(wanted, 20.0 * delta)
	if wanted != Vector3.ZERO:
		turn_towards(wanted.normalized(), delta)
	move_with_knockback(_move_velocity)


## Esquiva agujeros, agua y paredes de la sala, y busca los puentes (RoomNav).
func _navigate(direction: Vector3) -> Vector3:
	var side: float = 1.0 if get_instance_id() % 2 == 0 else -1.0
	return RoomNav.adjust(self, direction, side)


func stop(delta: float) -> void:
	_move_velocity = _move_velocity.move_toward(Vector3.ZERO, 25.0 * delta)
	move_with_knockback(_move_velocity)


func turn_towards(direction: Vector3, delta: float) -> void:
	var current: float = atan2(-facing.x, -facing.z)
	var target: float = atan2(-direction.x, -direction.z)
	var angle: float = rotate_toward(current, target, data.turn_speed * delta)
	facing = Vector3(-sin(angle), 0.0, -cos(angle))


func _separation() -> Vector3:
	var push := Vector3.ZERO
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		if node == self:
			continue
		var other := node as Node3D
		var away := Vector3(global_position.x - other.global_position.x, 0.0,
				global_position.z - other.global_position.z)
		var d: float = away.length()
		if d > 0.001 and d < data.separation_radius:
			push += away / d * (1.0 - d / data.separation_radius)
	return push


func is_targetable() -> bool:
	return super.is_targetable() and not is_controlled and not awake


## Escenarios avanzados: a veces aparece con escudo (pedido del grupo). El boss no.
func _maybe_scenario_shield() -> void:
	if is_in_group(&"boss") or self is GronkGigante or RunState.enemy_shield_chance <= 0.0:
		return
	if Combat.rng.randf() < RunState.enemy_shield_chance:
		health.add_shield(health.max_health * RunState.enemy_shield_ratio)


## Blindado: recibe menos de frente. Marcado (Golpe Guía): recibe más.
func _modify_incoming(info: DamageInfo) -> void:
	# Diente del Gronk Gigante (objeto especial): +20% contra élites y bosses.
	var hitter := info.attacker as PlayerCharacter if is_instance_valid(info.attacker) else null
	if hitter != null and hitter.slot != null and (is_elite or is_in_group(&"boss")) 			and RunState.has_special(hitter.slot.index, &"diente_gronk"):
		info.amount *= 1.2
	if hitter != null and hitter.item_effects != null and not info.has_tag(&"proc"):
		info.amount *= hitter.item_effects.damage_bonus_against(self)
	# Ojo de cazador (mejora del Croco): más daño al élite con Recompensa.
	if has_bounty and hitter != null and hitter.kit is CrocoKit:
		info.amount *= 1.0 + hitter.kit.upgrade_value(&"croco_ojo_cazador")
	if status.has(StatusEffects.VULNERABLE) and info.attacker_team == DamageInfo.Team.PLAYERS:
		info.amount *= 1.0 + vulnerable_bonus
	if status.has(StatusEffects.MARKED) and info.attacker_team == DamageInfo.Team.PLAYERS \
			and not info.has_tag(&"guide"):
		info.amount *= 1.15
	if not affixes.has(&"armored") or info.attacker_team != DamageInfo.Team.PLAYERS:
		return
	var from := Vector3(info.origin.x - global_position.x, 0.0, info.origin.z - global_position.z)
	if from.length_squared() < 0.01:
		return
	if facing.angle_to(from) <= deg_to_rad(Balance.elite.armored_front_angle_deg) * 0.5:
		info.amount *= Balance.elite.armored_front_damage


## El Chamán murió: despierta, deja de pelear y se va (en la Fase 5 da oro).
func wake_and_flee() -> void:
	awake = true
	telegraph.hide_telegraph()
	remove_from_group(&"enemies")
	Events.floating_text_requested.emit(global_position + Vector3.UP * 2.4, "¡Desperté!",
			Color(0.85, 0.95, 1.0))
	Events.enemy_died.emit(self)
	get_tree().create_timer(2.5, false).timeout.connect(queue_free)


func _flee_awake(delta: float) -> void:
	var target: Node3D = nearest_target()
	var away: Vector3 = -flat_direction_to(target.global_position) if target != null else facing
	steer(away, data.move_speed * 1.3, delta)
	var fade: float = clampf(visual.scale.x - delta * 0.35, 0.05, 1.0)
	visual.scale = Vector3.ONE * fade


## El tercer zarpazo de Tali "levanta un poco" a los enemigos.
## Se despierta (por ruido o porque le pegaron).
func wake_up() -> void:
	if not asleep:
		return
	asleep = false
	visual.rotation.z = 0.0
	Dialogue.say("gronk_despierto" if enemy_id == &"gronk" else "cegados",
			global_position + Vector3.UP * 3.0, Color(1.0, 0.6, 0.4))
	woke_up.emit()


const SLEEPER_WAKE_RADIUS := 3.5


func _player_within(distance: float) -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerCharacter
		if player != null and player.can_be_targeted_by_enemies() and flat_distance_to(player.global_position) <= distance:
			return true
	return false


## Esperando: si un jugador se acerca, se despierta.
func _watch_for_players() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerCharacter
		if player != null and player.can_be_targeted_by_enemies() and flat_distance_to(player.global_position) <= alert_radius:
			alert()
			return


## Deja de esperar y despierta a los compañeros cercanos.
func alert() -> void:
	if not waiting:
		return
	waiting = false
	Events.floating_text_requested.emit(global_position + Vector3.UP * 2.6, "¡!", Color(1.0, 0.55, 0.3))
	alerted.emit()
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var other := node as Enemy
		if other != null and other != self and other.waiting \
				and flat_distance_to(other.global_position) <= group_alert_radius:
			other.alert()


func _after_hit(info: DamageInfo) -> void:
	wake_up()
	alert()
	if info.has_tag(&"launch"):
		# "launch_high" (cuarto golpe del Maestro): lo levanta bien alto y cae en el mismo lugar.
		var high: bool = info.has_tag(&"launch_high")
		var tween: Tween = create_tween()
		tween.tween_property(visual, "position:y", 1.6 if high else 0.7, 0.22 if high else 0.14).set_ease(Tween.EASE_OUT)
		tween.tween_property(visual, "position:y", 0.0, 0.3 if high else 0.22).set_ease(Tween.EASE_IN)


## ¿Está por pegarle a este punto? (lo usa la IA del compañero para esquivar avisos)
func threatens(point: Vector3) -> bool:
	return telegraph != null and telegraph.contains(point)


# --- Agarrado y lanzado (Revoleo) ---

func set_controlled(value: bool) -> void:
	is_controlled = value
	telegraph.hide_telegraph()
	_on_interrupted()


# --- Estados ---

func _on_status_started(effect: StringName) -> void:
	if effect == StatusEffects.STUN or effect == StatusEffects.FEAR:
		telegraph.hide_telegraph()
		_on_interrupted()


## Se cortó lo que estaba haciendo (aturdido, asustado, agarrado).
func _on_interrupted() -> void:
	pass


func _update_stun_pose(delta: float) -> void:
	var stunned: bool = status.has(StatusEffects.STUN)
	var wobble: float = sin(Time.get_ticks_msec() * 0.012) * 0.25 if stunned else 0.0
	var target_tilt: float = 0.5 if stunned else 0.0
	visual.rotation.x = lerpf(visual.rotation.x, target_tilt, 1.0 - exp(-12.0 * delta))
	visual.rotation.z = lerpf(visual.rotation.z, wobble, 1.0 - exp(-12.0 * delta))


# --- Nacer y morir ---

func body_scale() -> float:
	return Balance.elite.scale if is_elite else 1.0


func _play_spawn() -> void:
	visual.scale = Vector3.ONE * 0.2
	var tween: Tween = create_tween()
	tween.tween_property(visual, "scale", Vector3.ONE * body_scale(), 0.3).set_trans(Tween.TRANS_BACK) \
			.set_ease(Tween.EASE_OUT)


func _on_died(info: DamageInfo) -> void:
	last_hitter = info.attacker if is_instance_valid(info.attacker) else null
	release_attack_slot()
	_pay_bounty(info)
	var killer := info.attacker as PlayerCharacter if is_instance_valid(info.attacker) else null
	if killer != null and RunState.has_special(killer.slot.index, &"espora_errante") and randf() < 0.1:
		var mushroom := HealMushroom.new()
		mushroom.heal_amount = Balance.economy.mushroom_heal
		mushroom.position = Vector3(global_position.x, 0, global_position.z)
		get_parent().add_child(mushroom)
	_drop_gold()
	if affixes.has(&"explosive"):
		var blast := EliteExplosion.new()
		get_parent().add_child(blast)
		blast.global_position = Vector3(global_position.x, 0.0, global_position.z)
		blast.setup(Balance.elite.explosion_radius, Balance.elite.explosion_delay,
				Balance.elite.explosion_damage * damage_multiplier)
	if _bounty_marker != null:
		_bounty_marker.queue_free()
		_bounty_marker = null
	telegraph.hide_telegraph()
	collision_layer = 0
	remove_from_group(&"enemies")
	Events.enemy_died.emit(self)
	var tween: Tween = create_tween()
	if model != null:
		model.play_death()
		tween.tween_interval(1.0)
	else:
		tween.tween_property(visual, "rotation:x", -1.45, 0.35).set_trans(Tween.TRANS_QUAD) \
				.set_ease(Tween.EASE_IN)
		tween.tween_interval(0.35)
	tween.tween_property(visual, "position:y", -1.2, 0.5)
	tween.tween_callback(queue_free)


## Oro para cada jugador (GDD): común 40% de chance, élite siempre.
func _drop_gold() -> void:
	if not drops_gold:
		return
	var economy: EconomyConfig = Balance.economy
	if is_elite and elite_gold:
		Loot.drop_for_all(get_parent(), global_position, economy.elite_gold)
	else:
		var chance: float = gold_chance if gold_chance >= 0.0 else economy.common_drop_chance
		Loot.drop_for_all(get_parent(), global_position, economy.common_gold, chance)


func _build_body() -> void:
	visual = Node3D.new()
	visual.name = "Visual"
	add_child(visual)

	var shape := CapsuleShape3D.new()
	shape.height = data.body_height
	shape.radius = data.body_radius
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = data.body_height * 0.5
	add_child(collision)

	if data.model_path != "" and _build_model():
		# Los detalles de la forma simple se arman igual (algunos ataques los usan), pero los
		# que van pegados al cuerpo se esconden si el modelo ya los tiene.
		_build_extras()
		if not data.model_keep_extras:
			for child: Node in visual.get_children():
				if child != model and child is Node3D:
					(child as Node3D).visible = false
		return
	var body := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.height = data.body_height
	mesh.radius = data.body_radius
	body.mesh = mesh
	body.position.y = data.body_height * 0.5
	_body_material = _make_material(data.body_color)
	body.material_override = _body_material
	visual.add_child(body)
	_build_extras()


func has_model() -> bool:
	return model != null


func _build_model() -> bool:
	model = EnemyModel.new()
	visual.add_child(model)
	if not model.setup(data) or model.materials.is_empty():
		model.queue_free()
		model = null
		return false
	_body_material = model.materials[0]
	for material: StandardMaterial3D in model.materials:
		# Lo que brilla solo (los ojos de los Gronks) no se apaga con el destello.
		if material != _body_material and not material.emission_enabled:
			register_flash_material(material)
	return true


## Cada enemigo agrega acá sus detalles (armas, vendas...).
func _build_extras() -> void:
	pass


func _make_material(color: Color, with_outline: bool = true) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	if with_outline:
		var outline := ShaderMaterial.new()
		outline.shader = OUTLINE_SHADER
		material.next_pass = outline
	return material


# --- Táctica cuerpo a cuerpo (pedido del grupo: que no sea solo ir para adelante y pegar) ---

## Cuántos enemigos tienen turno para atacar a cada objetivo (id del objetivo -> cantidad).
static var _attack_slots: Dictionary = {}

## "" (nada), "backstep" (retrocede), "strafe" (rodea) o "wait" (rodea esperando turno).
var tactic: StringName = &""
var _tactic_time: float = 0.0
var _strafe_sign: float = 1.0
var _slot_target_id: int = 0
var _weave_phase: float = randf() * TAU
var _age_time: float = 0.0


func _exit_tree() -> void:
	release_attack_slot()


## Pide turno para atacar a `target`. Los élites no esperan.
func take_attack_slot(target: Node3D) -> bool:
	var id: int = target.get_instance_id()
	if _slot_target_id == id:
		return true
	release_attack_slot()
	if is_elite:
		return true
	var used: int = _attack_slots.get(id, 0)
	if used >= Balance.difficulty.melee_attackers[RunState.difficulty]:
		return false
	_attack_slots[id] = used + 1
	_slot_target_id = id
	return true


func release_attack_slot() -> void:
	if _slot_target_id == 0:
		return
	var used: int = _attack_slots.get(_slot_target_id, 0)
	if used <= 1:
		_attack_slots.erase(_slot_target_id)
	else:
		_attack_slots[_slot_target_id] = used - 1
	_slot_target_id = 0


## Después de pegar: retrocede un paso, rodea al jugador o vuelve directo a la carga.
func choose_reposition() -> void:
	release_attack_slot()
	var roll: float = randf()
	if roll < data.backstep_chance:
		start_tactic(&"backstep", randf_range(0.3, 0.45))
	elif roll < data.backstep_chance + data.strafe_chance:
		start_tactic(&"strafe", randf_range(0.5, 1.1))
	else:
		tactic = &""


func start_tactic(which: StringName, duration: float) -> void:
	tactic = which
	_tactic_time = duration
	_strafe_sign = -1.0 if randf() < 0.5 else 1.0


## Hace la táctica actual mirando al objetivo. Devuelve true mientras sigue ocupado.
func run_tactic(target: Node3D, delta: float) -> bool:
	if tactic == &"":
		return false
	_tactic_time -= delta
	if _tactic_time <= 0.0:
		tactic = &""
		return false
	var to_target: Vector3 = flat_direction_to(target.global_position)
	var side := Vector3(-to_target.z, 0.0, to_target.x) * _strafe_sign
	var speed: float = data.move_speed * speed_multiplier()
	match tactic:
		&"backstep":
			move_looking(-to_target, speed * 1.4, to_target, delta)
		&"strafe":
			move_looking((side + to_target * 0.15).normalized(), speed * 0.75, to_target, delta)
		&"wait":
			# Rodea a un par de metros, acomodándose a esa distancia, hasta que haya turno.
			var distance: float = flat_distance_to(target.global_position)
			var radial: float = clampf((distance - (data.attack_range + 1.6)) * 0.8, -1.0, 1.0)
			move_looking((side * 0.8 + to_target * radial).normalized(), speed * 0.6, to_target, delta)
	return true


## Hacia dónde ir para acercarse: de lejos zigzaguea un poco en vez de ir en línea recta.
func approach_direction(target: Node3D) -> Vector3:
	var to_target: Vector3 = flat_direction_to(target.global_position)
	if data.weave <= 0.0 or flat_distance_to(target.global_position) < 3.5:
		return to_target
	var side := Vector3(-to_target.z, 0.0, to_target.x)
	return (to_target + side * sin(_age_time * 2.2 + _weave_phase) * data.weave).normalized()


## Se mueve hacia `direction` pero mirando hacia `look` (para retroceder o rodear de frente).
func move_looking(direction: Vector3, speed: float, look: Vector3, delta: float) -> void:
	var wanted: Vector3 = _navigate((direction + _separation() * 1.2).normalized()) * speed
	_move_velocity = _move_velocity.move_toward(wanted, 20.0 * delta)
	turn_towards(look, delta)
	move_with_knockback(_move_velocity)


## Frases al aparecer (data/texts/dialogos.json): no todos hablan, así no se llena la pantalla.
const BARKS: Dictionary = {&"talinorteano_cegado": "cegados", &"hondero_cegado": "cegados",
		&"soldado_agucci": "soldados", &"tirador_agucci": "soldados", &"mimic": "mimic"}


func _maybe_bark() -> void:
	if not BARKS.has(enemy_id) or asleep:
		return
	var chance: float = 1.0 if enemy_id == &"mimic" else 0.2
	if randf() >= chance:
		return
	# Conectado a un método (no a una función anónima): si el enemigo se borra antes (cambio de
	# sala), la conexión se va con él y no tira error.
	get_tree().create_timer(randf_range(0.6, 2.5), false).timeout.connect(_bark)


func _bark() -> void:
	if not health.is_dead:
		Dialogue.say(BARKS[enemy_id], global_position + Vector3.UP * 2.6, Color(0.85, 0.8, 0.9))


# --- Confusión (Floración de Champaka): se pegan entre ellos ---

## A quién le pegan sus ataques: a los jugadores, o a los suyos si está confundido.
func attack_team() -> DamageInfo.Team:
	return DamageInfo.Team.ENEMIES if status.has(StatusEffects.CONFUSED) else DamageInfo.Team.PLAYERS


func _nearest_other_enemy() -> Node3D:
	var best: Node3D = null
	var best_distance: float = INF
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var other := node as Enemy
		if other == null or other == self or not other.is_targetable():
			continue
		var d: float = flat_distance_to(other.global_position)
		if d < best_distance:
			best_distance = d
			best = other
	return best


## Para que un enemigo confundido pueda apuntarle a otro como a un jugador.
func can_be_targeted_by_enemies() -> bool:
	return is_targetable()


func target_priority() -> float:
	return 1.0
