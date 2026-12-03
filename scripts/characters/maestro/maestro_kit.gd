class_name MaestroKit
extends CharacterKit
## Maestro Uwey y Stewie, el Dúo de los Valles (KITS_MVP.md). Un jugador, dos cuerpos:
## el que controlás es el PlayerCharacter; el otro es un DuoCompanion que maneja la IA.
##   Maestro: Bastón de Caminante (18/18/34 + onda), Bastonazo (carga), Garrocha.
##   Stewie: Cabezazo, Refugio (2 s en el caparazón), Rodar.
##   Vínculo: a menos de 8 m, +10% de daño y de resistencia, con una línea que los une.
##   Caída: si cae uno, pasás al otro; el caído se levanta a los 15 s.
##   Cambio (Y / Triángulo o R, CD 6 s): pasás a manejar al otro.
##   Relevo Total (definitiva: RB / R1 o Q, con la barra llena): Cambio + 8 s de efecto según
##   quién entra.
## Sendas: estructura lista (todo en Base). Sus efectos llegan con las mejoras (Fase 5).

enum Body { MAESTRO, STEWIE }
enum StewiePath { BASE, SHELL, CHARGE, SPIRIT }
enum MaestroPath { BASE, GUIDE, COMBAT, MIST }
enum Slot { BASIC, ABILITY, DODGE }

const BODY_NAMES: Array[String] = ["Maestro", "Stewie"]
const FORM_NAMES: Array[String] = ["Cría", "Joven", "Sabia"]
const SHELL_COLOR := Color(0.42, 0.32, 0.2)
const STAFF_COLOR := Color(0.45, 0.32, 0.18)
## Chi del Bastonazo: celeste claro (no choca con los colores reservados).
const CHI_COLOR := Color(0.7, 0.92, 1.0)
const COMPANION_SCRIPT := preload("res://scripts/characters/maestro/duo_companion.gd")

var kd: MaestroKitData
var controlled: Body = Body.MAESTRO
var companion: DuoCompanion
## Sendas por cuerpo y hueco: {Body: {Slot: [senda, nivel]}}. Todo Base por ahora.
var paths: Dictionary = {}
## Mejoras que recibió Stewie (cambia de forma con 3 y 6).
var stewie_upgrades: int = 0
var switch_cooldown: AbilityCooldown

var _hp: Dictionary[int, float] = {}
var _ability_cd: Dictionary[int, AbilityCooldown] = {}
var _dodge_cd: Dictionary[int, AbilityCooldown] = {}
var _combo_index: int = 0
var _combo_idle: float = 0.0
var _attack_timer: float = 0.0
var _charging: bool = false
var _charge: float = 0.0
var _relay_time: float = 0.0
var _relay_effect: StringName = &""
var _player_target: Node3D
var _bond_line: MeshInstance3D
var _chi_line: MeshInstance3D
var _extras: Node3D
var _bonded: bool = false
var _bite_count: int = 0
var _bubbles: ProjectilePool
var _ai_target: Node3D
var _ai_target_time: float = 0.0
var _strafe_time: float = 0.0
var _strafe_side: float = 1.0
var _strafe_radial: float = 0.0
var _orbit_angle: float = 0.0


func _setup() -> void:
	kd = data.kit_data as MaestroKitData
	# Copia propia: la velocidad cambia según el cuerpo y no hay que pisar los datos compartidos.
	data = data.duplicate()
	player.data = data
	switch_cooldown = AbilityCooldown.new(maxf(kd.switch_cooldown - hero(&"maestro_cambio"), 1.0))
	_ability_cd[Body.MAESTRO] = AbilityCooldown.new(kd.bastonazo_cooldown)
	_ability_cd[Body.STEWIE] = AbilityCooldown.new(kd.refuge_cooldown)
	_dodge_cd[Body.MAESTRO] = AbilityCooldown.new(kd.pole_recharge, kd.pole_charges)
	_dodge_cd[Body.STEWIE] = AbilityCooldown.new(kd.roll_recharge, kd.roll_charges)
	dodge_cooldown = _dodge_cd[Body.MAESTRO]
	_hp[Body.MAESTRO] = kd.maestro_max_health
	_hp[Body.STEWIE] = stewie_max_health()
	for body: int in [Body.MAESTRO, Body.STEWIE]:
		paths[body] = {Slot.BASIC: [0, 0], Slot.ABILITY: [0, 0], Slot.DODGE: [0, 0]}
	_bond_line = Fx.make_beam_mesh(Color(player.slot.color.lightened(0.5), 0.35), 0.06)
	_bond_line.top_level = true
	add_child(_bond_line)
	_chi_line = Fx.make_beam_mesh(Color(CHI_COLOR, 0.2), kd.bastonazo_width * 0.6)
	_chi_line.top_level = true
	_chi_line.visible = false
	add_child(_chi_line)
	_apply_controlled_body()
	_spawn_companion.call_deferred()


func _spawn_companion() -> void:
	companion = COMPANION_SCRIPT.new() as DuoCompanion
	companion.name = "Companion_%s" % BODY_NAMES[_other(controlled)]
	companion.kit = self
	player.get_parent().add_child(companion)
	companion.global_position = player.global_position + Vector3(1.6, 0.0, 0.8)
	_dress_companion()


func apply_upgrade_stats(_mods: StatModifiers) -> void:
	switch_cooldown.recharge_time = maxf(kd.switch_cooldown - hero(&"maestro_cambio") - upgrade_value(&"duo_cambio_rapido"), 1.0)
	# Cada Senda que se toma cuenta como mejora del dúo (3 y 6: Joven y Sabia).
	var old_form: int = stewie_form()
	stewie_upgrades = RunState.get_upgrades(player.slot.index).size()
	if stewie_form() != old_form:
		say("¡Stewie creció! Forma %s" % FORM_NAMES[stewie_form()], Color(0.85, 0.95, 0.85))
	# Si Stewie es el compañero, su cuerpo también crece (con la misma proporción de vida).
	if companion != null and is_instance_valid(companion) and companion.identity == Body.STEWIE:
		var hp: HealthComponent = companion.health
		var ratio: float = hp.current / hp.max_health if hp.max_health > 0.0 else 1.0
		hp.max_health = _max_health_of(Body.STEWIE)
		if not hp.is_dead:
			hp.current = clampf(hp.max_health * ratio, 0.0, hp.max_health)
		hp.changed.emit(hp.current, hp.max_health)


func stewie_form() -> int:
	return clampi(stewie_upgrades / kd.stewie_upgrades_per_form, 0, kd.stewie_health_by_form.size() - 1)


func stewie_max_health() -> float:
	return kd.stewie_health_by_form[stewie_form()] + 10.0 * hero(&"maestro_stewie")


func _max_health_of(body: int) -> float:
	var bonus: float = player.modifiers.max_health_bonus() if player != null else 0.0
	return (kd.maestro_max_health if body == Body.MAESTRO else stewie_max_health()) + bonus


func base_max_health() -> float:
	return kd.maestro_max_health if controlled == Body.MAESTRO else stewie_max_health()


func _other(body: int) -> Body:
	return Body.STEWIE if body == Body.MAESTRO else Body.MAESTRO


# --- Cada frame ---

func _tick(delta: float) -> void:
	switch_cooldown.tick(cd_delta(delta))
	for body: int in _ability_cd:
		_ability_cd[body].tick(cd_delta(delta))
		_dodge_cd[body].tick(delta)
	_attack_timer -= delta
	if not player.is_in_action():
		_combo_idle += delta
		if _combo_idle > 0.6:
			_combo_index = 0
	if _charging:
		_update_charge(delta)
	if _relay_time > 0.0:
		_relay_time -= delta
		if _relay_time <= 0.0:
			_end_relay()
	_update_bond()


func _handle_input() -> void:
	var input: PlayerInput = player.slot.input
	if _charging:
		return
	var ability_cd: AbilityCooldown = _ability_cd[controlled]
	if player.has_buffered(PlayerInput.Action.ABILITY) and ability_cd.is_ready() and can_start_skill():
		player.consume_buffered(PlayerInput.Action.ABILITY)
		cancel_scheduled()
		player.end_action()
		basic_recovery = false
		if controlled == Body.MAESTRO:
			if senda(&"maestro", &"ability") == &"":
				_charging = true
				_charge = 0.0
			else:
				_ability_cd[Body.MAESTRO].use()
				_maestro_senda_ability(player, player.aim_direction)
		else:
			if senda(&"stewie", &"ability") == &"":
				_refuge()
			else:
				_ability_cd[Body.STEWIE].use()
				_stewie_senda_ability(player)
		_mirror(Slot.ABILITY)
	elif input.is_held(PlayerInput.Action.ATTACK) and player.can_act():
		_controlled_basic()


