class_name CrocoKit
extends CharacterKit
## Mercenario Croco, el Llanero Solitario (KITS_MVP.md).
##   Arma Adaptativa: según la distancia al enemigo apuntado, escopeta, pistola o rifle.
##     El primer disparo después de cada cambio pega +30%.
##   Tiro por Contrato: se planta, carga hasta 1,5 s y atraviesa todo.
##   Ruta de Escape: voltereta con señuelo y rastro que acelera a los aliados.
##   Riel (definitiva): rayo de 4 s que gira lento; después, 3 s solo pistola.
## La Recompensa sobre los élites llega con los élites (Fase 3).

enum Mode { SHOTGUN, PISTOL, RIFLE }

const MODE_NAMES: Array[String] = ["Escopeta", "Pistola", "Rifle"]
const BULLET_COLOR := Color(0.92, 0.94, 1.0)
const BEAM_COLOR := Color(0.78, 0.9, 1.0, 0.85)
const STACK_KEY := &"contract_stacks"
const RINGS_SHADER: Shader = preload("res://assets/shaders/range_rings.gdshader")
const MARKER_SHADER: Shader = preload("res://assets/shaders/player_ring.gdshader")
## Margen exterior de los aros, más allá del límite del rifle.
const RINGS_OUTER_MARGIN := 2.0
## Que el cartel con el nombre del arma no aparezca más seguido que esto.
const MODE_TEXT_COOLDOWN := 0.6

## Bala reforzada (mejora): cuánto dura el daño extra que reciben.
const REINFORCED_TIME := 4.0
## Rastro llameante (mejora): % de la vida actual por segundo.
const TRAIL_BURN := 0.03
## Riel potenciador (mejora): cuánto dura el +20% de los aliados.
const RAIL_BOOST_TIME := 4.0
## Acelerador Espiritual (reliquia): cura por enemigo que muere con el Riel.
const ACCELERATOR_HEAL := 2.0
## Potenciador inestable (reliquia): anillos de adentro hacia afuera.
const BLAST_DELAY := 1.0
const BLAST_RADII: Array[float] = [2.0, 4.0, 6.0]
const BLAST_DAMAGE: Array[float] = [100.0, 75.0, 50.0]
const BLAST_STUN := 1.0
const BLAST_ALLY_DAMAGE := 25.0

var kd: CrocoKitData
var mode: Mode = Mode.PISTOL
var contract_cooldown: AbilityCooldown
## True si el próximo disparo lleva el bonus por cambio de modo.
var switch_bonus_ready: bool = false

var _attack_timer: float = 0.0
var _bullets: ProjectilePool
var _charging: bool = false
var _charge: float = 0.0
var _aim_line: MeshInstance3D
var _rail_time: float = 0.0
var _rail_direction: Vector3 = Vector3.FORWARD
var _rail_tick: float = 0.0
var _rail_beam: GlowBeam
var _overheat: float = 0.0
## Arma trabada mientras dispara (opción A).
var locked: bool = false
var _lock_target: Hurtbox
var _since_trigger: float = 99.0
var _mode_text_cooldown: float = 0.0
var _aimed: Hurtbox
var _rings: MeshInstance3D
var _rings_material: ShaderMaterial
var _rings_strength: float = 0.0
var _marker: MeshInstance3D
var _marker_material: ShaderMaterial
var _weapon: CrocoWeapon
## Un rato con el francotirador en la mano después de tirar el Contrato.
var _snipe_left: float = 0.0


func _setup() -> void:
	Events.enemy_died.connect(_on_enemy_died)
	kd = data.kit_data as CrocoKitData
	dodge_cooldown = AbilityCooldown.new(kd.dodge_recharge, kd.dodge_charges)
	contract_cooldown = AbilityCooldown.new(kd.contract_cooldown)
	_bullets = ProjectilePool.new()
	_bullets.name = "BulletPool"
	_bullets.top_level = true
	add_child(_bullets)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.09, 0.09, 0.4)
	_bullets.setup(mesh, Fx.flat_material(BULLET_COLOR, 1.5), 24)
	_bullets.glow = ProjectileGlow.make(data.effect_style, player.slot.color)
	_aim_line = Fx.make_beam_mesh(Color(BEAM_COLOR, 0.25), 0.08)
	_aim_line.top_level = true
	_aim_line.visible = false
	add_child(_aim_line)
	_rail_beam = GlowBeam.new()
	add_child(_rail_beam)
	_build_range_visuals()
	_weapon = CrocoWeapon.new()
	_weapon.name = "Weapon"
	add_child(_weapon)
	for model: PlayerModel in player.all_models():
		model.loop_animation(&"Aim")
		for material: StandardMaterial3D in _weapon.attach(model):
			player.register_flash_material(material)


