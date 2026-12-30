class_name TaliKit
extends CharacterKit
## Tali, el Especial Superviviente (KITS_MVP.md). Dos estados:
##   Normal: débil y con suerte. Piedrazo, Llamado Salvaje, Tropezón.
##   Furia (10 s): una bestia. Zarpazos, Aplastón, Embestida. Recibe 30% menos de daño.
## La barra de Furia se llena al recibir daño (rápido) y al pegar (más lento); al 100%
## entra en Furia sola. Al terminar, Resaca: lento y sin esquiva, y la barra bloqueada.

## Rojo-ocre: el naranja está reservado para los avisos enemigos.
const FURY_COLOR := Color(0.6, 0.14, 0.06)
const BLEED_COLOR := Color(0.75, 0.12, 0.12)
const LUCK_TEXTS: Array[String] = ["¡Se resbaló!", "¡Le erró!", "¡Ni lo rozó!"]
const CALL_TEXTS: Array[String] = ["¡Pájaros!", "¡Bichos!", "¡UN GRONK!"]
const AURA_SHADER: Shader = preload("res://assets/shaders/fury_aura.gdshader")

## Duración total de la Furia actual (para la barra del HUD).
## Acelerador Espiritual (reliquia): Revoleo con giro.
const SPIN_MAX_TIME := 3.0
const SPIN_DPS := 60.0
const SPIN_TICK := 0.5
const SPIN_RADIUS := 2.6
## Impacto sucesivo: cuánto avanza el enemigo en cada rebote.
const TOSS_BOUNCE_DISTANCE := 2.5

var _fury_total: float = 10.0
var kd: TaliKitData
var in_fury: bool = false
## Barra de Furia, de 0 a 100.
var fury: float = 0.0
var call_cooldown: AbilityCooldown
var slam_cooldown: AbilityCooldown

var _fury_time: float = 0.0
## Pedido del grupo: si se transformó con la definitiva, tiene un Revoleo gratis (sin recargar
## la barra). Si la Furia llegó sola (por pegar o recibir), el Revoleo hay que cargarlo.
var _ult_fury: bool = false
## Racha de suerte: Piedrazos seguidos que acertaron. Suerte encadenada: Piedrazos con suerte que quedan.
var rock_streak: int = 0
var lucky_charges: int = 0
var free_toss: bool = false
var _lockout: float = 0.0
var _attack_timer: float = 0.0
var _combo_index: int = 0
var _combo_idle: float = 0.0
var _stumbling: bool = false
var _lucky_this_dodge: bool = false
var _charging: bool = false
var _charge_hit: Array[Node] = []
var _charge_previous: Vector3 = Vector3.ZERO
var _slam_tween: Tween
var _scale_tween: Tween
var _rocks: ProjectilePool
var _aura_material: ShaderMaterial


func _setup() -> void:
	kd = data.kit_data as TaliKitData
	dodge_cooldown = AbilityCooldown.new(kd.dodge_recharge, kd.dodge_charges)
	call_cooldown = AbilityCooldown.new(kd.call_cooldown)
	slam_cooldown = AbilityCooldown.new(kd.slam_cooldown)
	_build_rock_pool()
	_build_aura()


func _tick(delta: float) -> void:
	call_cooldown.tick(cd_delta(delta))
	slam_cooldown.tick(cd_delta(delta))
	_attack_timer -= delta
	_lockout = maxf(_lockout - delta, 0.0)
	if in_fury:
		_fury_time -= delta
		if _fury_time <= 0.0 and is_real():
			_exit_fury()
	if not player.is_in_action():
		_combo_idle += delta
		if _combo_idle > kd.claw_combo_reset:
			_combo_index = 0
	if _charging:
		_update_charge()
	if is_instance_valid(_spin_victim):
		_update_spin(delta)
	if not player.is_dodging():
		_stumbling = false
		_charging = false
	_update_aura()


func _handle_input() -> void:
	var input: PlayerInput = player.slot.input
	if in_fury:
		if player.has_buffered(PlayerInput.Action.ABILITY) and slam_cooldown.is_ready() \
				and can_start_skill():
			player.consume_buffered(PlayerInput.Action.ABILITY)
			act(&"skill", [&"_slam"])
		elif input.is_held(PlayerInput.Action.ATTACK) and player.can_act():
			act(&"_claw", [_combo_index])
	else:
		if player.has_buffered(PlayerInput.Action.ABILITY) and call_cooldown.is_ready() \
				and can_start_skill():
			player.consume_buffered(PlayerInput.Action.ABILITY)
			act(&"skill", [&"_wild_call"])
		elif input.is_held(PlayerInput.Action.ATTACK) and _attack_timer <= 0.0 and player.can_act():
			act(&"_throw_rock")


func _net_actions() -> Array[StringName]:
	return [&"_slam", &"_claw", &"_wild_call", &"_throw_rock", &"_launch_toss"]


func net_gauges() -> PackedFloat32Array:
	return [fury, 1.0 if in_fury else 0.0, _fury_time, _fury_total, _lockout]