func ult_active() -> bool:
	return _relay_time > 0.0


## Botón de definitiva (RB / R1 o Q): Relevo Total con la barra llena, como la definitiva de los
## demás. El Cambio va en su propio botón: Y / Triángulo o R (pedido del grupo, 2026-11-20).
func _handle_ultimate() -> void:
	if player.has_buffered(PlayerInput.Action.ULTIMATE) and ult_charge >= 100.0 \
			and can_start_skill() and _companion_ready():
		player.consume_buffered(PlayerInput.Action.ULTIMATE)
		ult_charge = 0.0
		_switch(true)
		return
	if player.has_buffered(PlayerInput.Action.SWAP) and switch_cooldown.is_ready() \
			and can_start_skill() and _companion_ready():
		player.consume_buffered(PlayerInput.Action.SWAP)
		switch_cooldown.use()
		_switch(false)


func _companion_ready() -> bool:
	return companion != null and not companion.downed and companion.is_targetable()


# --- Vínculo ---

func is_bonded() -> bool:
	return companion != null and not companion.downed \
			and player.global_position.distance_to(companion.global_position) <= _bond_distance()


func outgoing_multiplier() -> float:
	return 1.0 + (_bond_bonus() if is_bonded() else 0.0)


func _update_bond() -> void:
	if companion == null:
		return
	var bonded: bool = is_bonded()
	_bonded = bonded
	var resist: float = 1.0 - (_bond_bonus() if bonded else 0.0)
	player.health.damage_taken_multiplier = resist
	# El que maneja la IA, además, aguanta más (si no, se metía a pelear y moría enseguida).
	companion.health.damage_taken_multiplier = resist * kd.companion_damage_taken
	companion.priority = kd.companion_target_priority
	_bond_line.visible = bonded
	if bonded:
		var from: Vector3 = player.global_position + Vector3.UP * 0.6
		var to: Vector3 = companion.global_position + Vector3.UP * 0.6
		var offset: Vector3 = to - from
		if offset.length() > 0.1:
			Fx.place_beam(_bond_line, from, offset, Vector3(offset.x, 0.0, offset.z).length())


# --- Golpes compartidos por los dos cuerpos ---

func _hit(source: Node3D, base: float) -> DamageInfo:
	var info: DamageInfo = make_hit(base * _source_bonus(source), DamageInfo.Kind.ABILITY, source)
	return info


var _blessing_until: int = 0
var _fortress_until: int = 0


## Forma Ancestral: Stewie gigante pega más. Bendición: +20% por 6 s.
func _source_bonus(source: Node3D) -> float:
	var bonus: float = 1.2 if Time.get_ticks_msec() < _blessing_until else 1.0
	return bonus * _ancestral_bonus(source)


func _ancestral_bonus(source: Node3D) -> float:
	var stewie_is_source: bool = (source == player and controlled == Body.STEWIE) \
			or (source == companion and companion.identity == Body.STEWIE)
	if _relay_effect == &"ancestral" and stewie_is_source:
		return 1.0 + kd.ancestral_damage_bonus
	if _relay_effect == &"lesson" and source == companion:
		return 1.0 + kd.lesson_damage_bonus
	return 1.0


func _strike(source: Node3D, direction: Vector3, reach: float, angle: float, damage: float,
		knockback: float, extra_line: float = 0.0) -> void:
	var tree: SceneTree = player.get_tree()
	var targets: Array[Hurtbox] = CombatQuery.in_sector(tree, DamageInfo.Team.ENEMIES,
			source.global_position, direction, reach, angle)
	if extra_line > 0.0:
		for hurtbox: Hurtbox in CombatQuery.in_line(tree, DamageInfo.Team.ENEMIES,
				source.global_position, source.global_position + direction * extra_line,
				kd.staff_wave_width):
			if not targets.has(hurtbox):
				targets.append(hurtbox)
	if source != player:
		# El que va solo no despierta a los dormidos del laberinto (reportado por el grupo).
		for i: int in range(targets.size() - 1, -1, -1):
			if targets[i].receiver is Enemy and (targets[i].receiver as Enemy).asleep:
				targets.remove_at(i)
	var info: DamageInfo = _hit(source, damage)
	info.knockback = knockback
	Fx.slash(_world(), source.global_position, direction, reach, angle, player.slot.color, 0.1)
	if Combat.deliver(info, targets) > 0 and source is Combatant:
		(source as Combatant).freeze(info.hitstop)
	if _is_maestro(source):
		_apply_maestro_basic_senda(targets)


func _maestro_staff(source: Node3D, direction: Vector3, index: int) -> void:
	Sound.play("swing", -9.0)
	if index >= 3:
		# Bastón Danzante: golpes giratorios alrededor.
		_spin_hit(source, 2.3, kd.staff_damage[0] * senda_power(&"maestro", &"basic"))
		return
	var heavy: bool = index == 2
	_strike(source, direction, kd.staff_range, kd.staff_angle_deg, kd.staff_damage[index],
			4.0 if heavy else 1.5, kd.staff_wave_length if heavy else 0.0)
	if heavy:
		Fx.ring_burst(_world(), source.global_position + direction * 1.5, 1.4, player.slot.color)


func _stewie_headbutt(source: Node3D, direction: Vector3) -> void:
	Sound.play("swing", -10.0)
	var path: StringName = senda(&"stewie", &"basic")
	var power: float = senda_power(&"stewie", &"basic")
	match path:
		&"caparazon":
			# Caparazonazo: lento, pega más y empuja fuerte.
			_strike(source, direction, kd.headbutt_range * 1.2, 120.0, kd.headbutt_damage * 1.4 * power, 7.0)
		&"embestida":
			# Mordiscos: rápidos; el tercero es crítico.
			_bite_count += 1
			var crit: bool = _bite_count % 3 == 0
			_strike(source, direction, kd.headbutt_range, kd.headbutt_angle_deg,
					kd.headbutt_damage * power * (player.crit_multiplier() if crit else 1.0), 1.0)
		&"espiritu":
			_fire_bubble(source, direction, power)
		_:
			_strike(source, direction, kd.headbutt_range, kd.headbutt_angle_deg, kd.headbutt_damage,
					kd.headbutt_knockback)


# --- Cuerpo controlado ---

func _controlled_basic() -> void:
	player.face_aim_now()
	_combo_idle = 0.0
	basic_recovery = false
	if controlled == Body.MAESTRO:
		var index: int = _combo_index
		_combo_index = (index + 1) % staff_combo_length()
		player.start_action(kd.staff_step_durations[mini(index, 2)] / attack_speed(), 0.5)
		schedule(0.12, _controlled_staff_hit.bind(index))
	else:
		player.start_action(headbutt_interval() / attack_speed(), 0.6)
		schedule(0.12, _controlled_headbutt_hit)
	_mirror(Slot.BASIC)


func _controlled_staff_hit(index: int) -> void:
	basic_recovery = true
	_maestro_staff(player, player.aim_direction, index)


func _controlled_headbutt_hit() -> void:
	basic_recovery = true
	_stewie_headbutt(player, player.aim_direction)


func _update_charge(delta: float) -> void:
	var was_full: bool = _charge >= _bastonazo_full_charge()
	_charge += delta
	player.start_action(0.1, 0.0)
	player.face_aim_now()
	_show_chi_charge(was_full)
	if not player.slot.input.is_held(PlayerInput.Action.ABILITY) or _charge >= kd.bastonazo_max_hold:
		_charging = false
		_hide_chi_charge()
		_ability_cd[Body.MAESTRO].use()
		var ratio: float = clampf(_charge / _bastonazo_full_charge(), 0.0, 1.0)
		_fire_bastonazo(player, player.aim_direction, ratio)
		player.start_action(0.25, 0.3)


## Mientras carga (pedido del grupo: no se veía nada): una línea de chi marca por dónde va a
## salir la onda y se pone más fuerte con la carga, y el Maestro titila del color del chi.
## Al llegar a la carga completa, un destello y un "pling".
func _show_chi_charge(was_full: bool) -> void:
	var ratio: float = clampf(_charge / _bastonazo_full_charge(), 0.0, 1.0)
	_chi_line.visible = true
	Fx.place_beam(_chi_line, player.global_position + Vector3.UP * 0.15, player.aim_direction,
			kd.bastonazo_length)
	var material := _chi_line.material_override as StandardMaterial3D
	material.albedo_color.a = 0.15 + 0.55 * ratio
	_chi_line.scale.x = 0.4 + 0.6 * ratio
	var speed: float = 6.0 + 10.0 * ratio
	player.glow(CHI_COLOR, (0.4 + 1.6 * ratio) * (0.5 + 0.5 * sin(_charge * speed)))
	if ratio >= 1.0 and not was_full:
		Fx.ring_burst(_world(), player.global_position, 1.6, CHI_COLOR, 0.25)
		Sound.play("ui_confirm", -6.0)