func _tick(delta: float) -> void:
	contract_cooldown.tick(cd_delta(delta))
	_attack_timer -= delta
	_overheat = maxf(_overheat - delta, 0.0)
	_mode_text_cooldown -= delta
	_update_lock(delta)
	_update_mode()
	_update_range_visuals(delta)
	if _charging:
		_update_charge(delta)
	if _rail_time > 0.0:
		_update_rail(delta)
	_update_weapon(delta)


## El arma muestra lo que está haciendo.
func _update_weapon(delta: float) -> void:
	_snipe_left -= delta
	var form: CrocoWeapon.Form = CrocoWeapon.Form.PISTOL
	if _rail_time > 0.0:
		form = CrocoWeapon.Form.CANNON
	elif _charging or _snipe_left > 0.0:
		form = CrocoWeapon.Form.SNIPER
	elif mode == Mode.SHOTGUN:
		form = CrocoWeapon.Form.SHOTGUN
	elif mode == Mode.RIFLE:
		form = CrocoWeapon.Form.RIFLE
	_weapon.set_form(form)
	_weapon.charge = 1.0 if _rail_time > 0.0 else (clampf(_charge / _full_charge(), 0.0, 1.0) if _charging else 0.0)


## El gesto del disparo: sostiene la puntería un poco más que el intervalo, así una ráfaga no baja el arma.
func _shot_animation(animation: StringName, hold: float) -> void:
	_snipe_left = 0.0
	_update_weapon(0.0)
	player.play_model_overlay(animation, _attack_timer * hold)


func _handle_input() -> void:
	var input: PlayerInput = player.slot.input
	if _rail_time > 0.0 or _charging:
		return
	if player.has_buffered(PlayerInput.Action.ABILITY) and contract_cooldown.is_ready() \
			and can_start_skill():
		player.consume_buffered(PlayerInput.Action.ABILITY)
		act(&"skill", [&"_start_charge"])
	elif input.is_held(PlayerInput.Action.ATTACK) and _attack_timer <= 0.0 and player.can_act():
		act(&"_fire", [mode])


func _start_skill() -> void:
	cancel_scheduled()
	player.end_action()


func _net_actions() -> Array[StringName]:
	return [&"_start_charge", &"_fire", &"_fire_contract", &"_cut_rail"]


func net_gauges() -> PackedFloat32Array:
	return [float(mode)]


func set_net_gauges(values: PackedFloat32Array) -> void:
	if not values.is_empty():
		mode = clampi(int(values[0]), 0, MODE_NAMES.size() - 1) as Mode


func move_speed_multiplier() -> float:
	return kd.rail_move_multiplier if _rail_time > 0.0 else 1.0


# --- Arma Adaptativa ---

## El enemigo apuntado: el más cercano a la mira dentro de un cono.
func aimed_enemy() -> Hurtbox:
	var best: Hurtbox = null
	var best_angle: float = deg_to_rad(kd.target_cone_deg)
	var here := Vector3(player.global_position.x, 0.0, player.global_position.z)
	for hurtbox: Hurtbox in CombatQuery.targets(player.get_tree(), DamageInfo.Team.ENEMIES):
		var to_enemy: Vector3 = hurtbox.flat_position() - here
		var distance: float = to_enemy.length()
		if distance < 0.01 or distance > kd.target_max_distance:
			continue
		var angle: float = player.aim_direction.angle_to(to_enemy)
		if angle < best_angle:
			best_angle = angle
			best = hurtbox
	return best


