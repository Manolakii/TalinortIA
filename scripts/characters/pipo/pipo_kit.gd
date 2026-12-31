class_name PipoKit
extends CharacterKit
## General Pipo, el Tuerto del Bosque (KITS_MVP).
##   Racha de Cuartel (pasiva, pedido del grupo en vez de la Marca Táctica): cada tiro seguido
##     que acierta le suma +5% de daño al Bláster, hasta +50%. Si un tiro falla, vuelve a 0.
##   Un Ojo Basta: en el cono angosto de su mira, 20% de crítico; desde su izquierda (punto
##     ciego) le pegan +15%.
##   Bláster Reglamentario: tiro preciso y lento.
##   Despliegue de Chatarra: torreta que le tira a lo que viene acertando Pipo (máximo 2).
##   Repliegue Ordenado: salto hacia atrás que deja una mina.
##   Fuego de la Nave Insignia: marca una zona y la bombardea con 6 impactos (uno cae al azar).

const BOLT_COLOR := Color(0.85, 1.0, 0.75)
const RETREAT_LINES: Array[String] = ["No es huir, es reposicionarse.", "Repliegue táctico.",
		"¡Retirada estratégica! Que no es lo mismo."]

## Tamaño de los tiros del Bláster y cuánto lo agranda el Mega bláster (+200%).
const BOLT_RADIUS := 0.25
const MEGA_BLASTER_SCALE := 3.0

var kd: PipoKitData
var turret_cooldown: AbilityCooldown
var turrets: Array[PipoTurret] = []
var _shots: int = 0
## Tiros seguidos que acertaron (la racha).
var streak: int = 0
## Último enemigo que acertó (las torretas le tiran a ese).
var last_target: Node3D
var _attack_timer: float = 0.0
var _bolts: ProjectilePool
## El arma se energiza con la racha (solo si Pipo tiene modelo).
var gun_glow: PipoGunGlow


func _setup() -> void:
	kd = data.kit_data as PipoKitData
	dodge_cooldown = AbilityCooldown.new(kd.retreat_cooldown, 1)
	turret_cooldown = AbilityCooldown.new(kd.turret_cooldown)
	_bolts = ProjectilePool.new()
	_bolts.name = "BlasterPool"
	_bolts.top_level = true
	add_child(_bolts)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.1, 0.1, 0.55)
	_bolts.setup(mesh, Fx.flat_material(BOLT_COLOR, 2.0), 16)
	_bolts.glow = ProjectileGlow.make(data.effect_style, player.slot.color)


func _tick(delta: float) -> void:
	turret_cooldown.tick(cd_delta(delta))
	_update_gun_glow(delta)
	_attack_timer -= delta
	# Saca las torretas que ya se desarmaron (sin filter(): devuelve un Array sin tipo).
	for i: int in range(turrets.size() - 1, -1, -1):
		if not is_instance_valid(turrets[i]) or turrets[i].is_queued_for_deletion():
			turrets.remove_at(i)


func _handle_input() -> void:
	var input: PlayerInput = player.slot.input
	if player.has_buffered(PlayerInput.Action.ABILITY) and turret_cooldown.is_ready() and can_start_skill():
		player.consume_buffered(PlayerInput.Action.ABILITY)
		act(&"skill", [&"_deploy_turret"])
	elif input.is_held(PlayerInput.Action.ATTACK) and _attack_timer <= 0.0 and player.can_act():
		act(&"_fire")


func _net_actions() -> Array[StringName]:
	return [&"_deploy_turret", &"_fire", &"break_turret"]


func net_gauges() -> PackedFloat32Array:
	return [float(streak)]


func set_net_gauges(values: PackedFloat32Array) -> void:
	if not values.is_empty():
		streak = int(values[0])


## Rompieron la torreta que está en `at` (lo decide la compu de Pipo).
func break_turret(at: Vector3) -> void:
	var broken: PipoTurret = null
	for turret: PipoTurret in turrets:
		if is_instance_valid(turret) and (broken == null \
				or turret.global_position.distance_to(at) < broken.global_position.distance_to(at)):
			broken = turret
	if broken != null:
		broken.break_down()


# --- Bláster y Racha de Cuartel ---