func _hide_chi_charge() -> void:
	_chi_line.visible = false
	player.glow(CHI_COLOR, 0.0)


## Golpe al piso que lanza una onda de chi en línea (60 a 120 según la carga).
func _fire_bastonazo(source: Node3D, direction: Vector3, ratio: float) -> void:
	Sound.play("swing_heavy", -3.0)
	var from: Vector3 = source.global_position
	var info: DamageInfo = _hit(source, lerpf(kd.bastonazo_min_damage, kd.bastonazo_max_damage, ratio))
	info.knockback = 6.0
	info.hitstop = Balance.combat.hitstop_heavy
	info.shake = Balance.combat.shake_heavy * 0.4
	# Kit de Yole "Bastonazo en abanico": salen tres ondas (cada enemigo recibe una sola).
	var directions: Array[Vector3] = [direction]
	if has_upgrade(&"maestro_bastonazo_triple"):
		for angle: float in [-kd.fan_angle_deg, kd.fan_angle_deg]:
			directions.append(direction.rotated(Vector3.UP, deg_to_rad(angle)))
	var targets: Array[Hurtbox] = []
	for wave: Vector3 in directions:
		for hurtbox: Hurtbox in _bastonazo_targets(from, wave):
			if not targets.has(hurtbox):
				targets.append(hurtbox)
		Fx.beam(_world(), from + Vector3.UP * 0.3, wave, kd.bastonazo_length,
				kd.bastonazo_width * 0.6, Color(player.slot.color.lightened(0.5), 0.6), 0.25)
	Combat.deliver(info, targets)


func _bastonazo_targets(from: Vector3, direction: Vector3) -> Array[Hurtbox]:
	return CombatQuery.in_line(player.get_tree(), DamageInfo.Team.ENEMIES, from,
			from + direction * kd.bastonazo_length, kd.bastonazo_width)


func _refuge() -> void:
	_ability_cd[Body.STEWIE].use()
	player.start_action(_refuge_duration(), 0.0)
	player.health.make_invulnerable(_refuge_duration())
	say("¡Refugio!", Color(0.8, 0.95, 0.8))
	var tween: Tween = player.create_tween()
	tween.tween_property(player.visual, "scale", Vector3(1.2, 0.6, 1.2), 0.1)
	tween.tween_interval(_refuge_duration() - 0.2)
	tween.tween_property(player.visual, "scale", Vector3.ONE * _controlled_scale(), 0.1)


## Al caer: se corta la carga del Bastonazo sin soltarlo.
func on_owner_down() -> void:
	_charging = false
	_hide_chi_charge()


func do_dodge() -> void:
	_charging = false
	_hide_chi_charge()
	dodge_cooldown.use()
	cancel_scheduled()
	var direction: Vector3 = dodge_direction()
	if controlled == Body.MAESTRO:
		# Garrocha: salta apoyado en el bastón, por encima de los enemigos.
		player.start_dodge(direction, kd.pole_distance, kd.pole_duration)
		player.health.make_invulnerable(kd.pole_duration)
		var tween: Tween = player.create_tween()
		tween.tween_property(player.visual, "position:y", 1.2, kd.pole_duration * 0.5)
		tween.tween_property(player.visual, "position:y", 0.0, kd.pole_duration * 0.5)
		schedule(kd.pole_duration, _pole_landing.bind(player))
	else:
		var start: Vector3 = player.global_position
		player.start_dodge(direction, kd.roll_distance, kd.roll_duration)
		schedule(kd.roll_duration, _roll_end.bind(player, start))
	_mirror(Slot.DODGE, direction)


# --- En Birig Bamba: el que no manejás anda suelto (pedido del grupo) ---

## Lugares que le gustan: la tienda de Yole, la fuente, el bombo, la barra, las mesas.
const HUB_SPOTS: Array[Vector3] = [Vector3(-13.5, 0, -3), Vector3(12, 0, 3), Vector3(0, 0, 3),
		Vector3(-2, 0, -8.3), Vector3(5, 0, -4.5), Vector3(-6, 0, 2), Vector3(8, 0, 8), Vector3(-9, 0, 7)]
const HUB_BITS: Dictionary = {
	"stewie": {"dance": ["*baila*", "*baila re mal*", "¡Bombo!"], "nap": ["Zzz...", "Zzz... lechuga..."],
			"look": ["¿Eh?", "...", "¡Lechuga!", "*mira a Yole con sospecha*"]},
	"maestro": {"dance": ["*baila como en los Valles*", "Ritmo... ancestral..."],
			"nap": ["*medita*", "Zzz... la tecnología... Zzz..."],
			"look": ["Mmm.", "Demasiado neón.", "*mira el bombo con desconfianza*"]},
}

enum HubMood { WALK, LOOK, DANCE, NAP }

var _hub_mood: HubMood = HubMood.LOOK
var _hub_time: float = 2.0
var _hub_goal: Vector3 = Vector3.ZERO


func _hub_idle(body: DuoCompanion, delta: float) -> void:
	_hub_time -= delta
	var bits: Dictionary = HUB_BITS["stewie" if body.identity == Body.STEWIE else "maestro"]
	match _hub_mood:
		HubMood.WALK:
			var to_goal: Vector3 = _hub_goal - body.global_position
			to_goal.y = 0.0
			if to_goal.length() < 0.6 or _hub_time <= 0.0:
				_next_hub_mood(body, bits)
			else:
				body.steer(to_goal.normalized(), body.move_speed * 0.45, delta)
		HubMood.DANCE:
			body.stop(delta)
			body.facing = body.facing.rotated(Vector3.UP, delta * 7.0)
			body.visual.position.y = absf(sin(_hub_time * 9.0)) * 0.35
			if _hub_time <= 0.0:
				body.visual.position.y = 0.0
				_next_hub_mood(body, bits)
		HubMood.NAP:
			body.stop(delta)
			body.visual.scale = Vector3(1.15, 0.7, 1.15)
			if _hub_time <= 0.0:
				body.visual.scale = Vector3.ONE * _companion_scale()
				_next_hub_mood(body, bits)
		_:
			body.stop(delta)
			if _hub_time <= 0.0:
				_next_hub_mood(body, bits)


func _next_hub_mood(body: DuoCompanion, bits: Dictionary) -> void:
	var roll: float = randf()
	if roll < 0.5:
		_hub_mood = HubMood.WALK
		_hub_goal = HUB_SPOTS.pick_random() + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.0, 1.0))
		_hub_time = 8.0
		return
	if roll < 0.7:
		_hub_mood = HubMood.DANCE
		_hub_time = randf_range(2.5, 4.0)
		_hub_say(body, bits["dance"].pick_random())
	elif roll < 0.82:
		_hub_mood = HubMood.NAP
		_hub_time = randf_range(4.0, 7.0)
		_hub_say(body, bits["nap"].pick_random())
	else:
		_hub_mood = HubMood.LOOK
		_hub_time = randf_range(1.5, 3.0)
		if randf() < 0.5:
			_hub_say(body, bits["look"].pick_random())


func _hub_say(body: DuoCompanion, text: String) -> void:
	Events.floating_text_requested.emit(body.global_position + Vector3.UP * 2.0, text, Color(0.85, 0.95, 0.85))


func _companion_scale() -> float:
	return 1.0  # el tamaño de la forma va en el cuerpo, no en la escala del visual


# --- IA del compañero ---

