class_name MaestroKit
extends CharacterKit
## Maestro Uwey (rework del grupo, 2026-12-03: docs/cambios_2026-12-03/rework_maestro_uwey.pdf).
## Un maestro espiritual que se hace fuerte juntando almas.
##   Vasija de espíritus (pasiva): cada enemigo que remata le da almas. Con 25 suma un golpe
##     giratorio al combo, con 50 una carga más de Salto, con 100 el Kanji Negro, con 150 +25% de
##     daño, velocidad de ataque, daño crítico y velocidad de movimiento, y con 200, +50%.
##   Maestro del Bastón: secuencia de 4 que no se reinicia, como un mazo (18 / 18 / 18 y un
##     abanico de 32 que levanta); si tirás 3, el próximo es el cuarto aunque pase el tiempo.
##   Kanji Místico (CD 12 s): arriba de la cabeza giran los kanjis (0,5 s cada uno); volver a
##     apretar elige el que se ve. Rojo: dash que corta y giro. Verde: devuelve los golpes 3 s.
##     Azul: remolino que frena, atrae y daña. Negro (100 almas): dos cortes enormes.
##   Salto de Bastón: salta por encima; si cae al lado de un aliado, rebota y vuelve a saltar.
##   Alma de la Tortuga (definitiva): una tortuga espiritual pelea sola 20 s y usa una vez cada
##     una de sus tres habilidades (provocar, chorro de agua y caparazón).

enum Kanji { RED, GREEN, BLUE, BLACK }

const KANJI_IDS: Array[StringName] = [&"red", &"green", &"blue", &"black"]
const KANJI_GLYPHS: Array[String] = ["斬", "鏡", "渦", "魂"]
const KANJI_NAMES: Array[String] = ["¡Kanji Rojo!", "¡Kanji Verde!", "¡Kanji Azul!", "¡Kanji Negro!"]
const KANJI_COLORS: Array[Color] = [Color(0.95, 0.25, 0.2), Color(0.35, 0.95, 0.55), Color(0.35, 0.65, 1.0),
		Color(0.12, 0.1, 0.14)]
const SOUL_COLOR := Color(0.75, 0.95, 1.0)
## Animaciones del modelo para cada golpe de la secuencia (el quinto es el giratorio).
const STAFF_ANIMS: Array[StringName] = [&"Attack1", &"Attack2", &"Attack3", &"Fan", &"Spin"]

var kd: MaestroKitData
var kanji_cooldown: AbilityCooldown
## Almas de la Vasija (con decimales: Alma persistente suma porcentajes).
var souls: float = 0.0
## Mientras gira el kanji (o -1 si no).
var kanji_time: float = -1.0
var turtle: SpiritTurtle

var _attack_timer: float = 0.0
var _combo_index: int = 0
var _kanji_label: Label3D
var _reflecting: float = 0.0
## Kanji elegido en el aire: sale apenas cae (-1 = ninguno).
var _picked: int = -1
var _bounces: int = 0
var _empowered_until: float = 0.0
var _milestones_seen: int = 0


func _setup() -> void:
	kd = data.kit_data as MaestroKitData
	dodge_cooldown = AbilityCooldown.new(kd.pole_recharge, kd.pole_charges)
	# Kanji ágil (McoinIA): menos cooldown.
	kanji_cooldown = AbilityCooldown.new(maxf(kd.kanji_cooldown - MetaProgress.bonus_for(player.slot, &"maestro_cambio"), 4.0))
	if player.slot != null:
		# Vasija heredada (McoinIA): arranca la partida con almas.
		if not RunState.souls.has(player.slot.index):
			RunState.set_souls(player.slot.index, MetaProgress.bonus_for(player.slot, &"maestro_vinculo"))
		souls = RunState.get_souls(player.slot.index)
	_milestones_seen = _milestone_count()
	Events.enemy_died.connect(_on_enemy_died)
	_build_kanji_label()