## Elige el modo según la distancia. Sin enemigo apuntado, se queda como está.
func mode_for_distance(distance: float) -> Mode:
	if distance <= kd.near_max_distance:
		return Mode.SHOTGUN
	if distance <= kd.mid_max_distance:
		return Mode.PISTOL
	return Mode.RIFLE


## Como mode_for_distance, pero con margen: para pasar a un modo más lejano hay que
## alejarse un poco más allá del límite, y para volver, acercarse un poco más acá.
func mode_with_hysteresis(distance: float) -> Mode:
	var farther: Mode = mode_for_distance(distance - kd.mode_hysteresis)
	if farther > mode:
		return farther
	var closer: Mode = mode_for_distance(distance + kd.mode_hysteresis)
	if closer < mode:
		return closer
	return mode


## Opción A: mientras dispara, el arma queda trabada. Se destraba si suelta el disparo un
## instante o si muere el enemigo con el que la trabó.
func _update_lock(delta: float) -> void:
	if not is_real():
		return
	if player.slot.input.is_held(PlayerInput.Action.ATTACK):
		_since_trigger = 0.0
	else:
		_since_trigger += delta
	if not locked:
		return
	var target_gone: bool = _lock_target != null and (not is_instance_valid(_lock_target) \
			or not _lock_target.is_targetable())
	if _since_trigger > kd.lock_release_time or target_gone:
		locked = false
		_lock_target = null


func _update_mode() -> void:
	if not is_real():
		return
	_aimed = aimed_enemy()
	if locked and _overheat <= 0.0:
		return
	var wanted: Mode = mode
	if _overheat > 0.0:
		wanted = Mode.PISTOL
	elif _aimed != null:
		wanted = mode_with_hysteresis(Vector3(player.global_position.x, 0.0,
				player.global_position.z).distance_to(_aimed.flat_position()))
	if wanted != mode:
		mode = wanted
		switch_bonus_ready = _overheat <= 0.0
		if _mode_text_cooldown <= 0.0:
			_mode_text_cooldown = MODE_TEXT_COOLDOWN
			say(MODE_NAMES[mode], Color(0.85, 0.9, 1.0), 0.75)


func _fire(with: int = -1) -> void:
	if with >= 0:
		mode = with as Mode
	if not locked:
		locked = true
		_lock_target = _aimed
	var bonus: float = 1.0 + (_switch_bonus() if switch_bonus_ready else 0.0)
	switch_bonus_ready = false
	player.face_aim_now()
	basic_recovery = true
	match mode:
		Mode.SHOTGUN:
			Sound.play("gun_shotgun", -5.0)
			_attack_timer = kd.shotgun_interval / attack_speed()
			player.start_action(0.25, 0.6)
			_shot_animation(&"Shotgun", 1.3)
			_weapon.fire(1.6)
			var pellets: int = kd.shotgun_pellets + int(upgrade_value(&"croco_escopeta_mas"))
			for i: int in pellets:
				var t: float = float(i) / maxf(pellets - 1, 1) - 0.5
				var spread: float = deg_to_rad(t * kd.shotgun_spread_deg
						+ Combat.rng.randf_range(-3.0, 3.0))
				var info: DamageInfo = make_hit(kd.shotgun_damage * bonus, DamageInfo.Kind.BASIC)
				info.knockback = kd.shotgun_knockback * (1.0 + upgrade_value(&"croco_escopetazo"))
				_shoot(info, player.aim_direction.rotated(Vector3.UP, spread), kd.shotgun_speed,
						kd.shotgun_range)
		Mode.PISTOL:
			Sound.play("gun_pistol", -6.0)
			_attack_timer = kd.pistol_interval / attack_speed()
			player.start_action(0.14, 0.8)
			_shot_animation(&"Pistol", 1.44)
			_weapon.fire(1.0)
			var shot: DamageInfo = make_hit(kd.pistol_damage * bonus, DamageInfo.Kind.BASIC)
			# Puntería de pistola (mejora): más chance de crítico (se vuelve a tirar con la chance nueva).
			var extra_crit: float = upgrade_value(&"croco_punteria_rifle")
			if extra_crit > 0.0 and not shot.is_crit and Combat.roll(extra_crit):
				shot.is_crit = true
				shot.amount *= player.crit_multiplier()
			shot.knockback = kd.pistol_knockback
			_shoot(shot, player.aim_direction, kd.pistol_speed, kd.pistol_range)
		Mode.RIFLE:
			_attack_timer = kd.rifle_interval / attack_speed()
			var burst: int = kd.rifle_burst + int(upgrade_value(&"croco_rafaga_extra"))
			player.start_action(kd.rifle_burst_gap * burst + 0.1, 0.7)
			_shot_animation(&"Rifle", 1.3)
			for i: int in burst:
				schedule(i * kd.rifle_burst_gap, _rifle_bullet.bind(bonus))