func companion_think(body: DuoCompanion, delta: float) -> void:
	if player.peaceful:
		_hub_idle(body, delta)
		return
	if _relay_time > 0.0:
		_relay_companion_think(body, delta)
		return
	var to_player: Vector3 = player.global_position - body.global_position
	to_player.y = 0.0
	var distance: float = to_player.length()
	if distance > kd.teleport_distance:
		body.global_position = player.global_position + Vector3(1.5, 0.0, 1.0)
		body.reset_physics_interpolation()
		return
	var speed: float = body.move_speed
	if distance > kd.leash_distance:
		body.steer(to_player.normalized(), speed, delta)
		return
	# 1) Si está adentro de un aviso naranja, lo esquiva.
	var threat: Node3D = _threat_to(body)
	if threat != null and _companion_evade(body, threat):
		return
	if body.busy > 0.0:
		body.stop(delta)
		return
	# 2) Si está parado en una zona de sombra, sale.
	var hazard_exit: Vector3 = _hazard_exit(body)
	if hazard_exit != Vector3.ZERO:
		body.steer(hazard_exit, speed, delta)
		return
	# 3) Con poca vida se repliega al lado del jugador y deja de pelear.
	var ratio: float = body.health.ratio()
	if body.retreating and ratio >= kd.companion_recover_health:
		body.retreating = false
	elif not body.retreating and ratio < kd.companion_retreat_health:
		body.retreating = true
		say("¡%s se repliega!" % BODY_NAMES[body.identity], Color(0.85, 0.9, 1.0), 0.8)
	if body.retreating:
		_companion_retreat(body, to_player, distance, delta)
		return
	# Fuera de pelea se recupera de a poco (así no llega destruido a la próxima oleada).
	if CombatQuery.nearest(player.get_tree(), DamageInfo.Team.ENEMIES, body.global_position,
			kd.companion_safe_radius) == null:
		body.health.heal(body.health.max_health * kd.companion_idle_regen * delta)
	# 4) Elige a quién pegar (defender al jugador, ayudarlo o defenderse).
	var target: Node3D = _choose_ai_target(body, delta)
	if target != null:
		var to_target: Vector3 = target.global_position - body.global_position
		to_target.y = 0.0
		var reach: float = (kd.staff_range if body.identity == Body.MAESTRO else kd.headbutt_range) * 0.85
		if _companion_try_skill(body, to_target, reach):
			return
		if to_target.length() > reach:
			body.steer(_approach_direction(body, target, reach), speed, delta)
		else:
			body.facing = to_target.normalized()
			if body.attack_timer <= 0.0:
				body.stop(delta)
				_companion_basic(body)
			else:
				_strafe_around(body, to_target, delta)
		return
	# 5) Mejora "Ojo para las vasijas": sin pelea cerca, va a romper las que ve.
	if _companion_hunt_vase(body, delta):
		return
	_idle_orbit(body, delta)


## Habilidades de la IA (pedido del grupo: que tire más habilidades, no solo acompañar y pegar).
##   Maestro: su Senda de habilidad cuando conviene; si no, Bastonazo apenas tiene a alguien a
##   tiro; Garrocha para entrar a la pelea (con la Senda Caída, cae pegando).
##   Stewie: su Senda (Fortaleza si lo rodean, Caparazón Bala, Manantial si alguien está herido);
##   sin Senda, Caparazón para tanquear cuando lo rodean; Rodar para llegar o atravesar enemigos.
func _companion_try_skill(body: DuoCompanion, to_target: Vector3, reach: float) -> bool:
	var distance: float = to_target.length()
	var direction: Vector3 = to_target / distance if distance > 0.01 else body.facing
	var around: int = CombatQuery.in_circle(player.get_tree(), DamageInfo.Team.ENEMIES,
			body.global_position, 3.5).size()
	var ability_cd: AbilityCooldown = _ability_cd[body.identity]
	var dodge_cd: AbilityCooldown = _dodge_cd[body.identity]
	if body.identity == Body.MAESTRO:
		var path: StringName = senda(&"maestro", &"ability")
		if ability_cd.is_ready() and path != &"":
			var worth: bool = (path == &"guia" and distance <= 6.0) \
					or (path == &"combate" and around >= 1) \
					or (path == &"niebla" and distance <= 8.0)
			if worth:
				ability_cd.use()
				body.facing = direction
				body.busy = 2.0 if path == &"combate" else 0.4
				_maestro_senda_ability(body, direction)
				return true
		elif ability_cd.is_ready() and distance <= kd.bastonazo_length * 0.9 and distance > 1.2:
			ability_cd.use()
			body.facing = direction
			body.busy = kd.companion_bastonazo_charge + 0.25
			say("¡Bastonazo!", Color(0.95, 0.9, 0.8), 0.8)
			schedule(kd.companion_bastonazo_charge, _companion_bastonazo.bind(body, direction))
			return true
		# Garrocha: entra a la pelea saltando (se guarda una carga para esquivar).
		if dodge_cd.charges >= 2 and distance > reach + 2.5 and distance < kd.pole_distance + reach + 1.0:
			dodge_cd.use()
			body.dash(direction, minf(kd.pole_distance, distance - reach), kd.pole_duration)
			if senda(&"maestro", &"dodge") != &"":
				schedule(kd.pole_duration, _pole_landing.bind(body))
			return true
		return false
	# --- Stewie ---
	var stewie_path: StringName = senda(&"stewie", &"ability")
	if ability_cd.is_ready():
		var hurt: bool = player.health.ratio() < 0.75 or body.health.ratio() < 0.75
		if stewie_path == &"caparazon" and around >= 2:
			ability_cd.use()
			_companion_fortress(body)
			return true
		if stewie_path == &"embestida" and distance <= 7.0:
			ability_cd.use()
			_stewie_senda_ability(body)
			return true
		if stewie_path == &"espiritu" and hurt:
			ability_cd.use()
			_stewie_senda_ability(body)
			return true
		if stewie_path == &"" and around >= 3:
			ability_cd.use()
			body.invulnerable_shell = true
			body.busy = _refuge_duration()
			say("¡Caparazón!", Color(0.8, 0.95, 0.8), 0.8)
			schedule(_refuge_duration(), _end_companion_shell.bind(body))
			return true
	# Rodar: para llegar, o a través de los enemigos si tiene Senda de esquiva.
	var dodge_path: StringName = senda(&"stewie", &"dodge")
	if dodge_cd.charges >= 2 and (distance > kd.companion_roll_min_distance \
			or (dodge_path != &"" and distance > 1.0 and distance < kd.roll_distance)):
		dodge_cd.use()
		var start: Vector3 = body.global_position
		var roll_length: float = kd.roll_distance if dodge_path != &"" else minf(kd.roll_distance, distance - reach)
		body.dash(direction, roll_length, kd.roll_duration)
		if dodge_path != &"":
			schedule(kd.roll_duration, _roll_end.bind(body, start))
		return true
	return false


## Fortaleza del compañero: se mete en el caparazón y atrae a los enemigos un rato.
func _companion_fortress(body: DuoCompanion) -> void:
	body.invulnerable_shell = true
	body.busy = _refuge_duration()
	body.priority = 0.25
	say("¡Fortaleza!", Color(0.85, 0.95, 0.85), 0.9)
	schedule(_refuge_duration(), func() -> void:
		if is_instance_valid(body):
			body.invulnerable_shell = false
			body.priority = kd.companion_target_priority)


func _companion_bastonazo(body: DuoCompanion, direction: Vector3) -> void:
	if is_instance_valid(body) and not body.downed:
		var ratio: float = clampf(kd.companion_bastonazo_charge / _bastonazo_full_charge(), 0.0, 1.0)
		_fire_bastonazo(body, direction, ratio)


## Entre golpes gira alrededor del enemigo (cambia de lado cada tanto) y se acerca y se
## aleja un poco, como un aliado de IA de un beat 'em up: se mueve, pero no se va.
func _strafe_around(body: DuoCompanion, to_target: Vector3, delta: float) -> void:
	_strafe_time -= delta
	if _strafe_time <= 0.0:
		_strafe_time = randf_range(0.7, 1.4)
		_strafe_side = -_strafe_side if randf() < 0.7 else _strafe_side
		_strafe_radial = randf_range(-0.5, 0.35)
	var forward: Vector3 = to_target.normalized()
	var side := Vector3(-forward.z, 0.0, forward.x) * _strafe_side
	body.steer((side + forward * _strafe_radial).normalized(), body.move_speed * kd.companion_strafe, delta)
	body.facing = forward


## Sin pelea, da vueltas alrededor del jugador en vez de quedarse parado.
func _idle_orbit(body: DuoCompanion, delta: float) -> void:
	_orbit_angle += delta * 0.6
	var spot: Vector3 = player.global_position + Vector3(cos(_orbit_angle), 0.0,
			sin(_orbit_angle)) * kd.companion_idle_orbit
	var to_spot: Vector3 = spot - body.global_position
	to_spot.y = 0.0
	if to_spot.length() > 0.4:
		body.steer(to_spot.normalized(), body.move_speed * clampf(to_spot.length() / 3.0, 0.35, 1.0), delta)
	else:
		body.stop(delta)


## El aviso naranja que tiene encima, si hay uno.
func _threat_to(body: DuoCompanion) -> Node3D:
	for node: Node in player.get_tree().get_nodes_in_group(&"telegraphs"):
		var warning := node as Telegraph
		if warning != null and warning.contains(body.global_position):
			return warning
	return null