func _tick(delta: float) -> void:
	kanji_cooldown.tick(cd_delta(delta))
	_attack_timer -= delta
	if _reflecting > 0.0:
		_reflecting -= delta
		if _reflecting <= 0.0:
			player.glow(Color.BLACK, 0.0)
	if kanji_time >= 0.0:
		_update_kanji(delta)
	if _empowered_until > 0.0 and _now() >= _empowered_until:
		_empowered_until = 0.0
		player.rebuild_modifiers()


func _handle_input() -> void:
	var input: PlayerInput = player.slot.input
	if _picked >= 0 and not player.is_dodging():
		var chosen: int = _picked
		_picked = -1
		if kanji_time >= 0.0:
			act(&"_choose_kanji", [chosen])
			return
	if player.has_buffered(PlayerInput.Action.ABILITY):
		if kanji_time >= 0.0:
			player.consume_buffered(PlayerInput.Action.ABILITY)
			if player.is_dodging():
				if _picked < 0:
					_picked = current_kanji()
			else:
				act(&"_choose_kanji", [current_kanji()])
			return
		if kanji_cooldown.is_ready() and can_start_skill():
			player.consume_buffered(PlayerInput.Action.ABILITY)
			act(&"_start_kanji")
			# Con un solo kanji no hay nada que elegir: sale directo.
			if available_kanjis().size() == 1:
				act(&"_choose_kanji", [current_kanji()])
			return
	if _reflecting > 0.0:
		return
	if input.is_held(PlayerInput.Action.ATTACK) and _attack_timer <= 0.0 and player.can_act():
		act(&"_staff_step", [_combo_index % _combo_steps()])


func _net_actions() -> Array[StringName]:
	return [&"_choose_kanji", &"_start_kanji", &"_staff_step", &"turtle_special", &"turtle_gone"]


func net_gauges() -> PackedFloat32Array:
	var values: PackedFloat32Array = [souls]
	if is_instance_valid(turtle):
		values.append(turtle.global_position.x)
		values.append(turtle.global_position.z)
	return values


func set_net_gauges(values: PackedFloat32Array) -> void:
	if values.is_empty():
		return
	souls = values[0]
	var reached: int = _milestone_count()
	if reached != _milestones_seen:
		_milestones_seen = reached
		player.rebuild_modifiers()
	if values.size() >= 3 and is_instance_valid(turtle):
		turtle.follow(Vector3(values[1], 0.0, values[2]))


## La tortuga usa una habilidad (lo decide la compu del Maestro).
func turtle_special(which: int) -> void:
	if is_instance_valid(turtle):
		turtle.start_special(which)


func turtle_gone() -> void:
	if is_instance_valid(turtle):
		turtle.vanish()


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


# --- Vasija de espíritus ---

## Hitos de la Vasija (con el Acelerador Espiritual, todos durante unos segundos).
func has_spin() -> bool:
	return souls >= kd.milestone_spin or _empowered()


func has_extra_pole() -> bool:
	return souls >= kd.milestone_dodge or _empowered()


func has_black_kanji() -> bool:
	return souls >= kd.milestone_black or _empowered()


func passive_bonus() -> float:
	if souls >= kd.milestone_bonus_max or _empowered():
		return kd.bonus_high
	if souls >= kd.milestone_bonus:
		return kd.bonus_low
	return 0.0


func _empowered() -> bool:
	return _empowered_until > 0.0 and _now() < _empowered_until


func _milestone_count() -> int:
	var count: int = 0
	for milestone: float in [kd.milestone_spin, kd.milestone_dodge, kd.milestone_black, kd.milestone_bonus,
			kd.milestone_bonus_max]:
		if souls >= milestone:
			count += 1
	return count