func _rifle_bullet(bonus: float) -> void:
	Sound.play("gun_rifle", -9.0)
	_weapon.fire(0.8)
	# Rifle pesado (mejora): las balas del rifle pegan más.
	var info: DamageInfo = make_hit(kd.rifle_damage * bonus * (1.0 + upgrade_value(&"croco_pistola_pesada")),
			DamageInfo.Kind.BASIC)
	_shoot(info, player.aim_direction, kd.rifle_speed, kd.rifle_range)


func _shoot(info: DamageInfo, direction: Vector3, speed: float, max_range: float) -> void:
	info.is_melee = false
	if info.is_crit:
		info.shake = Balance.combat.shake_light * 0.6
	var from: Vector3 = player.global_position + Vector3.UP * 1.1 + direction * 0.5
	_bullets.fire(from, direction, speed, max_range, kd.bullet_radius, info,
			DamageInfo.Team.ENEMIES)


# --- Tiro por Contrato ---

func _start_charge() -> void:
	Sound.play("charge", -12.0, 0.0)
	_charging = true
	_charge = 0.0
	_aim_line.visible = true
	player.play_model_action(&"Aim", kd.contract_max_hold + 1.0)


func _update_charge(delta: float) -> void:
	_charge += delta
	player.start_action(0.1, 0.0)  # plantado mientras carga
	player.face_aim_now()
	var from: Vector3 = player.global_position + Vector3.UP * 1.1
	Fx.place_beam(_aim_line, from, player.aim_direction, kd.contract_length)
	var ratio: float = clampf(_charge / _full_charge(), 0.0, 1.0)
	(_aim_line.material_override as StandardMaterial3D).albedo_color.a = 0.15 + 0.5 * ratio
	if not is_real():
		# La copia espera el aviso (por si se perdió, tiene un límite).
		if _charge > kd.contract_max_hold + 1.0:
			_cancel_charge()
	elif not player.slot.input.is_held(PlayerInput.Action.ABILITY) or _charge >= kd.contract_max_hold:
		act(&"_fire_contract", [_charge])


func _fire_contract(charged: float = -1.0) -> void:
	if charged >= 0.0:
		_charge = charged
	Sound.play("snipe", -2.0, 0.0)
	_charging = false
	_aim_line.visible = false
	contract_cooldown.use()
	var ratio: float = clampf(_charge / _full_charge(), 0.0, 1.0)
	var stacks: int = RunState.get_bonus(player.slot.index, STACK_KEY)
	var damage: float = lerpf(kd.contract_min_damage, kd.contract_max_damage, ratio) \
			* (1.0 + stacks * kd.contract_stack_bonus) * (1.0 + upgrade_value(&"croco_contrato_letal"))
	var info: DamageInfo = make_hit(damage)
	info.is_melee = false
	info.knockback = 4.0
	info.hitstop = Balance.combat.hitstop_heavy
	info.shake = Balance.combat.shake_heavy * 0.5
	info.mark_strong()
	var from: Vector3 = player.global_position + Vector3.UP * 1.1
	var to: Vector3 = from + player.aim_direction * kd.contract_length
	var targets: Array[Hurtbox] = CombatQuery.in_line(player.get_tree(), DamageInfo.Team.ENEMIES,
			from, to, kd.contract_width)
	Combat.deliver(info, targets)
	# Bala reforzada (mejora): los que toca reciben más daño un rato.
	if has_upgrade(&"croco_contrato_rapido"):
		for hurtbox: Hurtbox in targets:
			var enemy := hurtbox.receiver as Enemy
			if enemy != null and not enemy.health.is_dead:
				enemy.make_vulnerable(upgrade_value(&"croco_contrato_rapido"), REINFORCED_TIME, player)
	beam_fx(from, player.aim_direction, kd.contract_length, kd.contract_width, player.slot.color, true)
	player.start_action(0.2, 0.3)
	_snipe_left = 0.45
	_update_weapon(0.0)
	_weapon.fire(2.4)
	player.play_model_action(&"Snipe", 0.45)
	var killed: bool = false
	for hurtbox: Hurtbox in targets:
		var victim := hurtbox.receiver as Combatant
		if victim != null and victim.health.is_dead:
			killed = true
	if killed:
		contract_cooldown.reduce(kd.contract_cooldown * (kd.contract_kill_refund + 0.1 * hero(&"croco_contrato")))
		RunState.add_bonus(player.slot.index, STACK_KEY, 1)
		say("¡Contrato cumplido!", Color(0.85, 0.9, 1.0))
		if has_upgrade(&"croco_contrato_escape"):
			dodge_cooldown.refill_one()