## Stewie se mete en el caparazón (o rueda); el Maestro salta con la garrocha.
## Usa los cooldowns y cargas de ese cuerpo. Devuelve false si no tenía con qué.
func _companion_evade(body: DuoCompanion, threat: Node3D) -> bool:
	var away: Vector3 = body.global_position - threat.global_position
	away.y = 0.0
	away = away.normalized() if away.length_squared() > 0.01 else Vector3.BACK
	var to_player: Vector3 = player.global_position - body.global_position
	to_player.y = 0.0
	if to_player.length_squared() > 0.01:
		away = (away + to_player.normalized() * 0.5).normalized()
	if body.identity == Body.STEWIE and _ability_cd[Body.STEWIE].is_ready():
		_ability_cd[Body.STEWIE].use()
		body.invulnerable_shell = true
		body.busy = _refuge_duration()
		schedule(_refuge_duration(), _end_companion_shell.bind(body))
		return true
	var dodge_cd: AbilityCooldown = _dodge_cd[body.identity]
	if dodge_cd.is_ready():
		dodge_cd.use()
		if body.identity == Body.MAESTRO:
			body.dash(away, kd.pole_distance, kd.pole_duration)
		else:
			body.dash(away, kd.roll_distance, kd.roll_duration)
		return true
	return false


func _end_companion_shell(body: DuoCompanion) -> void:
	if is_instance_valid(body):
		body.invulnerable_shell = false


## Se queda al lado del jugador, del lado contrario a los enemigos, y se recupera de a poco.
func _companion_retreat(body: DuoCompanion, _to_player: Vector3, _distance: float, delta: float) -> void:
	var nearest: Hurtbox = CombatQuery.nearest(player.get_tree(), DamageInfo.Team.ENEMIES,
			player.global_position)
	var spot: Vector3 = player.global_position
	if nearest != null:
		var away: Vector3 = player.global_position - nearest.global_position
		away.y = 0.0
		if away.length_squared() > 0.01:
			spot += away.normalized() * kd.follow_distance
	var to_spot: Vector3 = spot - body.global_position
	to_spot.y = 0.0
	if to_spot.length() > 0.6:
		body.steer(to_spot.normalized(), body.move_speed, delta)
	else:
		body.stop(delta)
	var threat_near: Hurtbox = CombatQuery.nearest(player.get_tree(), DamageInfo.Team.ENEMIES,
			body.global_position, kd.companion_safe_radius)
	if threat_near == null:
		body.health.heal(body.health.max_health * kd.companion_regen * delta)


## Prioridades: 1) el enemigo que está por pegarle al jugador, 2) lo que golpea el jugador,
## 3) el que lo ataca a él, 4) el más cercano al jugador si está encima. Mantiene el
## objetivo un rato para no cambiar a cada rato.
func _choose_ai_target(body: DuoCompanion, delta: float) -> Node3D:
	_ai_target_time -= delta
	if not is_instance_valid(_ai_target):
		_ai_target = null
	if _ai_target_time > 0.0 and _ai_target != null and _is_valid_ai_target(_ai_target):
		return _ai_target
	var chosen: Node3D = _enemy_threatening(player.global_position)
	if chosen == null:
		chosen = _companion_target()
	if chosen == null:
		var near_body: Hurtbox = CombatQuery.nearest(player.get_tree(), DamageInfo.Team.ENEMIES,
				body.global_position, kd.companion_defend_radius)
		chosen = near_body.receiver as Node3D if near_body != null else null
	if chosen == null:
		var near_player: Hurtbox = CombatQuery.nearest(player.get_tree(), DamageInfo.Team.ENEMIES,
				player.global_position, kd.companion_defend_radius)
		chosen = near_player.receiver as Node3D if near_player != null else null
	_ai_target = chosen
	_ai_target_time = kd.companion_target_commit if chosen != null else 0.0
	return chosen


func _is_valid_ai_target(target: Node3D) -> bool:
	if not is_instance_valid(target):
		return false
	var enemy := target as Combatant
	# A los dormidos del laberinto no se les pega (despiertan y se pierde el desafío).
	if enemy is Enemy and (enemy as Enemy).asleep:
		return false
	return enemy != null and enemy.is_targetable() \
			and enemy.global_position.distance_to(player.global_position) <= kd.companion_target_range


## El enemigo cuyo aviso naranja tiene encima al jugador (va a defenderlo).
func _enemy_threatening(point: Vector3) -> Node3D:
	for node: Node in player.get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy != null and enemy.is_targetable() and enemy.threatens(point) \
				and enemy.global_position.distance_to(player.global_position) <= kd.companion_target_range:
			return enemy
	return null


## Si el jugador ya está pegado al objetivo, lo rodea para pegarle del otro lado.
func _approach_direction(body: DuoCompanion, target: Node3D, reach: float) -> Vector3:
	var goal: Vector3 = target.global_position
	var player_side: Vector3 = target.global_position - player.global_position
	player_side.y = 0.0
	if player_side.length() < 3.0 and player_side.length() > 0.01:
		goal += player_side.normalized() * reach * 0.8
	var direction: Vector3 = goal - body.global_position
	direction.y = 0.0
	return direction.normalized() if direction.length_squared() > 0.01 else body.facing


## Si está adentro de una zona de sombra, la dirección para salir. Si no, Vector3.ZERO.
func _hazard_exit(body: DuoCompanion) -> Vector3:
	for node: Node in player.get_tree().get_nodes_in_group(&"hazards"):
		var zone := node as ShadowZone
		if zone == null:
			continue
		var away: Vector3 = body.global_position - zone.global_position
		away.y = 0.0
		if away.length() < zone.radius + 0.3:
			return away.normalized() if away.length() > 0.05 else Vector3.RIGHT
	return Vector3.ZERO


## Ataca a lo mismo que el jugador: lo último que golpeó, si sigue vivo y cerca.
func _companion_target() -> Node3D:
	if not is_instance_valid(_player_target):
		_player_target = null
		return null
	var target := _player_target as Combatant
	if target == null or not target.is_targetable() or (target is Enemy and (target as Enemy).asleep):
		return null
	if target.global_position.distance_to(player.global_position) > kd.companion_target_range:
		return null
	return target


func _companion_basic(body: DuoCompanion, direction: Vector3 = Vector3.ZERO) -> void:
	var facing: Vector3 = direction if direction != Vector3.ZERO else body.facing
	if body.identity == Body.MAESTRO:
		var total: float = 0.0
		for d: float in kd.staff_step_durations:
			total += d
		body.attack_timer = total * kd.companion_attack_pace
		body.busy = total
		for i: int in 3:
			schedule(0.12 + i * kd.staff_step_durations[0], _companion_staff_hit.bind(body, facing, i))
	else:
		body.attack_timer = headbutt_interval() * kd.companion_attack_pace
		body.busy = 0.3
		schedule(0.12, _companion_headbutt_hit.bind(body, facing))


func _companion_staff_hit(body: DuoCompanion, facing: Vector3, index: int) -> void:
	if is_instance_valid(body) and not body.downed:
		_maestro_staff(body, body.facing if facing == Vector3.ZERO else facing, index)


func _companion_headbutt_hit(body: DuoCompanion, facing: Vector3) -> void:
	if is_instance_valid(body) and not body.downed:
		_stewie_headbutt(body, facing)


## Lección del Maestro: Stewie copia cada técnica que hace el Maestro.
func _mirror(slot_kind: Slot, direction: Vector3 = Vector3.ZERO) -> void:
	if _relay_effect != &"lesson" or not _companion_ready():
		return
	var aim: Vector3 = direction if direction != Vector3.ZERO else player.aim_direction
	match slot_kind:
		Slot.BASIC:
			companion.attack_timer = 0.0
			_companion_basic(companion, aim)
		Slot.ABILITY:
			companion.invulnerable_shell = true
			companion.busy = _refuge_duration()
			schedule(_refuge_duration(), func() -> void: companion.invulnerable_shell = false)
		Slot.DODGE:
			companion.knockback_velocity = aim * (kd.roll_distance / kd.roll_duration)


# --- Cambio y Relevo Total ---

## Pasás a manejar al otro: el que entra cae donde estabas vos (con su entrada, que pega)
## y el que sale pasa a donde estaba el otro. La cámara no salta.
func _switch(total: bool) -> void:
	cancel_scheduled()
	_charging = false
	_hide_chi_charge()
	player.end_action()
	_end_relay()
	var old_controlled: Body = controlled
	_hp[old_controlled] = player.health.current
	_hp[_other(old_controlled)] = companion.health.current
	controlled = _other(old_controlled)
	_apply_controlled_body()
	_dress_companion()
	_entrance()
	if total:
		_start_relay()