## Suma almas (Alma persistente: +10/20/30%).
func add_souls(amount: float) -> void:
	if not is_real():
		return
	souls += amount * (1.0 + upgrade_value(&"maestro_alma_persistente"))
	RunState.set_souls(player.slot.index, souls)
	var reached: int = _milestone_count()
	if reached > _milestones_seen:
		_milestones_seen = reached
		say(["", "¡Golpe giratorio!", "¡Otro Salto!", "¡Kanji Negro!", "¡+25%!", "¡+50%!"][reached],
				SOUL_COLOR, 1.3)
		Fx.ring_burst(_world(), player.global_position, 2.2, SOUL_COLOR, 0.5)
		player.rebuild_modifiers()


func _on_enemy_died(enemy: Node3D) -> void:
	var victim := enemy as Enemy
	if victim == null or not is_instance_valid(player):
		return
	if victim.last_hitter != player and (victim.last_hitter == null or victim.last_hitter != turtle):
		return
	var amount: float = kd.souls_common
	if victim.is_in_group(&"boss"):
		amount = kd.souls_boss
	elif victim.is_elite:
		amount = kd.souls_elite
	add_souls(amount)


func apply_upgrade_stats(mods: StatModifiers) -> void:
	dodge_cooldown.max_charges = kd.pole_charges + (1 if has_extra_pole() else 0) \
			+ (1 if has_upgrade(&"maestro_segundo_impulso") else 0)
	var bonus: float = passive_bonus()
	if bonus > 0.0:
		for stat: StringName in [&"damage", &"attack_speed", &"crit_damage", &"move_speed"]:
			mods.add(stat, bonus)


## Kanji oculto (reliquia): más velocidad de ataque con el Kanji Místico listo.
func attack_speed() -> float:
	var speed: float = super.attack_speed()
	if has_upgrade(&"maestro_kanji_oculto") and kanji_cooldown.is_ready() and kanji_time < 0.0:
		speed *= 1.0 + kd.hidden_kanji_attack_speed
	return speed


# --- Maestro del Bastón ---

func _combo_steps() -> int:
	return 5 if has_spin() else 4


func _staff_step(step: int = -1) -> void:
	var steps: int = _combo_steps()
	var index: int = step if step >= 0 else _combo_index % steps
	_combo_index = (index + 1) % steps
	var duration: float = (kd.spin_duration if index == 4 else kd.staff_step_durations[index]) / attack_speed()
	_attack_timer = duration
	player.face_aim_now()
	player.start_action(duration, kd.staff_heavy_move_multiplier if index >= 3 else kd.staff_move_multiplier)
	basic_recovery = false
	Sound.play("swing_heavy" if index >= 3 else "swing", -7.0)
	player.play_model_action(STAFF_ANIMS[index], duration)
	schedule(0.08, _staff_hit.bind(index))


func _staff_hit(index: int) -> void:
	basic_recovery = true
	var direction: Vector3 = player.aim_direction
	var here: Vector3 = player.global_position
	var targets: Array[Hurtbox]
	var info: DamageInfo
	match index:
		3:
			# Abanico que levanta (Bastón devastador: +15/30/45%).
			info = make_hit(kd.staff_damage[3] * (1.0 + upgrade_value(&"maestro_baston_devastador")),
					DamageInfo.Kind.BASIC)
			info.stun = kd.fan_stun
			info.tags.append(&"launch")
			info.tags.append(&"launch_high")
			info.hitstop = Balance.combat.hitstop_heavy
			info.mark_strong()
			var reach: float = kd.fan_range * player.reach_multiplier()
			_arc(here, direction, reach, kd.fan_angle_deg, player.slot.color, true)
			targets = CombatQuery.in_sector(player.get_tree(), DamageInfo.Team.ENEMIES, here, direction, reach,
					kd.fan_angle_deg)
		4:
			# Golpe giratorio (25 almas).
			info = make_hit(kd.spin_damage, DamageInfo.Kind.BASIC)
			info.knockback = 4.0
			info.mark_strong()
			var radius: float = kd.spin_radius * player.reach_multiplier()
			_arc(here, direction, radius, 360.0, player.slot.color, true)
			targets = CombatQuery.in_circle(player.get_tree(), DamageInfo.Team.ENEMIES, here, radius)
		_:
			info = make_hit(kd.staff_damage[index], DamageInfo.Kind.BASIC)
			info.knockback = 2.0
			var reach: float = kd.staff_range * player.reach_multiplier()
			_arc(here, direction, reach, kd.staff_angle_deg, player.slot.color)
			targets = CombatQuery.in_sector(player.get_tree(), DamageInfo.Team.ENEMIES, here, direction, reach,
					kd.staff_angle_deg)
	land_hit(info, targets, Balance.combat.shake_light)