func _cancel_charge() -> void:
	if _charging:
		_charging = false
		_aim_line.visible = false
		if player.model != null:
			player.model.stop_action()


# --- Ruta de Escape ---

func do_dodge() -> void:
	_cancel_charge()
	dodge_cooldown.use()
	cancel_scheduled()
	var direction: Vector3 = dodge_direction()
	var start: Vector3 = player.global_position
	player.start_dodge(direction, kd.dodge_distance, kd.dodge_duration)
	var decoy := Decoy.new()
	_world().add_child(decoy)
	decoy.global_position = start
	var gunslinger: bool = has_upgrade(&"croco_senuelo_pistolero")
	decoy.setup(player.slot.color, data.placeholder_height, data.placeholder_radius,
			(kd.decoy_duration + upgrade_value(&"croco_senuelo_largo"))
			* (kd.gunslinger_duration_multiplier if gunslinger else 1.0), kd.decoy_priority)
	if data.model_path != "":
		decoy.look_like(data.model_path, data.model_height, player.visual.rotation.y)
	if gunslinger:
		decoy.shoot_with(_decoy_shot, kd.gunslinger_interval, kd.pistol_range)
	if has_upgrade(&"croco_senuelo_explota"):
		decoy.explode_on_expire(player, upgrade_value(&"croco_senuelo_explota"), 2.5)
	var trail := HasteTrail.new()
	_world().add_child(trail)
	trail.setup(player, start, start + direction * kd.dodge_distance, kd.trail_width,
			kd.trail_duration * (1.0 + upgrade_value(&"croco_rastro_largo")), kd.haste_duration, player.slot.color)
	# Rastro llameante (mejora): además quema a los enemigos que lo pisan.
	if has_upgrade(&"croco_rastro_largo"):
		trail.burn_with(self, TRAIL_BURN)


## Señuelo pistolero (kit de Yole): un tiro de pistola desde el señuelo.
func _decoy_shot(decoy: Node3D, target: Hurtbox) -> void:
	if not is_instance_valid(player):
		return
	var info: DamageInfo = make_hit(kd.pistol_damage * kd.gunslinger_damage_ratio, DamageInfo.Kind.SUMMON)
	info.is_melee = false
	info.knockback = kd.pistol_knockback * 0.5
	var direction: Vector3 = target.global_position - decoy.global_position
	direction.y = 0.0
	direction = direction.normalized()
	_bullets.fire(decoy.global_position + Vector3.UP * 1.1 + direction * 0.5, direction, kd.pistol_speed,
			kd.pistol_range, kd.bullet_radius, info, DamageInfo.Team.ENEMIES)


# --- Riel ---

func ult_active() -> bool:
	return _rail_time > 0.0