func _entrance() -> void:
	if controlled == Body.MAESTRO:
		# Cae con la garrocha.
		player.visual.position.y = 2.0
		var tween: Tween = player.create_tween()
		tween.tween_property(player.visual, "position:y", 0.0, 0.25).set_ease(Tween.EASE_IN)
	else:
		# Cae rodando.
		var tween: Tween = player.create_tween()
		tween.tween_property(player.visual, "rotation:x", TAU, 0.3)
		tween.tween_callback(func() -> void: player.visual.rotation.x = 0.0)
	Fx.ring_burst(_world(), player.global_position, kd.entrance_radius, player.slot.color)
	say("¡Te toca, %s!" % BODY_NAMES[controlled], Color.WHITE)
	# La entrada pega: golpe en área que empuja (DECISIONES 2026-11-13).
	var info: DamageInfo = _hit(player, kd.entrance_damage)
	info.knockback = kd.entrance_knockback
	info.stun = kd.entrance_stun
	info.hitstop = Balance.combat.hitstop_heavy
	info.shake = Balance.combat.shake_heavy * 0.4
	Combat.deliver(info, CombatQuery.in_circle(player.get_tree(), DamageInfo.Team.ENEMIES,
			player.global_position, kd.entrance_radius))


func _start_relay() -> void:
	Events.ultimate_used.emit(player)
	_relay_time = kd.relay_duration
	if controlled == Body.STEWIE:
		_relay_effect = &"ancestral"
		var bonus_max: float = stewie_max_health() * (1.0 + kd.ancestral_health_bonus)
		var ratio: float = player.health.ratio()
		player.health.max_health = bonus_max
		player.health.current = bonus_max * ratio
		var tween: Tween = player.create_tween()
		tween.tween_property(player.visual, "scale", Vector3.ONE * kd.ancestral_scale, 0.3) \
				.set_trans(Tween.TRANS_BACK)
		say("¡Forma Ancestral!", Color(0.8, 0.95, 0.8), 1.4)
	else:
		_relay_effect = &"lesson"
		say("¡Lección del Maestro!", Color(0.95, 0.9, 0.8), 1.4)
	Events.camera_shake_requested.emit(Balance.combat.shake_heavy * 0.5)
	_companion_joins()


## Relevo Total: el compañero salta al lado tuyo pegando en área (antes podía quedarse lejos
## pegándole al aire; pedido del grupo).
func _companion_joins() -> void:
	if not _companion_ready():
		return
	companion.retreating = false
	companion.busy = 0.0
	companion.global_position = _relay_spot()
	companion.reset_physics_interpolation()
	Fx.ring_burst(_world(), companion.global_position, kd.relay_join_radius, player.slot.color, 0.35)
	var info: DamageInfo = _hit(companion, kd.relay_join_damage)
	info.knockback = 6.0
	info.hitstop = Balance.combat.hitstop_heavy
	Combat.deliver(info, CombatQuery.in_circle(player.get_tree(), DamageInfo.Team.ENEMIES,
			companion.global_position, kd.relay_join_radius))


## Durante el Relevo Total, el compañero pelea pegado al jugador, del lado hacia donde apunta.
func _relay_spot() -> Vector3:
	var aim: Vector3 = player.aim_direction
	var side := Vector3(-aim.z, 0.0, aim.x)
	return player.global_position + side * 1.4 + aim * 0.6


func _relay_companion_think(body: DuoCompanion, delta: float) -> void:
	var to_spot: Vector3 = _relay_spot() - body.global_position
	to_spot.y = 0.0
	if to_spot.length() > 0.5:
		body.steer(to_spot.normalized(), body.move_speed * 1.6, delta)
	else:
		body.stop(delta)
	body.facing = player.aim_direction
	# Fuera de la Lección (que copia al Maestro), pega por su cuenta a lo que tiene adelante.
	if _relay_effect != &"lesson" and body.attack_timer <= 0.0 and body.busy <= 0.0 \
			and CombatQuery.nearest(player.get_tree(), DamageInfo.Team.ENEMIES, body.global_position, 3.0) != null:
		_companion_basic(body, player.aim_direction)
		body.attack_timer /= kd.companion_attack_pace


func _end_relay() -> void:
	if _relay_effect == &"ancestral":
		var ratio: float = player.health.ratio()
		player.health.max_health = stewie_max_health()
		player.health.current = maxf(player.health.max_health * ratio, 1.0)
		var tween: Tween = player.create_tween()
		tween.tween_property(player.visual, "scale", Vector3.ONE, 0.25)
	_relay_effect = &""
	_relay_time = 0.0


func _controlled_scale() -> float:
	return kd.ancestral_scale if _relay_effect == &"ancestral" else 1.0


# --- Caída ---

## Si cae el que controlás y el otro está en pie, pasás al otro.
func handle_owner_death(_info: DamageInfo) -> bool:
	if not _companion_ready():
		return false  # cayeron los dos: cae el jugador
	var fallen: Body = controlled
	_switch(false)
	_hp[fallen] = 0.0
	companion.health.current = 1.0
	companion.set_downed(true, kd.fallen_revive_time)
	say("¡%s cayó! Se levanta en %d s" % [BODY_NAMES[fallen], roundi(kd.fallen_revive_time)],
			Color(1.0, 0.7, 0.7))
	return true


func _on_companion_died(_info: DamageInfo) -> void:
	companion.set_downed(true, kd.fallen_revive_time)
	say("¡%s cayó! Se levanta en %d s" % [BODY_NAMES[companion.identity],
			roundi(kd.fallen_revive_time)], Color(1.0, 0.7, 0.7))


func player_is_down() -> bool:
	return player.health.is_dead


func revive_companion() -> void:
	companion.set_downed(false)
	companion.health.restore_full()
	companion.health.current = companion.health.max_health * kd.fallen_revive_health
	Fx.ring_burst(_world(), companion.global_position, 1.5, player.slot.color)


# --- Puntos de daño para la barra y el objetivo de la IA ---

func _on_damage_dealt(_info: DamageInfo, target: Node3D) -> void:
	_player_target = target


## El compañero también carga la barra de Relevo Total.
func on_companion_damage(info: DamageInfo) -> void:
	add_ult(info.final_amount * data.ult_per_damage_dealt)


# --- Cuerpos ---

func _apply_controlled_body() -> void:
	var is_maestro: bool = controlled == Body.MAESTRO
	var height: float = kd.maestro_height if is_maestro else kd.stewie_height
	var radius: float = kd.maestro_radius if is_maestro else kd.stewie_radius
	player.rebuild_body(height, radius)
	player.visual.scale = Vector3.ONE
	player.health.max_health = _max_health_of(controlled)
	player.health.is_dead = false
	player.health.current = clampf(_hp.get(controlled, player.health.max_health), 1.0,
			player.health.max_health)
	player.health.changed.emit(player.health.current, player.health.max_health)
	data.move_speed = kd.maestro_move_speed if is_maestro else kd.stewie_move_speed
	player.data = data
	dodge_cooldown = _dodge_cd[controlled]
	if _extras != null:
		_extras.queue_free()
	_extras = Node3D.new()
	player.visual.add_child(_extras)
	_add_body_extras(_extras, controlled, height, radius)
	_bonded = false


func _dress_companion() -> void:
	if companion == null:
		return
	var body: Body = _other(controlled)
	var is_maestro: bool = body == Body.MAESTRO
	var height: float = kd.maestro_height if is_maestro else kd.stewie_height
	var radius: float = kd.maestro_radius if is_maestro else kd.stewie_radius
	var speed: float = kd.maestro_move_speed if is_maestro else kd.stewie_move_speed
	companion.become(body, height, radius, player.slot.color, speed, _max_health_of(body),
			_hp.get(body, _max_health_of(body)))
	companion.name = "Companion_%s" % BODY_NAMES[body]
	if not companion.died.is_connected(_on_companion_died):
		companion.died.connect(_on_companion_died)
		Events.hit_landed.connect(_on_any_hit)
	_add_body_extras(companion.extras(), body, height, radius)
	_bonded = false


func _on_any_hit(info: DamageInfo, target: Node3D) -> void:
	if companion != null and info.attacker == companion and target != companion:
		on_companion_damage(info)


## Caparazón para Stewie, bastón para el Maestro.
func _add_body_extras(parent: Node3D, body: int, height: float, radius: float) -> void:
	if body == Body.STEWIE:
		var shell := MeshInstance3D.new()
		var dome := SphereMesh.new()
		dome.radius = radius * 1.15
		dome.height = height * 0.9
		dome.is_hemisphere = true
		shell.mesh = dome
		shell.position.y = height * 0.45
		shell.material_override = Fx.flat_material(SHELL_COLOR)
		parent.add_child(shell)
	else:
		var staff := MeshInstance3D.new()
		var stick := CylinderMesh.new()
		stick.top_radius = 0.04
		stick.bottom_radius = 0.05
		stick.height = height * 1.05
		staff.mesh = stick
		staff.position = Vector3(radius + 0.12, height * 0.5, -0.15)
		staff.material_override = Fx.flat_material(STAFF_COLOR)
		parent.add_child(staff)