## La Furia se copia del original: empieza y termina cuando él dice.
func set_net_gauges(values: PackedFloat32Array) -> void:
	if values.size() < 5:
		return
	if _must_follow(in_fury, values[1] > 0.5):
		if in_fury:
			_exit_fury()
		else:
			_enter_fury()
	fury = values[0]
	_fury_time = values[2]
	_fury_total = values[3]
	_lockout = values[4]


## Corta la recuperación del golpe común para arrancar una habilidad.
func _start_skill() -> void:
	cancel_scheduled()
	player.end_action()
	basic_recovery = false


# --- Esquiva: Tropezón (Normal) o Embestida (Furia) ---

func can_dodge() -> bool:
	return super.can_dodge() and not is_exhausted()


func do_dodge() -> void:
	dodge_cooldown.use()
	cancel_scheduled()
	_cancel_slam()
	if in_fury:
		_charging = true
		_charge_hit.clear()
		_charge_previous = player.global_position
		trail_fx(player.slot.color, kd.charge_width * 0.7, kd.charge_duration)
		player.start_dodge(dodge_direction(), kd.charge_distance, kd.charge_duration)
	else:
		_stumbling = true
		_lucky_this_dodge = false
		player.start_dodge(dodge_direction(), kd.stumble_distance * (1.0 + upgrade_value(&"tali_tropezon_largo")),
				kd.stumble_duration)


## Tropezón: si un ataque lo iba a impactar, lo esquiva de casualidad.
func on_blocked_by_invulnerability(info: DamageInfo) -> void:
	if not _stumbling or _lucky_this_dodge or info.attacker_team != DamageInfo.Team.ENEMIES:
		return
	_lucky_this_dodge = true
	add_fury(upgrade_value(&"tali_tropezon_furia", kd.lucky_dodge_fury))
	var attacker: Combatant = info.attacker as Combatant if is_instance_valid(info.attacker) else null
	if attacker is Enemy and attacker.is_targetable():
		(attacker as Enemy).impose(StatusEffects.STUN, kd.lucky_dodge_unbalance, player)
	_say("¡De casualidad!", Color(0.75, 0.9, 1.0))


## Embestida: tira al piso a todo lo que atraviesa.
func _update_charge() -> void:
	var now: Vector3 = player.global_position
	var targets: Array[Hurtbox] = CombatQuery.in_line(player.get_tree(), DamageInfo.Team.ENEMIES,
			_charge_previous, now + player.aim_direction * 0.4, kd.charge_width)
	for hurtbox: Hurtbox in targets:
		if _charge_hit.has(hurtbox.receiver):
			continue
		_charge_hit.append(hurtbox.receiver)
		var info: DamageInfo = Combat.make_hit(player, DamageInfo.Team.PLAYERS, 0.0, 0.0, 1.0)
		info.stun = kd.charge_knockdown
		info.knockback = 6.0
		info.hitstop = Balance.combat.hitstop_light
		info.shake = Balance.combat.shake_light
		info.mark_strong()
		# Empuja hacia el costado de la carga.
		var closest: Vector3 = Geometry3D.get_closest_point_to_segment(
				hurtbox.global_position, _charge_previous, now)
		info.origin = closest - (hurtbox.global_position - closest).normalized() * 0.1
		hurtbox.take_hit(info)
	_charge_previous = now


# --- Suerte y Furia ---

## Suerte: en Normal, 20% de que un ataque enemigo falle solo.
func try_avoid(info: DamageInfo) -> String:
	if in_fury or info.attacker_team != DamageInfo.Team.ENEMIES:
		return ""
	if Combat.roll(kd.luck_miss_chance + 0.04 * hero(&"tali_suerte")):
		return LUCK_TEXTS[Combat.rng.randi() % LUCK_TEXTS.size()]
	return ""


func _on_damage_taken(info: DamageInfo) -> void:
	if in_fury:
		return
	var multiplier: float = 1.0
	if _is_back_hit(info) or _is_surrounded():
		multiplier = kd.fury_bonus_multiplier
	add_fury(info.final_amount * kd.fury_per_damage_taken * multiplier * _fury_gain())


func _on_damage_dealt(info: DamageInfo, _target: Node3D) -> void:
	if not in_fury:
		add_fury(info.final_amount * kd.fury_per_damage_dealt * _fury_gain())


func add_fury(points: float) -> void:
	if in_fury or _lockout > 0.0 or points <= 0.0 or not is_real():
		return
	fury = minf(fury + points, 100.0)
	if fury >= 100.0:
		_enter_fury()


func is_exhausted() -> bool:
	return player.status.has(StatusEffects.EXHAUSTED)


func move_speed_multiplier() -> float:
	if is_exhausted():
		return kd.exhausted_speed_multiplier
	if in_fury and has_upgrade(&"tali_furia_veloz"):
		return 1.0 + upgrade_value(&"tali_furia_veloz")
	return 1.0


## `bonus`: segundos extra (con la definitiva dura más).
func _enter_fury(bonus: float = 0.0) -> void:
	in_fury = true
	fury = 100.0
	_lockout = 0.0
	_fury_time = _fury_duration() + bonus
	_fury_total = _fury_time
	_combo_index = 0
	_attack_timer = 0.0
	cancel_scheduled()
	player.end_action()
	player.status.clear(StatusEffects.EXHAUSTED)
	player.health.damage_taken_multiplier = kd.fury_damage_taken_multiplier
	_tween_scale(kd.fury_body_scale)
	# Modelo de la bestia (si hay) y rugido al transformarse.
	player.set_model_variant(&"furia")
	player.play_model_action(&"Roar", 0.5)
	_say("¡FURIA!", FURY_COLOR.lightened(0.3), 1.6)
	burst_fx(player.global_position, 4.0, FURY_COLOR, true)
	shake_camera(Balance.combat.shake_heavy * 0.7)