func _arc(at: Vector3, direction: Vector3, reach: float, angle_deg: float, color: Color, strong: bool = false) -> void:
	AttackEffects.strike(player, data.effect_style, at, direction, reach, angle_deg, color, strong)


# --- Kanji Místico ---

## Kanjis que puede elegir ahora.
func available_kanjis() -> Array[int]:
	var result: Array[int] = []
	for i: int in 3:
		var unlocked: bool = kd.base_kanjis.has(KANJI_IDS[i])
		if i == Kanji.GREEN and has_upgrade(&"maestro_kanji_serenidad"):
			unlocked = true
		if i == Kanji.BLUE and has_upgrade(&"maestro_kanji_vendaval"):
			unlocked = true
		if unlocked:
			result.append(i)
	if has_black_kanji():
		result.append(Kanji.BLACK)
	return result


## El kanji que se ve ahora.
func current_kanji() -> int:
	var kanjis: Array[int] = available_kanjis()
	if kanjis.is_empty():
		return Kanji.RED
	return kanjis[int(maxf(kanji_time, 0.0) / kd.kanji_step) % kanjis.size()]


func _start_kanji() -> void:
	kanji_time = 0.0
	player.face_aim_now()
	player.play_model_action(&"Kanji", 0.6)
	_kanji_label.visible = true
	_refresh_kanji_label()
	Sound.play("ui_move", -6.0)


func _update_kanji(delta: float) -> void:
	if _picked >= 0:
		return  # ya eligió: queda fijo hasta que cae
	var before: int = current_kanji()
	kanji_time += delta
	if current_kanji() != before:
		Sound.play("ui_move", -10.0)
	_refresh_kanji_label()
	if kanji_time >= kd.kanji_max_time:
		# Nadie eligió: se apaga y arranca el cooldown.
		_end_kanji()
		say("...", Color(0.8, 0.8, 0.85))


func _end_kanji() -> void:
	kanji_time = -1.0
	_kanji_label.visible = false
	kanji_cooldown.use()


func _choose_kanji(kanji: int = -1) -> void:
	if kanji < 0:
		kanji = current_kanji()
	_end_kanji()
	player.end_action()
	cancel_scheduled()
	say(KANJI_NAMES[kanji], KANJI_COLORS[kanji].lightened(0.3), 1.2)
	Fx.ring_burst(_world(), player.global_position, 1.6, KANJI_COLORS[kanji], 0.3)
	match kanji:
		Kanji.RED:
			_red_kanji()
		Kanji.GREEN:
			_green_kanji()
		Kanji.BLUE:
			_blue_kanji()
		Kanji.BLACK:
			_black_kanji()


## Golpe de kanji (para las mejoras y reliquias que miran qué kanji pegó).
func _kanji_hit(amount: float, kanji: int) -> DamageInfo:
	var info: DamageInfo = make_hit(amount)
	info.tags.append(&"kanji")
	info.tint = KANJI_COLORS[kanji]
	if kanji == Kanji.BLACK:
		info.tags.append(&"kanji_black")
	return info