func _world() -> Node:
	return player.get_parent()


func debug_lines() -> Array[String]:
	var other: Body = _other(controlled)
	var companion_state: String = "?"
	if companion != null:
		companion_state = "caído %.0f s" % companion.downed_time if companion.downed \
				else "%d/%d" % [roundi(companion.health.current), roundi(companion.health.max_health)]
	var lines: Array[String] = [
		"Controlás: %s · %s (IA): %s" % [BODY_NAMES[controlled], BODY_NAMES[other], companion_state],
		"Stewie %s · Vínculo %s" % [FORM_NAMES[stewie_form()], "sí (+10%)" if is_bonded() else "no"],
	]
	var ability_name: String = "Bastonazo" if controlled == Body.MAESTRO else "Refugio"
	var dodge_name: String = "Garrocha" if controlled == Body.MAESTRO else "Rodar"
	var ability_cd: AbilityCooldown = _ability_cd[controlled]
	lines.append("%s %s · %s %d/%d" % [ability_name, "listo" if ability_cd.is_ready()
			else "%.1f s" % ability_cd.time_until_ready(), dodge_name, dodge_cooldown.charges,
			dodge_cooldown.max_charges])
	var relay: String = "Relevo Total %d%%" % roundi(ult_charge)
	if _relay_time > 0.0:
		relay = "%s %.1f s" % ["FORMA ANCESTRAL" if _relay_effect == &"ancestral" else "LECCIÓN",
				_relay_time]
	lines.append("Cambio %s · %s" % ["listo" if switch_cooldown.is_ready()
			else "%.1f s" % switch_cooldown.time_until_ready(), relay])
	return lines


# --- HUD ---

## Dos mini retratos con el que se controla resaltado (GDD, Interfaz).
func hud_chips() -> Array[String]:
	return BODY_NAMES


func hud_chip_active() -> int:
	return int(controlled)


## Barra de Relevo Total.
func hud_bar() -> Dictionary:
	if _relay_time > 0.0:
		return {"label": ("FORMA ANCESTRAL" if _relay_effect == &"ancestral" else "LECCIÓN") \
				+ " %d s" % ceili(_relay_time), "value": _relay_time / kd.relay_duration,
				"color": Color(0.75, 0.95, 0.85), "pulse": true}
	return {"label": "Relevo Total" + (" (RB / Q)" if ult_charge >= 100.0 else ""),
			"value": ult_charge / 100.0, "color": Color(0.75, 0.95, 0.85), "pulse": ult_charge >= 100.0}


func hud_abilities() -> Array[Dictionary]:
	var is_maestro: bool = controlled == Body.MAESTRO
	return [cooldown_slot("Bastonazo" if is_maestro else "Refugio", _ability_cd[controlled]),
			cooldown_slot("Garrocha" if is_maestro else "Rodar", dodge_cooldown),
			cooldown_slot("Cambio", switch_cooldown)]


# --- Sendas ---

## La Senda que tiene un hueco ("caparazon", "guia"...), o &"" si está en Base.
func senda(body: StringName, slot_name: StringName) -> StringName:
	for upgrade_id: Variant in RunState.get_upgrades(player.slot.index):
		var text: String = String(upgrade_id)
		var prefix: String = "senda_%s_%s_" % [body, slot_name]
		if text.begins_with(prefix):
			return StringName(text.substr(prefix.length()))
	return &""


func senda_level(body: StringName, slot_name: StringName) -> int:
	var path: StringName = senda(body, slot_name)
	if path == &"":
		return 0
	return RunState.upgrade_count(player.slot.index, StringName("senda_%s_%s_%s" % [body, slot_name, path]))


## Nivel 2 = 50% más fuerte.
func senda_power(body: StringName, slot_name: StringName) -> float:
	return 1.5 if senda_level(body, slot_name) >= 2 else 1.0


func headbutt_interval() -> float:
	match senda(&"stewie", &"basic"):
		&"caparazon":
			return kd.headbutt_interval * 1.4
		&"embestida":
			return kd.headbutt_interval * 0.5
	return kd.headbutt_interval


func staff_combo_length() -> int:
	return 5 if senda(&"maestro", &"basic") == &"combate" else 3


func _is_maestro(source: Node3D) -> bool:
	return (source == player and controlled == Body.MAESTRO) \
			or (source == companion and companion != null and companion.identity == Body.MAESTRO)


## Golpe Guía marca; Bastón Nublado ralentiza.
func _apply_maestro_basic_senda(targets: Array[Hurtbox]) -> void:
	var path: StringName = senda(&"maestro", &"basic")
	for hurtbox: Hurtbox in targets:
		var enemy := hurtbox.receiver as Combatant
		if enemy == null:
			continue
		if path == &"guia":
			enemy.status.apply(StatusEffects.MARKED, 4.0 * senda_power(&"maestro", &"basic"))
		elif path == &"niebla":
			enemy.status.apply(StatusEffects.SLOW, 1.5 * senda_power(&"maestro", &"basic"))


func _spin_hit(source: Node3D, spin_radius: float, damage: float) -> void:
	var info: DamageInfo = _hit(source, damage)
	info.knockback = 3.0
	Combat.deliver(info, CombatQuery.in_circle(player.get_tree(), DamageInfo.Team.ENEMIES,
			source.global_position, spin_radius))
	Fx.ring_burst(_world(), source.global_position, spin_radius, player.slot.color, 0.2)


## Burbuja: escupe agua; daña enemigos y cura al aliado que atraviesa.
func _fire_bubble(source: Node3D, direction: Vector3, power: float) -> void:
	if _bubbles == null:
		_bubbles = ProjectilePool.new()
		_bubbles.top_level = true
		add_child(_bubbles)
		var mesh := SphereMesh.new()
		mesh.radius = 0.22
		mesh.height = 0.44
		_bubbles.setup(mesh, Fx.flat_material(DuoZone.HEAL_COLOR, 1.5), 8)
	var info: DamageInfo = _hit(source, kd.headbutt_damage * power)
	info.is_melee = false
	var from: Vector3 = source.global_position + Vector3.UP * 0.6
	_bubbles.fire(from, direction, 16.0, 7.0, 0.3, info, DamageInfo.Team.ENEMIES)
	# Cura a los aliados que estén en el camino.
	for node: Node in player.get_tree().get_nodes_in_group(&"enemy_targets"):
		var ally := node as Combatant
		if ally == null or ally == source or not ally.is_targetable():
			continue
		var closest: Vector3 = Geometry3D.get_closest_point_to_segment(ally.global_position, from,
				from + direction * 7.0)
		if Vector2(closest.x - ally.global_position.x, closest.z - ally.global_position.z).length() < 1.0:
			ally.health.heal(5.0 * power)


func _stewie_senda_ability(source: Node3D) -> void:
	var power: float = senda_power(&"stewie", &"ability")
	match senda(&"stewie", &"ability"):
		&"caparazon":
			# Fortaleza: Refugio que provoca a los cercanos y devuelve 30% del daño.
			_refuge()
			_fortress_until = Time.get_ticks_msec() + int(_refuge_duration() * 1000.0)
			say("¡Fortaleza!", Color(0.85, 0.95, 0.85))
		&"embestida":
			# Caparazón Bala: rebota entre hasta 5 enemigos.
			var hit: Array[Node] = []
			var from: Vector3 = source.global_position
			for i: int in 5:
				var next: Hurtbox = CombatQuery.nearest(player.get_tree(), DamageInfo.Team.ENEMIES, from, 7.0)
				if next == null or hit.has(next.receiver):
					var candidates: Array[Hurtbox] = []
					for h: Hurtbox in CombatQuery.in_circle(player.get_tree(), DamageInfo.Team.ENEMIES, from, 7.0):
						if not hit.has(h.receiver):
							candidates.append(h)
					if candidates.is_empty():
						break
					next = candidates[0]
				hit.append(next.receiver)
				schedule(0.08 * i, _shell_hit.bind(source, next, 30.0 * power))
				from = next.global_position
			say("¡Caparazón Bala!", Color(0.85, 0.95, 0.85))
		&"espiritu":
			var spring := DuoZone.new()
			_world().add_child(spring)
			spring.global_position = Vector3(source.global_position.x, 0.0, source.global_position.z)
			spring.setup(DuoZone.Kind.HEAL, 3.0, 5.0, 6.0 * power)
			say("¡Manantial!", DuoZone.HEAL_COLOR)