func _exit_fury() -> void:
	in_fury = false
	free_toss = false
	_ult_fury = false
	fury = 0.0
	_charging = false
	cancel_scheduled()
	_cancel_slam()
	player.end_action()
	player.health.damage_taken_multiplier = 1.0
	# Sin resaca (mejora, 2026-12-03): ni Agotado ni barra trabada.
	if not has_upgrade(&"tali_resaca_leve"):
		player.status.apply(StatusEffects.EXHAUSTED, maxf(kd.exhausted_duration - 0.5 * hero(&"tali_resaca"), 0.3))
		_lockout = kd.fury_lockout
	_tween_scale(1.0)
	player.set_model_variant(&"")
	_say("Resaca...", Color(0.75, 0.75, 0.8))


func _is_back_hit(info: DamageInfo) -> bool:
	var to_attacker := Vector3(info.origin.x - player.global_position.x, 0.0,
			info.origin.z - player.global_position.z)
	if to_attacker.length_squared() < 0.0001:
		return false
	return player.aim_direction.dot(to_attacker.normalized()) < -0.25


func _is_surrounded() -> bool:
	var count: int = 0
	for hurtbox: Hurtbox in CombatQuery.in_circle(player.get_tree(), DamageInfo.Team.ENEMIES,
			player.global_position, kd.surrounded_radius):
		count += 1
	return count >= kd.surrounded_count


# --- Normal: Piedrazo ---

func _throw_rock() -> void:
	Sound.play("swing", -12.0)
	_attack_timer = kd.rock_interval / attack_speed()
	# La piedra sale al toque: la animación tiene que soltarla rápido (~0,12 s).
	player.play_model_action(&"Throw", minf(_attack_timer, 0.35))
	player.start_action(0.18, 0.75)
	basic_recovery = true
	var spread: float = deg_to_rad(Combat.rng.randf_range(-kd.rock_spread_deg, kd.rock_spread_deg))
	if has_upgrade(&"tali_piedra_bumeran"):
		spread = 0.0  # Kit de Yole: sale derecha
	var direction: Vector3 = player.aim_direction.rotated(Vector3.UP, spread)
	var lucky: bool = Combat.roll(kd.lucky_shot_chance)
	# Racha de suerte: después de N aciertos seguidos, el siguiente sale con suerte.
	var streak_goal: int = int(upgrade_value(&"tali_racha_suerte"))
	if streak_goal > 0 and rock_streak >= streak_goal:
		lucky = true
		rock_streak = 0
	# Suerte encadenada: después de aturdir, los próximos salen con suerte.
	if lucky_charges > 0:
		lucky = true
		lucky_charges -= 1
	var info: DamageInfo = make_hit(kd.rock_damage, DamageInfo.Kind.BASIC)
	# El tiro de suerte siempre es crítico.
	if lucky and not info.is_crit:
		info.is_crit = true
		info.amount *= player.crit_multiplier()
		info.hitstop += Balance.combat.hitstop_crit_bonus
	info.is_melee = false
	info.knockback = 1.5
	if lucky:
		info.stun = kd.lucky_shot_stun
		info.shake = Balance.combat.shake_light
		info.tags.append(&"lucky_shot")
	var from: Vector3 = player.global_position + Vector3.UP * 1.1 + direction * 0.5
	info.tags.append(&"main_rock")
	_rocks.fire(from, direction, kd.rock_speed, kd.rock_range, kd.rock_radius, info,
			DamageInfo.Team.ENEMIES, _on_rock_hit, _on_rock_expire.bind(info))
	# Bolsa de Piedras (reliquia legendaria de Tali): 3 piedras en cono, cada una 15% más débil.
	# La del medio es la "principal" (la única que cuenta para las rachas de aciertos).
	if has_upgrade(&"tali_bolsa_piedras"):
		info.amount *= 1.0 - kd.bag_damage_penalty
		for side: float in [-1.0, 1.0]:
			var extra: DamageInfo = info.clone()
			extra.tags.erase(&"main_rock")
			extra.tags.append(&"side_rock")
			var side_dir: Vector3 = direction.rotated(Vector3.UP, deg_to_rad(kd.bag_cone_deg) * side)
			_rocks.fire(player.global_position + Vector3.UP * 1.1 + side_dir * 0.5, side_dir, kd.rock_speed,
					kd.rock_range, kd.rock_radius, extra, DamageInfo.Team.ENEMIES, _on_rock_hit)


## Piedra bumerán (kit de Yole): al llegar al final, vuelve a las manos de Tali pegando de nuevo.
func _on_rock_expire(at: Vector3, info: DamageInfo) -> void:
	# Piedra que no le pegó a nadie: se corta la racha.
	if info.has_tag(&"main_rock") and not info.has_tag(&"boomerang"):
		rock_streak = 0
	_boomerang_back(at, info)