func _fire() -> void:
	Sound.play("blaster", -9.0)
	_attack_timer = kd.blaster_interval / attack_speed()
	player.face_aim_now()
	player.start_action(0.16, 0.7)
	# Brazo arriba mientras siga tirando (dura casi lo mismo que el intervalo entre tiros).
	player.play_model_overlay(&"Shoot", _attack_timer * 0.95)
	basic_recovery = true
	_shots += 1
	var base: float = kd.blaster_damage * (1.0 + upgrade_value(&"pipo_blaster_reglamentado"))
	var info: DamageInfo = make_hit(base * (1.0 + streak_bonus()), DamageInfo.Kind.BASIC)
	# Precisión: en el cono angosto de la mira, más chance de crítico.
	if not info.is_crit and _enemy_in_cone() and Combat.roll(cone_crit_chance() - player.crit_chance()):
		info.is_crit = true
		info.amount *= player.crit_multiplier()
	info.is_melee = false
	info.knockback = 2.0
	if info.is_crit:
		info.shake = Balance.combat.shake_light * 0.6
	# Sale del cañón del arma (a su derecha); el tiro arranca adentro del caño para no saltearse
	# a los enemigos pegados.
	var muzzle: Vector3 = kd.blaster_muzzle_offset
	var from: Vector3 = (player.global_position + Vector3.UP * muzzle.y + player.aim_direction * muzzle.z
			+ player.aim_direction.cross(Vector3.UP) * muzzle.x)
	# Mega bláster (reliquia): tiros 200% más grandes.
	var size: float = BOLT_RADIUS * (MEGA_BLASTER_SCALE if has_upgrade(&"pipo_mega_blaster") else 1.0)
	if _bolts.glow != null:
		_bolts.glow.width = data.effect_style.shot_width * size / BOLT_RADIUS
	_bolts.fire(from, player.aim_direction, kd.blaster_speed, kd.blaster_range, size, info,
			DamageInfo.Team.ENEMIES, _on_bolt_hit, _on_bolt_missed)


## Acertó: la racha sube (las vasijas no cuentan, ni para sumar ni para cortar).
func _on_bolt_hit(target: Node3D, _info: DamageInfo) -> void:
	if not (target is Enemy):
		return
	last_target = target
	var was_full: bool = streak_bonus() >= streak_cap()
	streak += 1
	if not was_full and streak_bonus() >= streak_cap():
		say("¡Racha completa!", BOLT_COLOR, 0.9)
		Fx.ring_burst(_world(), player.global_position, 1.4, player.slot.color, 0.25)


## Falló (el tiro llegó al final sin pegarle a nada): la racha vuelve a 0.
func _on_bolt_missed(_at: Vector3) -> void:
	if streak > 0 and streak_bonus() >= streak_cap() * 0.5:
		say("Se cortó la racha", Color(0.8, 0.8, 0.85), 0.7)
	streak = int(streak * upgrade_value(&"pipo_racha_firme"))


func _update_gun_glow(delta: float) -> void:
	if gun_glow == null:
		if player.model == null:
			return
		gun_glow = PipoGunGlow.new()
		if not gun_glow.setup(player.model):
			gun_glow = null
			return
	gun_glow.update(streak_bonus() / maxf(streak_cap(), 0.001), delta)


## Bonus de daño del Bláster por la racha (0,05 por tiro seguido, con tope).
func streak_bonus() -> float:
	return minf(streak * kd.streak_per_hit, streak_cap())


func streak_cap() -> float:
	return upgrade_value(&"pipo_racha_alta", kd.streak_cap) + 0.05 * hero(&"pipo_racha")


func _enemy_in_cone() -> bool:
	var here := Vector3(player.global_position.x, 0.0, player.global_position.z)
	for hurtbox: Hurtbox in CombatQuery.targets(player.get_tree(), DamageInfo.Team.ENEMIES):
		var to_enemy: Vector3 = hurtbox.flat_position() - here
		if to_enemy.length() <= kd.blaster_range \
				and player.aim_direction.angle_to(to_enemy) <= deg_to_rad(kd.cone_half_deg * (1.0 + upgrade_value(&"pipo_cono_ancho"))):
			return true
	return false