func _shell_hit(source: Node3D, target: Hurtbox, damage: float) -> void:
	if not is_instance_valid(target) or not target.is_targetable():
		return
	var info: DamageInfo = _hit(source if is_instance_valid(source) else player, damage)
	info.knockback = 5.0
	target.take_hit(info)
	Fx.ring_burst(_world(), target.global_position, 1.0, player.slot.color, 0.15)


func _maestro_senda_ability(source: Node3D, direction: Vector3) -> void:
	var power: float = senda_power(&"maestro", &"ability")
	match senda(&"maestro", &"ability"):
		&"guia":
			# Bendición: escudo y +20% de daño por 6 s a Stewie y al aliado más cercano.
			var blessed: Array[Combatant] = []
			if companion != null and companion.is_targetable():
				blessed.append(companion)
			var ally: Combatant = _nearest_ally(source.global_position, 8.0)
			if ally != null:
				blessed.append(ally)
			for target: Combatant in blessed:
				target.health.add_shield(30.0 * power)
				Fx.ring_burst(_world(), target.global_position, 1.4, Color(1.0, 0.95, 0.8), 0.3)
			_blessing_until = Time.get_ticks_msec() + 6000
			say("¡Bendición!", Color(1.0, 0.95, 0.8))
		&"combate":
			# Torbellino: gira el bastón 2 s pegándole a todo alrededor.
			if source == player:
				player.start_action(2.0, 0.6)
			for i: int in 8:
				schedule(0.25 * i, _spin_hit.bind(source, 2.5, 12.0 * power))
			say("¡Torbellino!", Color.WHITE)
		&"niebla":
			var fog := DuoZone.new()
			_world().add_child(fog)
			var at: Vector3 = source.global_position + direction * 4.0
			fog.global_position = Vector3(at.x, 0.0, at.z)
			fog.setup(DuoZone.Kind.FOG, 4.0 * (1.0 + (power - 1.0) * 0.5), 5.0)
			say("¡Niebla de los Valles!", DuoZone.FOG_COLOR)


## Al caer de la Garrocha: según la Senda, golpe en área, escudo o nube.
func _pole_landing(source: Node3D) -> void:
	var power: float = senda_power(&"maestro", &"dodge")
	match senda(&"maestro", &"dodge"):
		&"combate":
			_spin_hit(source, 2.5, 30.0 * power)
		&"guia":
			for target: Combatant in [companion as Combatant, _nearest_ally(source.global_position, 3.0)]:
				if target != null and is_instance_valid(target) and target.is_targetable() \
						and target.global_position.distance_to(source.global_position) <= 3.0:
					target.health.add_shield(25.0 * power)
		&"niebla":
			var cloud := DuoZone.new()
			_world().add_child(cloud)
			cloud.global_position = Vector3(source.global_position.x, 0.0, source.global_position.z)
			cloud.setup(DuoZone.Kind.CLOUD, 3.0, 4.0 * power)


## Al terminar de rodar: según la Senda, empuja, corta o deja una estela que cura.
func _roll_end(source: Node3D, start: Vector3) -> void:
	var power: float = senda_power(&"stewie", &"dodge")
	var path: StringName = senda(&"stewie", &"dodge")
	var end: Vector3 = source.global_position
	if path == &"caparazon" or path == &"embestida":
		var info: DamageInfo = _hit(source, 20.0 * power if path == &"embestida" else 0.0)
		info.knockback = 8.0 if path == &"caparazon" else 3.0
		Combat.deliver(info, CombatQuery.in_line(player.get_tree(), DamageInfo.Team.ENEMIES,
				start, end, 1.6))
	elif path == &"espiritu":
		var trail := HasteTrail.new()
		_world().add_child(trail)
		trail.setup(null, start, end, 1.8, 2.5, 1.5, DuoZone.HEAL_COLOR)
		var spring := DuoZone.new()
		_world().add_child(spring)
		spring.global_position = (start + end) * 0.5
		spring.setup(DuoZone.Kind.HEAL, 1.6, 2.5, 3.0 * power)


func _nearest_ally(from: Vector3, max_distance: float) -> Combatant:
	var best: Combatant = null
	var best_distance: float = max_distance
	for node: Node in player.get_tree().get_nodes_in_group(&"players"):
		var ally := node as Combatant
		if ally == null or ally == player or not ally.is_targetable():
			continue
		var d: float = ally.global_position.distance_to(from)
		if d < best_distance:
			best_distance = d
			best = ally
	return best


## Fortaleza: mientras dura el Refugio, atrae a los enemigos.
func target_priority() -> float:
	return 0.25 if _fortress_active() else 1.0


## Fortaleza: devuelve 30% (45% en nivel 2) de los golpes que bloquea el Refugio.
func on_blocked_by_invulnerability(info: DamageInfo) -> void:
	if not _fortress_active() or info.attacker_team != DamageInfo.Team.ENEMIES:
		return
	var attacker := info.attacker as Combatant if is_instance_valid(info.attacker) else null
	if attacker == null or not attacker.is_targetable():
		return
	var reflected: DamageInfo = make_hit(info.amount * 0.3 * senda_power(&"stewie", &"ability"))
	reflected.is_crit = false
	reflected.tags.append(&"reflect")
	attacker.receive_hit(reflected)


func _fortress_active() -> bool:
	return Time.get_ticks_msec() < _fortress_until


# --- Mejora: Ojo para las vasijas ---

const VASE_LINES: Array[Array] = [
	["Esa vasija tiene algo adentro. Lo presiento.", "El bastón también sirve para esto.",
			"Paciencia, alumno: primero la vasija."],
	["¡Esa vasija me mira raro!", "¡Vasija! ¡VASIJA!", "Dejá, yo la rompo."],
]

var _vase_target: Vase


## Si tiene la mejora y no hay enemigos cerca del jugador, va hasta la vasija más cercana
## y la rompe. Devuelve true si se ocupó de eso este frame.
func _companion_hunt_vase(body: DuoCompanion, delta: float) -> bool:
	if not has_upgrade(&"duo_rompe_vasijas"):
		return false
	if CombatQuery.nearest(player.get_tree(), DamageInfo.Team.ENEMIES, player.global_position,
			kd.companion_vase_range) != null:
		return false
	if _vase_target == null or not is_instance_valid(_vase_target) or not _vase_target.is_targetable() \
			or _vase_target.global_position.distance_to(player.global_position) > kd.companion_vase_range + 2.0:
		_vase_target = _nearest_vase()
		if _vase_target == null:
			return false
		say(VASE_LINES[body.identity].pick_random(), Color(0.95, 0.9, 0.8), 0.6)
	var to_vase: Vector3 = _vase_target.global_position - body.global_position
	to_vase.y = 0.0
	var reach: float = (kd.staff_range if body.identity == Body.MAESTRO else kd.headbutt_range) * 0.8
	if to_vase.length() > reach:
		body.steer(to_vase.normalized(), body.move_speed, delta)
	else:
		body.facing = to_vase.normalized()
		body.stop(delta)
		if body.attack_timer <= 0.0:
			_companion_basic(body)
	return true


func _nearest_vase() -> Vase:
	var best: Vase = null
	var best_distance: float = kd.companion_vase_range
	for node: Node in player.get_tree().get_nodes_in_group(&"breakables"):
		var vase := node as Vase
		if vase == null or not vase.is_targetable():
			continue
		var d: float = vase.global_position.distance_to(player.global_position)
		if d < best_distance:
			best_distance = d
			best = vase
	return best


## Mejora de la tienda "Vínculo eterno": llega más lejos y da más.
func _bond_distance() -> float:
	return 14.0 if has_upgrade(&"duo_vinculo_eterno") else kd.bond_distance + hero(&"maestro_vinculo")


func _bond_bonus() -> float:
	return (0.15 if has_upgrade(&"duo_vinculo_eterno") else kd.bond_bonus) + upgrade_value(&"duo_vinculo_fuerte")


## Chi concentrado (mejora): el Bastonazo se carga más rápido.
func _bastonazo_full_charge() -> float:
	return kd.bastonazo_full_charge * (1.0 - upgrade_value(&"maestro_bastonazo_veloz"))


## Caparazón cómodo (mejora): el Refugio dura más.
func _refuge_duration() -> float:
	return kd.refuge_duration + upgrade_value(&"stewie_refugio_largo")


func ability_cooldowns() -> Array[AbilityCooldown]:
	return [_ability_cd[controlled]]