func _boomerang_back(at: Vector3, info: DamageInfo) -> void:
	if not has_upgrade(&"tali_piedra_bumeran") or info.has_tag(&"boomerang") or not is_instance_valid(player):
		return
	var back: DamageInfo = info.clone()
	back.tags.append(&"boomerang")
	back.stun = 0.0
	var from := Vector3(at.x, player.global_position.y + 1.1, at.z)
	var to: Vector3 = player.global_position + Vector3.UP * 1.1
	var direction: Vector3 = to - from
	direction.y = 0.0
	if direction.length() < 2.0:
		return
	# Arranca un poco más adelante para no volver a pegarle al mismo apenas sale.
	var start: Vector3 = from + direction.normalized() * 1.2
	_rocks.fire(start, direction.normalized(), kd.rock_speed, direction.length() - 1.2, kd.rock_radius, back,
			DamageInfo.Team.ENEMIES, _on_rock_hit)


func _on_rock_hit(target: Node3D, info: DamageInfo) -> void:
	# Bumerán: si le pegó a alguien a la ida, vuelve desde ahí.
	if not info.has_tag(&"bounced"):
		_boomerang_back(target.global_position, info)
	if info.has_tag(&"main_rock") and not info.has_tag(&"bounced") and not info.has_tag(&"boomerang"):
		rock_streak += 1
	# Suerte encadenada: el tiro de suerte aturde, así que los próximos salen con suerte.
	if info.has_tag(&"lucky_shot") and has_upgrade(&"tali_suerte_encadenada"):
		lucky_charges = int(upgrade_value(&"tali_suerte_encadenada"))
	# Piedra que rebota: sigue hacia otro enemigo cercano (hasta N veces según el nivel).
	var bounces: int = info.tags.count(&"bounced")
	if has_upgrade(&"tali_piedrazo_rebota") and bounces < int(upgrade_value(&"tali_piedrazo_rebota")):
		var next: Hurtbox = _nearest_other_enemy(target, 7.0)
		if next != null:
			var bounce: DamageInfo = info.clone()
			bounce.tags.erase(&"main_rock")
			bounce.tags.append(&"bounced")
			var from: Vector3 = target.global_position + Vector3.UP * 1.0
			var direction: Vector3 = next.global_position - target.global_position
			direction.y = 0.0
			_rocks.fire(from, direction.normalized(), kd.rock_speed, 8.0, kd.rock_radius, bounce,
					DamageInfo.Team.ENEMIES, _on_rock_hit)
	if info.has_tag(&"lucky_shot"):
		Events.floating_text_requested.emit(target.global_position + Vector3.UP * 2.6,
				"¡Tiro de Suerte!", Color(0.75, 0.9, 1.0))


# --- Normal: Llamado Salvaje ---

func _wild_call() -> void:
	Sound.play("animal_call", -6.0)
	player.play_model_action(&"Call", 0.6)
	call_cooldown.use()
	player.face_aim_now()
	player.start_action(0.3, 0.2)
	var kind: int = Combat.weighted_pick([kd.call_weight_birds, kd.call_weight_bugs, kd.call_weight_gronk])
	# Rebogronk: +X% de chance (absoluta) de que venga el Gronk.
	if Combat.roll(upgrade_value(&"tali_rebogronk")):
		kind = WildCallEffect.Kind.GRONK
	# Reliquia "Cuerno de batalla Gronk": siempre viene el Gronk.
	if has_upgrade(&"tali_entiende_gronk"):
		kind = WildCallEffect.Kind.GRONK
	_say(CALL_TEXTS[kind], Color.WHITE, 1.2 if kind == WildCallEffect.Kind.GRONK else 1.0)
	schedule(0.2, _spawn_call.bind(kind, player.aim_direction))


func _spawn_call(kind: int, direction: Vector3) -> void:
	var effect := WildCallEffect.new()
	_world().add_child(effect)
	effect.launch(self, kd, kind as WildCallEffect.Kind, direction)


# --- Furia: Zarpazos ---

func _claw(step: int = -1) -> void:
	Sound.play("swing_heavy", -7.0)
	var index: int = step if step >= 0 else _combo_index
	player.face_aim_now()
	player.start_action(kd.claw_combo_time / 3.0 / attack_speed(), kd.claw_move_multiplier)
	player.play_model_action(StringName("Claw%d" % (index + 1)), kd.claw_combo_time / 3.0 / attack_speed())
	_combo_index = (index + 1) % 3
	_combo_idle = 0.0
	basic_recovery = false
	schedule(0.1, _claw_hit.bind(index))