func _use_ultimate() -> bool:
	_cancel_charge()
	_rail_time = _rail_duration()
	_rail_direction = player.aim_direction
	_rail_tick = 0.0
	var effects: AttackEffects = AttackEffects.of(player)
	_rail_beam.paint(data.effect_style, player.slot.color, effects.brightness() if effects != null else 1.0)
	_rail_beam.visible = true
	player.play_model_overlay(&"Rail", _rail_time, true)
	say("¡Esto lo cobro doble!", Color.WHITE, 1.2)
	shake_camera(Balance.combat.shake_heavy * 0.5)
	return true


func _update_rail(delta: float) -> void:
	_rail_time -= delta
	# Sigue a la mira, pero lento.
	var current: float = atan2(-_rail_direction.x, -_rail_direction.z)
	var target: float = atan2(-player.aim_direction.x, -player.aim_direction.z)
	var angle: float = rotate_toward(current, target, deg_to_rad(kd.rail_turn_speed_deg) * delta)
	_rail_direction = Vector3(-sin(angle), 0.0, -cos(angle))
	player.aim_direction = _rail_direction
	player.face_aim_now()
	var from: Vector3 = player.global_position + Vector3.UP * 1.1
	_rail_beam.place_from(from, _rail_direction, kd.rail_length, kd.rail_width)
	_rail_tick -= delta
	if _rail_tick <= 0.0:
		_rail_tick += kd.rail_tick
		# Riel potenciador (mejora): los aliados que pasan por el Riel pegan más.
		if has_upgrade(&"croco_riel_frio"):
			for node: Node in player.get_tree().get_nodes_in_group(&"players"):
				var ally := node as PlayerCharacter
				if ally == null or ally == player or ally.health.is_dead:
					continue
				var p := Vector3(ally.global_position.x, from.y, ally.global_position.z)
				var closest: Vector3 = Geometry3D.get_closest_point_to_segment(p, from, from + _rail_direction * kd.rail_length)
				if p.distance_to(closest) <= kd.rail_width:
					ally.status.apply(StatusEffects.RAIL_BOOST, RAIL_BOOST_TIME)
		var info: DamageInfo = make_tick(kd.rail_dps * kd.rail_tick)
		info.is_melee = false
		info.hitstop = 0.0
		info.tags.append(&"tick")
		var targets: Array[Hurtbox] = CombatQuery.in_line(player.get_tree(),
				DamageInfo.Team.ENEMIES, from, from + _rail_direction * kd.rail_length, kd.rail_width)
		Combat.deliver(info, targets)
	if _rail_time <= 0.0:
		_end_rail()


func _end_rail() -> void:
	_rail_time = 0.0
	_rail_beam.visible = false
	if player.model != null:
		player.model.stop_overlay()
	_overheat = kd.overheat_duration
	say("¡Recalentada!", Color(0.85, 0.85, 0.9))
	if has_upgrade(&"croco_potenciador"):
		_unstable_blast()


## Acelerador Espiritual (reliquia): apretar la definitiva de nuevo corta el Riel y devuelve la
## barra en proporción a lo que faltaba.
func _handle_ultimate() -> void:
	if _rail_time > 0.0 and RunState.has_special(player.slot.index, &"acelerador_espiritual") \
			and player.has_buffered(PlayerInput.Action.ULTIMATE):
		player.consume_buffered(PlayerInput.Action.ULTIMATE)
		act(&"_cut_rail")
		return
	super._handle_ultimate()


func _cut_rail() -> void:
	var left: float = _rail_time / _rail_duration()
	_end_rail()
	ult_charge = clampf(100.0 * left, 0.0, 100.0)
	say("¡Corto acá!", Color(0.85, 0.9, 1.0))


## Acelerador Espiritual: cada enemigo que muere con el Riel le cura 2.
func _on_enemy_died(enemy: Node3D) -> void:
	var victim := enemy as Enemy
	if victim == null or victim.last_hitter != player or _rail_time <= 0.0 or player.health.is_dead:
		return
	if RunState.has_special(player.slot.index, &"acelerador_espiritual"):
		player.health.heal(ACCELERATOR_HEAL)