func cone_crit_chance() -> float:
	return kd.cone_crit_chance + player.modifiers.crit_chance_bonus()




## Punto ciego: los que le pegan desde su izquierda hacen +15%.
func modify_incoming(info: DamageInfo) -> void:
	if has_upgrade(&"pipo_cubrime"):
		return
	var to_attacker := Vector3(info.origin.x - player.global_position.x, 0.0,
			info.origin.z - player.global_position.z)
	if to_attacker.length_squared() < 0.01:
		return
	var facing: Vector3 = player.aim_direction
	var left := Vector3(facing.z, 0.0, -facing.x)  # izquierda en pantalla, mirando hacia `facing`
	if left.angle_to(to_attacker) <= deg_to_rad(60.0):
		info.amount *= 1.0 + kd.blind_spot_damage


# --- Despliegue de Chatarra ---

func _deploy_turret() -> void:
	Sound.play("deploy", -4.0, 0.0)
	turret_cooldown.use()
	if turrets.size() >= max_turrets():
		var oldest: PipoTurret = turrets.pop_front()
		if is_instance_valid(oldest):
			oldest.dismantle()
	var turret := PipoTurret.new()
	turret.position = RoomGround.nearest(player, Vector3(player.global_position.x, 0.0, player.global_position.z)
			+ player.aim_direction * 1.8, 0.4)
	turret.position.y = 0.0
	_world().add_child(turret)
	turret.setup(self)
	turrets.append(turret)
	player.start_action(0.3, 0.3)
	player.play_model_action(&"Deploy", 0.55)
	say("¡Despliegue!", Color(0.85, 1.0, 0.75))


func apply_upgrade_stats(_mods: StatModifiers) -> void:
	dodge_cooldown.max_charges = 1 + (1 if has_upgrade(&"pipo_repliegue_doble") else 0)


func turret_health() -> float:
	return kd.turret_health * (1.0 + upgrade_value(&"pipo_torreta_blindada"))


func turret_fire_rate() -> float:
	return kd.turret_shots_per_second * (1.0 + upgrade_value(&"pipo_torreta_aceitada"))


func max_turrets() -> int:
	return kd.turret_max + (1 if has_upgrade(&"pipo_torreta_extra") else 0)


func turret_duration() -> float:
	return kd.turret_duration + 2.0 * hero(&"pipo_torretas")


# --- Repliegue Ordenado ---

func do_dodge() -> void:
	dodge_cooldown.use()
	cancel_scheduled()
	var start: Vector3 = player.global_position
	var away: Vector3 = -player.aim_direction
	var move: Vector2 = player.get_move_input()
	if move.length() > 0.3:
		away = Vector3(move.x, 0.0, move.y).normalized()
	player.start_dodge(away, kd.retreat_distance, kd.retreat_duration)
	var mine := PipoMine.new()
	_world().add_child(mine)
	mine.global_position = Vector3(start.x, 0.0, start.z)
	mine.setup(self)
	if randf() < 0.3:
		say(RETREAT_LINES.pick_random(), Color(0.85, 1.0, 0.75), 0.8)


func mine_damage() -> float:
	return kd.mine_damage * (1.0 + 0.15 * hero(&"pipo_mina") + upgrade_value(&"pipo_mina_reforzada"))


## Daño de un tiro de torreta a ese objetivo (Fuego coordinado y Racha contagiosa).
func turret_damage_against(target: Node) -> float:
	var damage: float = kd.turret_damage
	if target == last_target:
		damage *= 1.0 + upgrade_value(&"pipo_fuego_coordinado")
	if has_upgrade(&"pipo_racha_contagiosa"):
		damage *= 1.0 + streak_bonus()
	return damage


func bomb_radius() -> float:
	return kd.bomb_radius * (1.0 + upgrade_value(&"pipo_bombardeo_zona"))


# --- Fuego de la Nave Insignia ---

var _bomb_until: int = 0


func ult_active() -> bool:
	return Time.get_ticks_msec() < _bomb_until