func _claw_hit(index: int) -> void:
	basic_recovery = true
	var heavy: bool = index == 2
	var direction: Vector3 = player.aim_direction
	var info: DamageInfo = make_hit(kd.claw_damage[index], DamageInfo.Kind.BASIC)
	var combat: CombatConfig = Balance.combat
	info.knockback = 6.0 if heavy else 2.5
	info.hitstop = combat.hitstop_heavy if heavy else combat.hitstop_light
	if info.is_crit:
		info.hitstop += combat.hitstop_crit_bonus
	info.shake = combat.shake_heavy * 0.5 if heavy else combat.shake_light
	if heavy:
		info.stun = kd.claw_third_stun
		info.tags.append(&"launch")
		info.mark_strong()
	strike_fx(direction, _claw_range(), kd.claw_angle_deg, player.slot.color, heavy)
	var targets: Array[Hurtbox] = CombatQuery.in_sector(player.get_tree(),
			DamageInfo.Team.ENEMIES, player.global_position, direction, _claw_range(),
			kd.claw_angle_deg)
	if land_hit(info, targets) > 0:
		if has_upgrade(&"tali_garras_afiladas"):
			for hurtbox: Hurtbox in targets:
				_add_bleed(hurtbox.receiver as Enemy)


## Garras afiladas (reliquia): cada Zarpazo suma una carga de sangrado; a la tercera, explota con el
## daño de un Zarpazo.
var _bleed: Dictionary = {}


func _add_bleed(enemy: Enemy) -> void:
	if enemy == null or enemy.health.is_dead:
		return
	var key: int = enemy.get_instance_id()
	var stacks: int = int(_bleed.get(key, 0)) + 1
	if stacks < 3:
		_bleed[key] = stacks
		return
	_bleed.erase(key)
	var info: DamageInfo = make_hit(kd.claw_damage[0], DamageInfo.Kind.BASIC)
	info.tags.append(&"proc")
	info.source = &"reliquia:garras_afiladas"
	info.hitstop = 0.0
	info.tint = BLEED_COLOR
	enemy.receive_hit(info)
	burst_fx(enemy.global_position, 1.0, BLEED_COLOR)


# --- Furia: Aplastón ---

func _slam() -> void:
	Sound.play("swing_heavy", -4.0, 0.0)
	slam_cooldown.use()
	var from: Vector3 = player.global_position
	var target := Vector3(player.aim_point.x, 0.0, player.aim_point.z)
	var offset: Vector3 = (target - Vector3(from.x, 0.0, from.z)).limit_length(kd.slam_max_distance)
	player.face_aim_now()
	player.start_action(kd.slam_air_time, 0.0)
	# La animación golpea el piso a los 0,63 de su largo: así coincide con el aterrizaje.
	player.play_model_action(&"Slam", kd.slam_air_time / 0.63)
	player.action_velocity = offset / kd.slam_air_time
	_slam_tween = player.create_tween()
	_slam_tween.tween_property(player.visual, "position:y", 1.8, kd.slam_air_time * 0.5) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_slam_tween.tween_property(player.visual, "position:y", 0.0, kd.slam_air_time * 0.5) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	schedule(kd.slam_air_time, _slam_land)


func _slam_land() -> void:
	var center: Vector3 = player.global_position
	var info: DamageInfo = make_hit(kd.slam_damage)
	info.stun = kd.slam_stun
	info.knockback = 7.0
	info.hitstop = Balance.combat.hitstop_heavy
	info.shake = 0.0
	info.mark_strong()
	var targets: Array[Hurtbox] = CombatQuery.in_circle(player.get_tree(), DamageInfo.Team.ENEMIES,
			center, _slam_radius())
	if land_hit(info, targets) > 0:
		if has_upgrade(&"tali_suerte_encadenada"):
			lucky_charges = int(upgrade_value(&"tali_suerte_encadenada"))
	shake_camera(Balance.combat.shake_heavy)
	burst_fx(center, _slam_radius(), player.slot.color, true)


func _cancel_slam() -> void:
	if _slam_tween != null and _slam_tween.is_valid():
		_slam_tween.kill()
	player.visual.position.y = 0.0


# --- Definitiva: La Bestia de Talinorthland ---

func _use_ultimate() -> bool:
	if in_fury:
		return _toss()
	_roar()
	_enter_fury(kd.ult_fury_bonus)
	free_toss = true
	_ult_fury = true
	return true


## La Furia de la definitiva es la definitiva en uso: no carga la barra del Revoleo (tiene uno gratis).
func ult_active() -> bool:
	return _ult_fury and in_fury


## El Revoleo gratis (después de transformarse con la definitiva) no pide la barra llena.
func _handle_ultimate() -> void:
	if in_fury and (free_toss or ult_charge >= 100.0) and player.has_buffered(PlayerInput.Action.ULTIMATE) \
			and can_start_skill():
		player.consume_buffered(PlayerInput.Action.ULTIMATE)
		act(&"_launch_toss", [_biggest_enemy_near(), free_toss])
		return
	super._handle_ultimate()


func _launch_toss(victim: Enemy, free: bool) -> bool:
	player.end_action()
	if not _toss(victim):
		return false
	if free:
		free_toss = false
	else:
		ult_charge = 0.0
		Events.ultimate_used.emit(player)
	return true


## En Normal: rugido que empuja y asusta a los cercanos durante 2 s.
func _roar() -> void:
	var center: Vector3 = player.global_position
	for hurtbox: Hurtbox in CombatQuery.in_circle(player.get_tree(), DamageInfo.Team.ENEMIES,
			center, kd.roar_radius):
		var enemy := hurtbox.receiver as Enemy
		if enemy == null:
			continue
		var away := Vector3(enemy.global_position.x - center.x, 0.0, enemy.global_position.z - center.z)
		enemy.shove(away.normalized() * kd.roar_knockback, player)
		enemy.frighten(center, kd.roar_fear, player)
	burst_fx(center, kd.roar_radius, FURY_COLOR)
	# Rugido blindado (mejora): escudo que se va gastando en 15 s.
	if has_upgrade(&"tali_revoleo_escudo"):
		player.health.add_decaying_shield(upgrade_value(&"tali_revoleo_escudo"), 15.0)