## Rojo: dash que corta lo que cruza y, al final, un giro con el bastón.
func _red_kanji() -> void:
	var direction: Vector3 = player.aim_direction
	var from: Vector3 = player.global_position
	player.start_dodge(direction, kd.red_dash_distance, kd.red_dash_time)
	player.play_model_action(&"Dash", kd.red_dash_time + 0.15)
	player.health.make_invulnerable(kd.red_dash_time)
	AttackEffects.dash_trail(player, data.effect_style, KANJI_COLORS[Kanji.RED], kd.red_dash_width * 0.6, kd.red_dash_time)
	var bonus: float = 1.0 + upgrade_value(&"maestro_corte_carmesi")
	schedule(kd.red_dash_time, func() -> void:
		var to: Vector3 = player.global_position
		var dash: DamageInfo = _kanji_hit(kd.red_dash_damage * bonus, Kanji.RED)
		dash.origin = from
		dash.mark_strong()
		Combat.deliver(dash, CombatQuery.in_line(player.get_tree(), DamageInfo.Team.ENEMIES, from, to, kd.red_dash_width))
		var spin: DamageInfo = _kanji_hit(kd.red_spin_damage * bonus, Kanji.RED)
		spin.knockback = 5.0
		spin.hitstop = Balance.combat.hitstop_heavy
		spin.mark_strong()
		_arc(to, direction, kd.red_spin_radius, 360.0, KANJI_COLORS[Kanji.RED], true)
		land_hit(spin, CombatQuery.in_circle(player.get_tree(), DamageInfo.Team.ENEMIES, to, kd.red_spin_radius),
				Balance.combat.shake_light))
	_scheduled.back()["kanji"] = true


## Verde: se queda quieto 3 s y devuelve los golpes (se cura un 2% de lo que devuelve).
func _green_kanji() -> void:
	_reflecting = kd.green_duration
	player.start_action(kd.green_duration, 0.0)
	player.play_model_action(&"Channel", kd.green_duration)
	player.glow(KANJI_COLORS[Kanji.GREEN], 1.2)


func is_reflecting() -> bool:
	return _reflecting > 0.0


func modify_incoming(info: DamageInfo) -> void:
	if _reflecting <= 0.0 or info.attacker_team != DamageInfo.Team.ENEMIES or info.has_tag(&"reflect"):
		return
	var amount: float = info.amount
	info.amount = 0.0
	info.knockback = 0.0
	var attacker := info.attacker as Combatant
	if attacker == null or not is_instance_valid(attacker) or not attacker.is_targetable():
		return
	var back: DamageInfo = _kanji_hit(amount * (1.0 + upgrade_value(&"maestro_kanji_serenidad")), Kanji.GREEN)
	back.tags.append(&"reflect")
	back.is_melee = false
	back.hitstop = 0.0
	back.origin = player.global_position
	attacker.receive_hit(back)
	player.health.heal(back.final_amount * kd.green_heal_ratio)
	AttackEffects.fly(player, data.effect_style, player.global_position + Vector3.UP, attacker, KANJI_COLORS[Kanji.GREEN])


## Azul: un remolino donde apunta (frena, atrae despacio y daña).
func _blue_kanji() -> void:
	var to_point: Vector3 = player.aim_point - player.global_position
	to_point.y = 0.0
	var center: Vector3 = player.global_position + to_point.limit_length(kd.blue_range)
	var whirl := KanjiWhirlpool.new()
	_world().add_child(whirl)
	whirl.global_position = Vector3(center.x, 0.0, center.z)
	whirl.setup(self, kd.blue_dps * (1.0 + upgrade_value(&"maestro_kanji_vendaval")))
	player.start_action(0.3, 0.3)
	player.play_model_action(&"Kanji", 0.4)


## Negro: dos cortes enormes en abanico.
func _black_kanji() -> void:
	player.start_action(kd.black_gap * 2.0 + 0.2, 0.0)
	for i: int in 2:
		schedule(0.1 + i * kd.black_gap, func() -> void:
			player.play_model_action(&"Attack1" if i == 0 else &"Attack2", kd.black_gap)
			var direction: Vector3 = player.aim_direction
			var info: DamageInfo = _kanji_hit(kd.black_damage, Kanji.BLACK)
			info.knockback = 4.0
			info.hitstop = Balance.combat.hitstop_heavy
			info.mark_strong()
			_arc(player.global_position, direction, kd.black_range, kd.black_angle_deg, KANJI_COLORS[Kanji.BLACK], true)
			Sound.play("swing_heavy", -3.0)
			land_hit(info, CombatQuery.in_sector(player.get_tree(), DamageInfo.Team.ENEMIES, player.global_position,
					direction, kd.black_range, kd.black_angle_deg), Balance.combat.shake_heavy * 0.5))
		_scheduled.back()["kanji"] = true  # saltar no lo corta