## Potenciador inestable (reliquia): invisible y quieto 1 s, y después una explosión en tres anillos.
func _unstable_blast() -> void:
	player.status.apply(StatusEffects.HIDDEN, BLAST_DELAY)
	player.start_action(BLAST_DELAY, 0.0)
	player.visual.visible = false
	say("Uh...", Color(0.85, 0.85, 0.9))
	# Con un timer (no con schedule): si algo cancela las acciones, igual vuelve a verse y explota.
	player.get_tree().create_timer(BLAST_DELAY, false).timeout.connect(func() -> void:
		if not is_instance_valid(player):
			return
		player.visual.visible = true
		var center: Vector3 = player.global_position
		var rings: Array = [[BLAST_RADII[2], BLAST_DAMAGE[2], 0.0], [BLAST_RADII[1], BLAST_DAMAGE[1], 0.0],
				[BLAST_RADII[0], BLAST_DAMAGE[0], BLAST_STUN]]
		var hit: Array[Node] = []
		# Del centro hacia afuera: cada enemigo recibe el anillo en el que está.
		for i: int in range(rings.size() - 1, -1, -1):
			var ring: Array = rings[i]
			for hurtbox: Hurtbox in CombatQuery.in_circle(player.get_tree(), DamageInfo.Team.ENEMIES, center, ring[0]):
				if hit.has(hurtbox.receiver):
					continue
				hit.append(hurtbox.receiver)
				var info: DamageInfo = make_hit(ring[1])
				info.origin = center
				info.is_melee = false
				info.knockback = 6.0
				info.stun = ring[2]
				info.mark_strong()
				hurtbox.take_hit(info)
		for node: Node in player.get_tree().get_nodes_in_group(&"players"):
			var ally := node as PlayerCharacter
			if ally == null or ally == player or ally.health.is_dead:
				continue
			if Vector2(ally.global_position.x - center.x, ally.global_position.z - center.z).length() <= BLAST_RADII[0]:
				var burn := DamageInfo.new()
				burn.amount = BLAST_ALLY_DAMAGE
				burn.attacker_team = DamageInfo.Team.ENEMIES
				ally.health.apply_damage(burn)
				ally.status.apply(StatusEffects.STUN, BLAST_STUN)
		for radius: float in BLAST_RADII:
			burst_fx(center, radius, player.slot.color, true)
		Sound.play("explosion", -2.0)
		shake_camera(Balance.combat.shake_heavy))


## Al caer: se corta la carga del Contrato (sin disparar) y el Riel.
func on_owner_down() -> void:
	_cancel_charge()
	if _rail_time > 0.0:
		_rail_time = 0.0
		_rail_beam.visible = false


func _world() -> Node:
	return player.get_parent()


# --- Aros de alcance y marca del enemigo apuntado ---

func _build_range_visuals() -> void:
	var outer: float = kd.mid_max_distance + RINGS_OUTER_MARGIN
	_rings = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * outer * 2.0
	_rings.mesh = plane
	_rings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rings.position.y = 0.05
	_rings_material = ShaderMaterial.new()
	_rings_material.shader = RINGS_SHADER
	_rings_material.set_shader_parameter("ring_color", player.slot.color.lightened(0.35))
	_rings_material.set_shader_parameter("near_m", kd.near_max_distance)
	_rings_material.set_shader_parameter("mid_m", kd.mid_max_distance)
	_rings_material.set_shader_parameter("outer_m", outer)
	_rings_material.set_shader_parameter("strength", 0.0)
	_rings.material_override = _rings_material
	player.add_child(_rings)

	_marker = MeshInstance3D.new()
	var marker_plane := PlaneMesh.new()
	marker_plane.size = Vector2.ONE * 1.8
	_marker.mesh = marker_plane
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.top_level = true
	_marker_material = ShaderMaterial.new()
	_marker_material.shader = MARKER_SHADER
	_marker_material.set_shader_parameter("inner_radius", 0.8)
	_marker_material.set_shader_parameter("fill_alpha", 0.0)
	_marker.material_override = _marker_material
	_marker.visible = false
	add_child(_marker)