## En Furia: Revoleo. Agarra al enemigo más grande, lo tira contra los demás y alarga la Furia.
func _toss(victim: Enemy = null) -> bool:
	if victim == null:
		victim = _biggest_enemy_near()
	if victim == null:
		_say("¡No hay a quién revolear!", Color(0.8, 0.8, 0.85))
		return false
	victim.set_controlled(true, player)
	cancel_scheduled()
	player.start_action(0.6, 0.0)
	player.play_model_action(&"Toss", 0.6)
	var to_victim: Vector3 = victim.global_position - player.global_position
	to_victim.y = 0.0
	if to_victim.length_squared() > 0.01:
		player.aim_direction = to_victim.normalized()
		player.face_aim_now()
	_fury_time += kd.toss_fury_extension
	_say("¡Revoleo!", FURY_COLOR.lightened(0.3), 1.3)
	# Acelerador Espiritual (reliquia): mientras mantenés la definitiva, gira pegando y elegís dónde cae.
	if RunState.has_special(player.slot.index, &"acelerador_espiritual"):
		_start_spin(victim)
		return true

	var above_head: Vector3 = player.global_position + Vector3.UP * 2.3
	var landing: Vector3 = _toss_landing()
	var tween: Tween = player.create_tween()
	tween.tween_method(_carry.bind(victim), victim.global_position, above_head, 0.18)
	tween.tween_method(_carry.bind(victim), above_head, landing, 0.38) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		if is_instance_valid(victim):
			_toss_land(victim, landing, int(upgrade_value(&"tali_rugido_profundo"))))
	return true


## Mueve por el aire al que tiene agarrado.
func _carry(point: Vector3, victim: Enemy) -> void:
	if is_instance_valid(victim):
		victim.carry_to(point, player)


func _biggest_enemy_near() -> Enemy:
	var best: Enemy = null
	for hurtbox: Hurtbox in CombatQuery.in_circle(player.get_tree(), DamageInfo.Team.ENEMIES,
			player.global_position, kd.toss_grab_range):
		var enemy := hurtbox.receiver as Enemy
		if enemy == null:
			continue
		if best == null or enemy.data.size_rank > best.data.size_rank \
				or (enemy.data.size_rank == best.data.size_rank \
				and enemy.health.max_health > best.health.max_health):
			best = enemy
	return best


# --- Acelerador Espiritual: Revoleo con giro ---

var _spin_victim: Enemy
var _spin_time: float = 0.0
var _spin_tick: float = 0.0
var _spin_marker: MeshInstance3D


func _start_spin(victim: Enemy) -> void:
	_spin_victim = victim
	_spin_time = 0.0
	_spin_tick = 0.0
	player.start_action(SPIN_MAX_TIME + 0.2, 0.0)
	var lift: Tween = player.create_tween()
	lift.tween_method(_carry.bind(victim), victim.global_position, player.global_position + Vector3.UP * 2.3, 0.18)
	if _spin_marker == null:
		_spin_marker = MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = kd.toss_splash_radius - 0.1
		torus.outer_radius = kd.toss_splash_radius
		_spin_marker.mesh = torus
		_spin_marker.material_override = Fx.flat_material(player.slot.color, 1.0)
		_spin_marker.top_level = true
		_spin_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		player.add_child(_spin_marker)
	_spin_marker.visible = true