## Muertes con un kanji: el Negro da almas de más y Trazo certero baja el cooldown.
func _on_damage_dealt(info: DamageInfo, target: Node3D) -> void:
	var victim := target as Combatant
	if victim == null or not victim.health.is_dead or not info.has_tag(&"kanji"):
		return
	if info.has_tag(&"kanji_black"):
		add_souls(kd.black_kill_souls)
	if has_upgrade(&"maestro_trazo_certero"):
		kanji_cooldown.reduce(kd.kanji_kill_refund)


func _build_kanji_label() -> void:
	_kanji_label = Label3D.new()
	_kanji_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_kanji_label.no_depth_test = true
	_kanji_label.font_size = 96
	_kanji_label.outline_size = 18
	_kanji_label.pixel_size = 0.006
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Yu Gothic", "MS Gothic", "Noto Sans CJK JP", "Noto Sans JP"])
	_kanji_label.font = font
	_kanji_label.position = Vector3(0, 2.7, 0)
	_kanji_label.visible = false
	player.add_child(_kanji_label)


func _refresh_kanji_label() -> void:
	var kanji: int = current_kanji()
	_kanji_label.text = KANJI_GLYPHS[kanji]
	_kanji_label.modulate = KANJI_COLORS[kanji] if kanji != Kanji.BLACK else Color(0.15, 0.12, 0.18)
	_kanji_label.outline_modulate = Color.WHITE if kanji == Kanji.BLACK else Color(0.05, 0.05, 0.08)


# --- Salto de Bastón ---

## Saltar corta el golpe del bastón, pero no el kanji (pedido del grupo, 2026-12-31): los que giran siguen
## girando, los cortes del Negro salen igual y el Verde sigue devolviendo.
func do_dodge() -> void:
	dodge_cooldown.use()
	_scheduled = _scheduled.filter(func(entry: Dictionary) -> bool: return entry.get("kanji", false))
	_bounces = 0
	_pole_jump(dodge_direction())


func _pole_jump(direction: Vector3) -> void:
	player.start_dodge(direction, kd.pole_distance, kd.pole_duration)
	player.health.make_invulnerable(kd.pole_duration)
	player.play_model_action(&"Pole", kd.pole_duration)
	var tween: Tween = player.create_tween()
	tween.tween_property(player.visual, "position:y", 1.2, kd.pole_duration * 0.5)
	tween.tween_property(player.visual, "position:y", 0.0, kd.pole_duration * 0.5)
	schedule(kd.pole_duration, _pole_landing.bind(direction))


func _pole_landing(direction: Vector3) -> void:
	var here: Vector3 = player.global_position
	# Impacto ancestral (mejora): golpe en área al caer.
	if has_upgrade(&"maestro_impacto_ancestral"):
		var info: DamageInfo = make_hit(upgrade_value(&"maestro_impacto_ancestral"))
		info.knockback = 4.0
		info.mark_strong()
		Combat.deliver(info, CombatQuery.in_circle(player.get_tree(), DamageInfo.Team.ENEMIES, here, kd.pole_impact_radius))
		_arc(here, direction, kd.pole_impact_radius, 360.0, player.slot.color)
	# Rebote en aliados: si cae al lado de uno, vuelve a saltar para el mismo lado.
	if _bounces < kd.pole_max_bounces and _ally_near(here, kd.pole_bounce_radius) != null:
		_bounces += 1
		say("¡Hop!", player.slot.color.lightened(0.3), 0.7)
		_pole_jump(direction)
	elif _reflecting > 0.0:
		# Kanji Verde: cae y retoma la postura por lo que le queda.
		player.start_action(_reflecting, 0.0)
		player.play_model_action(&"Channel", _reflecting)