func _update_range_visuals(delta: float) -> void:
	if _rings == null:
		return
	# Los aros y la marca son para quien lo maneja.
	if not is_real():
		_rings.visible = false
		return
	# Los aros se ven cuando hay a quién apuntar o mientras dispara; si no, se apagan.
	var wanted: float = 1.0 if kd.show_range_rings and _rail_time <= 0.0 \
			and (_aimed != null or locked) else 0.0
	_rings_strength = move_toward(_rings_strength, wanted, delta * 4.0)
	_rings_material.set_shader_parameter("strength", _rings_strength)
	_rings_material.set_shader_parameter("active_band", int(mode))
	_rings.visible = _rings_strength > 0.01
	var marked: Hurtbox = _lock_target if locked and is_instance_valid(_lock_target) else _aimed
	# Al cambiar de sala, el que estaba apuntado ya no existe.
	if marked != null and (not is_instance_valid(marked) or not marked.is_inside_tree()):
		marked = null
		_aimed = null
	_marker.visible = marked != null and _rail_time <= 0.0
	if _marker.visible:
		_marker.global_position = marked.flat_position() + Vector3.UP * 0.06
		_marker.scale = Vector3.ONE * maxf(marked.radius * 1.6, 0.8)
		var alpha: float = 0.9 if locked else 0.45
		_marker_material.set_shader_parameter("ring_color", Color(1.0, 1.0, 1.0, alpha))


func debug_lines() -> Array[String]:
	var chips: Array[String] = []
	for i: int in MODE_NAMES.size():
		chips.append("[%s]" % MODE_NAMES[i] if i == mode else MODE_NAMES[i])
	var weapon: String = "Arma: " + " ".join(chips) + (" (trabada)" if locked else "")
	if switch_bonus_ready:
		weapon += "  +30%"
	var lines: Array[String] = [weapon]
	if _rail_time > 0.0:
		lines.append("RIEL %.1f s" % _rail_time)
	elif _overheat > 0.0:
		lines.append("Recalentada %.1f s" % _overheat)
	var contract: String = "Contrato " + ("listo" if contract_cooldown.is_ready()
			else "%.1f s" % contract_cooldown.time_until_ready())
	if _charging:
		contract = "Contrato cargando %d%%" % roundi(clampf(_charge / _full_charge(), 0.0, 1.0) * 100.0)
	lines.append(contract + " · bonus +%.1f%%" % (RunState.get_bonus(player.slot.index, STACK_KEY)
			* kd.contract_stack_bonus * 100.0))
	lines.append("Ruta de Escape %d/%d · Definitiva %d%%" % [dodge_cooldown.charges,
			dodge_cooldown.max_charges, roundi(ult_charge)])
	return lines


# --- HUD ---

func hud_chips() -> Array[String]:
	return MODE_NAMES


func hud_chip_active() -> int:
	return int(mode)


func hud_bar() -> Dictionary:
	if _rail_time > 0.0:
		return {"label": "RIEL %d s" % ceili(_rail_time), "value": _rail_time / _rail_duration(),
				"color": Color(0.78, 0.9, 1.0), "pulse": true}
	if _charging:
		var ratio: float = clampf(_charge / _full_charge(), 0.0, 1.0)
		return {"label": "Contrato", "value": ratio, "color": Color(0.85, 0.9, 1.0), "pulse": ratio >= 1.0}
	return {}


func hud_abilities() -> Array[Dictionary]:
	return [cooldown_slot("Contrato", contract_cooldown), cooldown_slot("Ruta", dodge_cooldown),
			ult_slot("Riel")]


# --- Mejoras ---

func _switch_bonus() -> float:
	return upgrade_value(&"croco_bonus_cambio", kd.mode_switch_bonus) + 0.05 * hero(&"croco_cambio")


func _full_charge() -> float:
	return kd.contract_full_charge


func apply_upgrade_stats(_mods: StatModifiers) -> void:
	dodge_cooldown.max_charges = kd.dodge_charges
	contract_cooldown.max_charges = 2 if has_upgrade(&"croco_contrato_doble") else 1


func _rail_duration() -> float:
	return kd.rail_duration + upgrade_value(&"croco_riel_largo")


func strong_cooldowns() -> Array[AbilityCooldown]:
	return [contract_cooldown]


func ability_cooldowns() -> Array[AbilityCooldown]:
	return [contract_cooldown]