func _update_spin(delta: float) -> void:
	_spin_time += delta
	player.start_action(0.2, 0.0)
	player.visual.rotation.y += delta * 18.0
	var victim: Enemy = _spin_victim
	var orbit: float = _spin_time * 18.0
	_carry(player.global_position + Vector3(cos(orbit) * 1.3, 1.6, sin(orbit) * 1.3), victim)
	var landing: Vector3 = _spin_landing()
	_spin_marker.global_position = landing + Vector3.UP * 0.06
	# Pega a los de alrededor mientras gira.
	_spin_tick -= delta
	if _spin_tick <= 0.0:
		_spin_tick = SPIN_TICK
		var info: DamageInfo = make_hit(SPIN_DPS * SPIN_TICK)
		info.knockback = 3.0
		info.hitstop = 0.0
		var targets: Array[Hurtbox] = []
		for hurtbox: Hurtbox in CombatQuery.in_circle(player.get_tree(), DamageInfo.Team.ENEMIES,
				player.global_position, SPIN_RADIUS):
			if hurtbox.receiver != victim:
				targets.append(hurtbox)
		Combat.deliver(info, targets)
		strike_fx(player.aim_direction, SPIN_RADIUS, 360.0, player.slot.color)
	var released: bool = not player.slot.input.is_held(PlayerInput.Action.ULTIMATE)
	if _spin_time >= SPIN_MAX_TIME:
		# Se pasó: no lo revolea, lo suelta mareado al lado.
		_end_spin()
		_carry(Vector3(player.global_position.x + 1.0, 0.0, player.global_position.z), victim)
		victim.set_controlled(false, player)
		_say("¡Uy, se me resbaló!", Color(0.85, 0.85, 0.9))
	elif released and _spin_time > 0.2:
		_end_spin()
		var throw: Tween = player.create_tween()
		throw.tween_method(_carry.bind(victim), victim.global_position, landing, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		throw.tween_callback(func() -> void:
			if is_instance_valid(victim):
				_toss_land(victim, landing, int(upgrade_value(&"tali_rugido_profundo"))))


func _end_spin() -> void:
	_spin_victim = null
	player.visual.rotation.y = 0.0
	player.end_action()
	if _spin_marker != null:
		_spin_marker.visible = false


## Dónde va a caer: donde apunta (mouse o stick derecho), hasta el alcance del Revoleo y sin
## atravesar paredes.
func _spin_landing() -> Vector3:
	var from: Vector3 = player.global_position
	var offset: Vector3 = player.aim_point - from
	offset.y = 0.0
	offset = offset.limit_length(kd.toss_distance)
	var low := Vector3(from.x, 1.0, from.z)
	var query := PhysicsRayQueryParameters3D.create(low, low + offset, 1 | 512)
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(query)
	var landing: Vector3 = from + offset
	if not hit.is_empty():
		landing = (hit["position"] as Vector3) - offset.normalized() * 0.8
	return Vector3(landing.x, 0.0, landing.z)


## Hacia donde apunta, sin atravesar paredes.
func _toss_landing() -> Vector3:
	var from: Vector3 = player.global_position + Vector3.UP
	var to: Vector3 = from + player.aim_direction * kd.toss_distance
	var query := PhysicsRayQueryParameters3D.create(from, to, 1 | 512)
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(query)
	var landing: Vector3 = (hit["position"] as Vector3) - player.aim_direction * 0.8 \
			if not hit.is_empty() else to
	return Vector3(landing.x, 0.0, landing.z)


## `bounces`: Impacto sucesivo (mejora): rebota y vuelve a recibir el golpe.
func _toss_land(victim: Enemy, landing: Vector3, bounces: int = 0) -> void:
	var combat: CombatConfig = Balance.combat
	if is_instance_valid(victim):
		_carry(landing, victim)
		victim.set_controlled(false, player)
		var thrown: DamageInfo = make_hit(kd.toss_thrown_damage)
		thrown.stun = kd.toss_knockdown
		thrown.hitstop = combat.hitstop_heavy
		thrown.mark_strong()
		thrown.tags.append(&"thrown")
		victim.receive_hit(thrown)
	var splash: DamageInfo = make_hit(kd.toss_splash_damage)
	splash.origin = landing
	splash.stun = kd.toss_knockdown
	splash.knockback = 7.0
	splash.hitstop = combat.hitstop_heavy
	splash.mark_strong()
	var targets: Array[Hurtbox] = []
	for hurtbox: Hurtbox in CombatQuery.in_circle(player.get_tree(), DamageInfo.Team.ENEMIES,
			landing, kd.toss_splash_radius):
		if hurtbox.receiver != victim:
			targets.append(hurtbox)
	Combat.deliver(splash, targets)
	shake_camera(combat.shake_heavy)
	burst_fx(landing, kd.toss_splash_radius, player.slot.color, true)
	if bounces > 0 and is_instance_valid(victim) and victim.is_targetable():
		var forward := Vector3(landing.x - player.global_position.x, 0.0, landing.z - player.global_position.z)
		forward = forward.normalized() if forward.length_squared() > 0.01 else player.aim_direction
		var next: Vector3 = landing + forward * TOSS_BOUNCE_DISTANCE
		victim.set_controlled(true, player)
		var hop: Tween = player.create_tween()
		var top: Vector3 = (landing + next) * 0.5 + Vector3.UP * 1.2
		hop.tween_method(_carry.bind(victim), landing, top, 0.15)
		hop.tween_method(_carry.bind(victim), top, next, 0.15).set_ease(Tween.EASE_IN)
		hop.tween_callback(func() -> void:
			if is_instance_valid(victim):
				_toss_land(victim, next, bounces - 1))


# --- Visual ---

func _build_rock_pool() -> void:
	_rocks = ProjectilePool.new()
	_rocks.name = "RockPool"
	_rocks.top_level = true
	add_child(_rocks)
	var mesh := SphereMesh.new()
	mesh.radius = 0.16
	mesh.height = 0.26
	mesh.radial_segments = 8
	mesh.rings = 4
	_rocks.setup(mesh, Fx.flat_material(Color(0.5, 0.47, 0.42)), 6)
	_rocks.glow = ProjectileGlow.make(data.effect_style, player.slot.color)
	if _rocks.glow != null:
		_rocks.glow.tumble = true


func _build_aura() -> void:
	var aura := MeshInstance3D.new()
	aura.name = "FuryAura"
	var sphere := SphereMesh.new()
	sphere.radius = data.placeholder_radius * 2.0
	sphere.height = data.placeholder_height * 1.3
	aura.mesh = sphere
	aura.position.y = data.placeholder_height * 0.5
	aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aura_material = ShaderMaterial.new()
	_aura_material.shader = AURA_SHADER
	_aura_material.set_shader_parameter("aura_color", FURY_COLOR)
	aura.material_override = _aura_material
	player.visual.add_child(aura)


func _update_aura() -> void:
	var intensity: float = 1.0 if in_fury else fury / 100.0 * 0.55
	_aura_material.set_shader_parameter("intensity", intensity)


func _tween_scale(target: float) -> void:
	if _scale_tween != null and _scale_tween.is_valid():
		_scale_tween.kill()
	_scale_tween = player.create_tween()
	_scale_tween.tween_property(player.visual, "scale", Vector3.ONE * target, 0.25) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _say(text: String, color: Color, size: float = 1.0) -> void:
	var damage_numbers: Node = player.get_tree().get_first_node_in_group(&"damage_numbers")
	if damage_numbers != null:
		damage_numbers.show_text(player.global_position + Vector3.UP * 2.5, text, color, size, player)


func _world() -> Node:
	return player.get_parent()


func debug_lines() -> Array[String]:
	var form: String = "Normal"
	if in_fury:
		form = "FURIA (%.1f s)" % _fury_time
	elif is_exhausted():
		form = "Resaca"
	var fury_line: String = "Furia %d%%" % roundi(fury)
	if _lockout > 0.0 and not in_fury:
		fury_line += "  (bloqueada %.0f s)" % ceilf(_lockout)
	var lines: Array[String] = ["Forma: " + form, fury_line,
			"Definitiva %d%%" % roundi(ult_charge)]
	if in_fury:
		lines.append("Embestida %d/%d · Aplastón %s" % [dodge_cooldown.charges,
				dodge_cooldown.max_charges, _cd_text(slam_cooldown)])
	else:
		lines.append("Tropezón %d/%d · Llamado %s" % [dodge_cooldown.charges,
				dodge_cooldown.max_charges, _cd_text(call_cooldown)])
	return lines


func _cd_text(cd: AbilityCooldown) -> String:
	return "listo" if cd.is_ready() else "%.1f s" % cd.time_until_ready()


# --- HUD ---

func hud_bar() -> Dictionary:
	if in_fury:
		return {"label": "FURIA %d s" % ceili(_fury_time), "value": _fury_time / maxf(_fury_total, _fury_time),
				"color": Color(0.85, 0.15, 0.08), "pulse": true}
	if is_exhausted():
		return {"label": "Resaca", "value": 0.0, "color": Color(0.5, 0.5, 0.55), "pulse": false}
	# Barra naranja que se pone roja al llenarse (GDD, Interfaz).
	var color: Color = Color(0.95, 0.55, 0.1).lerp(Color(0.9, 0.12, 0.08), fury / 100.0)
	var label: String = "Furia" if _lockout <= 0.0 else "Furia (bloqueada)"
	return {"label": label, "value": fury / 100.0, "color": color, "pulse": fury >= 85.0}


func hud_abilities() -> Array[Dictionary]:
	if in_fury:
		var toss: Dictionary = {"name": "Revoleo", "ratio": 0.0, "text": "¡Lista!"} if free_toss 				else ult_slot("Revoleo")
		return [cooldown_slot("Aplastón", slam_cooldown), cooldown_slot("Embestida", dodge_cooldown), toss]
	return [cooldown_slot("Llamado", call_cooldown), cooldown_slot("Tropezón", dodge_cooldown),
			ult_slot("La Bestia")]


# --- Mejoras ---

func _fury_duration() -> float:
	return kd.fury_duration + upgrade_value(&"tali_furia_larga") + hero(&"tali_furia")


func _claw_range() -> float:
	return kd.claw_range * (1.0 + upgrade_value(&"tali_zarpazo_largo")) * player.reach_multiplier()


func _nearest_other_enemy(exclude: Node3D, max_distance: float) -> Hurtbox:
	var best: Hurtbox = null
	var best_distance: float = max_distance
	for hurtbox: Hurtbox in CombatQuery.targets(player.get_tree(), DamageInfo.Team.ENEMIES):
		if hurtbox.receiver == exclude:
			continue
		var d: float = hurtbox.global_position.distance_to(exclude.global_position)
		if d < best_distance:
			best_distance = d
			best = hurtbox
	return best


func _slam_radius() -> float:
	return kd.slam_radius * (1.0 + upgrade_value(&"tali_aplaston_sismico"))


func _fury_gain() -> float:
	return 1.0 + upgrade_value(&"tali_bronca_rapida")


func strong_cooldowns() -> Array[AbilityCooldown]:
	return [call_cooldown, slam_cooldown]


func ability_cooldowns() -> Array[AbilityCooldown]:
	return [call_cooldown, slam_cooldown]


## Sinergia con Champaka: el Abrazo de Oso le corta la Furia sin Resaca (Kits).
func calm_fury() -> void:
	# Online lo decide su compu.
	if not in_fury or not is_real():
		return
	in_fury = false
	fury = 0.0
	cancel_scheduled()
	_cancel_slam()
	player.end_action()
	player.health.damage_taken_multiplier = 1.0
	_lockout = 0.0
	_tween_scale(1.0)
	player.set_model_variant(&"")
	_say("Tranqui...", Color(0.75, 0.9, 0.8))