func _use_ultimate() -> bool:
	_bomb_until = Time.get_ticks_msec() + int((kd.bomb_delay + 0.8) * 1000.0)
	var to_point: Vector3 = player.aim_point - player.global_position
	to_point.y = 0.0
	if to_point.length() > kd.bomb_range:
		to_point = to_point.normalized() * kd.bomb_range
	var center: Vector3 = player.global_position + to_point
	center.y = 0.0
	var marker := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = bomb_radius()
	disc.bottom_radius = bomb_radius()
	disc.height = 0.04
	marker.mesh = disc
	var material := Fx.flat_material(Color(player.slot.color, 0.35), 0.8)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	marker.material_override = material
	_world().add_child(marker)
	marker.global_position = center + Vector3.UP * 0.05
	say("¡Fuego de la nave insignia!", Color(0.85, 1.0, 0.75), 1.3)
	player.play_model_action(&"Order", 0.8)
	# Con un timer (no con schedule): la esquiva no cancela el bombardeo.
	var luck: int = randi()
	var timer: SceneTreeTimer = player.get_tree().create_timer(kd.bomb_delay, false)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(marker):
			marker.queue_free()
		_bombard(center, luck))
	return true


## `luck`: la tirada de azar (online, la misma en todas las compus).
func _bombard(center: Vector3, luck: int = randi()) -> void:
	if not is_instance_valid(player):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = luck
	var spots: Array[Vector3] = []
	var impacts: int = kd.bomb_impacts + int(upgrade_value(&"pipo_bombardeo_mas"))
	# Acelerador Espiritual (reliquia): cada tiro cubre toda la zona (mismos tiros y daño).
	if RunState.has_special(player.slot.index, &"acelerador_espiritual"):
		for i: int in impacts:
			var big: SceneTreeTimer = player.get_tree().create_timer(i * 0.3, false)
			big.timeout.connect(_impact.bind(center, bomb_radius()))
		return
	for i: int in impacts - 1:
		var angle: float = rng.randf() * TAU
		var radius: float = sqrt(rng.randf()) * bomb_radius() * 0.85
		spots.append(center + Vector3(cos(angle) * radius, 0, sin(angle) * radius))
	# La nave sigue medio rota: uno cae en cualquier lado.
	spots.append(Vector3(rng.randf_range(-20, 20), 0, rng.randf_range(-13, 13)))
	for i: int in spots.size():
		var timer: SceneTreeTimer = player.get_tree().create_timer(i * 0.12, false)
		timer.timeout.connect(_impact.bind(spots[i]))


func _impact(at: Vector3, radius: float = -1.0) -> void:
	if not is_instance_valid(player):
		return
	var area: float = kd.bomb_impact_radius if radius <= 0.0 else radius
	var info: DamageInfo = make_hit(kd.bomb_damage)
	info.origin = at
	info.knockback = 6.0
	info.is_melee = false
	info.hitstop = Balance.combat.hitstop_light
	info.mark_strong()
	Combat.deliver(info, CombatQuery.in_circle(player.get_tree(), DamageInfo.Team.ENEMIES, at, area))
	beam_fx(at + Vector3.UP * 14.0, Vector3.DOWN, 14.0, maxf(0.5, area * 0.5), player.slot.color, true)
	burst_fx(at, area, player.slot.color, true)
	shake_camera(Balance.combat.shake_heavy * 0.35)
	Sound.play("explosion", -5.0)


func _world() -> Node:
	return player.get_parent()


# --- HUD y otros ---

func hud_bar() -> Dictionary:
	var bonus: float = streak_bonus()
	return {"label": "Racha +%d%%" % roundi(bonus * 100.0), "value": bonus / streak_cap(),
			"color": Color(0.85, 1.0, 0.75), "pulse": bonus >= streak_cap()}


func hud_abilities() -> Array[Dictionary]:
	return [cooldown_slot("Torreta", turret_cooldown), cooldown_slot("Repliegue", dodge_cooldown),
			ult_slot("Nave")]


func strong_cooldowns() -> Array[AbilityCooldown]:
	return [turret_cooldown]


func ability_cooldowns() -> Array[AbilityCooldown]:
	return [turret_cooldown]


func debug_lines() -> Array[String]:
	return ["Torretas: %d/%d" % [turrets.size(), max_turrets()], "Racha: %d tiros" % streak]