func _ally_near(at: Vector3, radius: float) -> PlayerCharacter:
	for node: Node in player.get_tree().get_nodes_in_group(&"players"):
		var ally := node as PlayerCharacter
		if ally != null and ally != player and not ally.health.is_dead \
				and Vector2(ally.global_position.x - at.x, ally.global_position.z - at.z).length() <= radius:
			return ally
	return null


## Al caer: se corta el kanji que giraba.
func on_owner_down() -> void:
	if kanji_time >= 0.0:
		_end_kanji()
	_picked = -1
	_reflecting = 0.0


# --- Alma de la Tortuga ---

func ult_active() -> bool:
	return (is_instance_valid(turtle) and not turtle.is_queued_for_deletion()) or _empowered()


func _use_ultimate() -> bool:
	# Acelerador Espiritual (reliquia): en vez de la tortuga, todos los hitos de la Vasija un rato.
	if RunState.has_special(player.slot.index, &"acelerador_espiritual"):
		_empowered_until = _now() + kd.accelerator_time
		player.rebuild_modifiers()
		say("¡El alma de la tortuga está conmigo!", SOUL_COLOR, 1.3)
		Fx.ring_burst(_world(), player.global_position, 3.0, SOUL_COLOR, 0.5)
		return true
	player.play_model_action(&"Summon", 0.8)
	var spawn: Vector3 = player.global_position + player.aim_direction * 2.0
	turtle = SpiritTurtle.new()
	_world().add_child(turtle)
	turtle.global_position = RoomGround.nearest(player, Vector3(spawn.x, 0.0, spawn.z), 0.8)
	turtle.setup(self)
	say("¡Alma de la Tortuga!", SOUL_COLOR, 1.4)
	shake_camera(Balance.combat.shake_light)
	return true


## Protección de la tortuga (mejora): cuánto menos daño recibe un aliado cerca de la tortuga.
func turtle_protection_for(ally: PlayerCharacter) -> float:
	if not has_upgrade(&"maestro_proteccion_tortuga") or not is_instance_valid(turtle) or turtle.is_queued_for_deletion():
		return 0.0
	if ally.global_position.distance_to(turtle.global_position) > kd.protect_radius:
		return 0.0
	return upgrade_value(&"maestro_proteccion_tortuga")


# --- Ayudas y HUD ---

func strong_cooldowns() -> Array[AbilityCooldown]:
	return [kanji_cooldown]


func ability_cooldowns() -> Array[AbilityCooldown]:
	return [kanji_cooldown]


func _world() -> Node:
	return player.get_parent()


func next_milestone() -> float:
	for milestone: float in [kd.milestone_spin, kd.milestone_dodge, kd.milestone_black, kd.milestone_bonus,
			kd.milestone_bonus_max]:
		if souls < milestone:
			return milestone
	return kd.milestone_bonus_max


func hud_bar() -> Dictionary:
	var target: float = next_milestone()
	var full: bool = souls >= kd.milestone_bonus_max
	return {"label": "Almas %d%s" % [floori(souls), "" if full else "/%d" % roundi(target)],
			"value": 1.0 if full else clampf(souls / target, 0.0, 1.0), "color": SOUL_COLOR, "pulse": _empowered()}


func hud_abilities() -> Array[Dictionary]:
	var kanji_slot: Dictionary = cooldown_slot("Kanji", kanji_cooldown)
	if kanji_time >= 0.0:
		kanji_slot["text"] = ["Rojo", "Verde", "Azul", "Negro"][current_kanji()]
	return [kanji_slot, cooldown_slot("Salto", dodge_cooldown), ult_slot("Tortuga")]


func debug_lines() -> Array[String]:
	return ["Almas %.1f" % souls, "Kanjis %s" % str(available_kanjis()), "Combo %d" % _combo_index]
