class_name ChampakaKit
extends CharacterKit
## Capitán Champaka, el Coloso del Hongo (KITS_MVP; rework de las tablas del grupo, 2026-12-03).
## Tanque y sanador.
##   Esporas Protectoras: recibe 15% menos siempre; cada 100 de daño recibido brota un hongo
##     que cura 5. Los aliados a su lado reciben 10% menos (eso está en PlayerCharacter).
##   Golpe común: un golpe en cono (23). A veces (20%) sale un Aplauso: en círculo, 44 y aleja.
##   Abrazo de Oso: agarra, inmoviliza y aplasta (80). Sobre Tali en Furia o Agucci en Posesión:
##     se la corta y le cura 10.
##   Panzazo: se tira de panza, sin invulnerabilidad (recibe 40% menos), y aturde 1 s.
##   Floración del Hongo: zona que cura (24 a los aliados y 35 a él en la duración base),
##     enraíza a los enemigos (lentos, pegan menos y más lento) y hace brotar hongos.

const SPORE_COLOR := Color(0.35, 0.95, 0.85)  # verde agua = curación
const ROOT_COLOR := Color(0.45, 0.32, 0.2)
## ADN fúngico: lo que da un hongo potenciado a quien lo agarra (para toda la partida).
const DNA_DAMAGE := 0.005
const DNA_HEALTH := 4.0
const DNA_ATTACK_SPEED := 0.02
## Manos blindadas: escudo por enemigo que toca el Aplauso, y cuánto dura.
const CLAP_SHIELD := 3.0
const CLAP_SHIELD_TIME := 6.0
## Hongos de las mejoras (Onda expansiva) y de la reliquia Funga venenosa.
const BOSS_MUSHROOM_HEAL := 10.0
const FUNGA_TICK := 0.5

var kd: ChampakaKitData
var hug_cooldown: AbilityCooldown
var spores: float = 0.0
var sliding: bool = false
var _attack_timer: float = 0.0
var _slide_hit: Array[Node] = []
var _slide_direction: Vector3 = Vector3.FORWARD
var _slide_time: float = 0.0
var _funga_tick: float = 0.0
var _funga_ring: MeshInstance3D


func _setup() -> void:
	kd = data.kit_data as ChampakaKitData
	dodge_cooldown = AbilityCooldown.new(kd.belly_recharge, 1)
	hug_cooldown = AbilityCooldown.new(kd.hug_cooldown)
	Events.enemy_died.connect(_on_enemy_died)


func _tick(delta: float) -> void:
	hug_cooldown.tick(cd_delta(delta))
	_attack_timer -= delta
	if sliding:
		_slide_tick(delta)
	_funga_update(delta)


func _handle_input() -> void:
	var input: PlayerInput = player.slot.input
	if player.has_buffered(PlayerInput.Action.ABILITY) and hug_cooldown.is_ready() and can_start_skill():
		if _hug():
			player.consume_buffered(PlayerInput.Action.ABILITY)
	elif input.is_held(PlayerInput.Action.ATTACK) and _attack_timer <= 0.0 and player.can_act():
		act(&"_basic_attack")


func _net_actions() -> Array[StringName]:
	return [&"_basic_attack", &"_hug_ally", &"_hug_enemy", &"_grow_mushroom"]


func net_gauges() -> PackedFloat32Array:
	return [spores]


func set_net_gauges(values: PackedFloat32Array) -> void:
	if not values.is_empty():
		spores = values[0]


# --- Golpe común y Aplauso ---

## Chance de que el golpe salga como Aplauso (Aplausos seguidos suma puntos: 20% → 30%).
func clap_chance() -> float:
	return kd.clap_chance + upgrade_value(&"champaka_aplauso_rapido")


func _basic_attack(force_clap: bool = false) -> void:
	_attack_timer = kd.swipe_interval / attack_speed()
	player.face_aim_now()
	player.start_action(0.4 / attack_speed(), 0.3)
	basic_recovery = true
	var clap: bool = force_clap or Combat.roll(clap_chance())
	var landed: Array[Hurtbox] = _clap() if clap else _swipe()
	if not landed.is_empty() and has_upgrade(&"champaka_raiz_mundial"):
		_root_line(player.global_position, player.aim_direction)


## Golpe en cono.
func _swipe() -> Array[Hurtbox]:
	player.play_model_action(&"Clap", 0.3 / attack_speed())
	var direction: Vector3 = player.aim_direction
	var info: DamageInfo = make_hit(kd.swipe_damage, DamageInfo.Kind.BASIC)
	info.knockback = kd.swipe_knockback
	Sound.play("swing", -6.0)
	strike_fx(direction, swipe_range(), kd.swipe_angle_deg, player.slot.color)
	var targets: Array[Hurtbox] = CombatQuery.in_sector(player.get_tree(), DamageInfo.Team.ENEMIES,
			player.global_position, direction, swipe_range(), kd.swipe_angle_deg)
	var landed: Array[Hurtbox] = _deliver(info, targets)
	if not landed.is_empty():
		feel_hit(info.is_strong(), info.hitstop, Balance.combat.shake_light)
	return landed


## Aplauso: en círculo alrededor, pega más y aleja.
func _clap() -> Array[Hurtbox]:
	player.play_model_action(&"Clap", 0.4 / attack_speed())
	var center: Vector3 = player.global_position
	var info: DamageInfo = make_hit(kd.clap_damage, DamageInfo.Kind.BASIC)
	info.hitstop = Balance.combat.hitstop_heavy
	info.shake = Balance.combat.shake_heavy * 0.4
	info.mark_strong()
	info.tags.append(&"clap")
	Sound.play("clap", -4.0)
	var radius: float = clap_radius()
	burst_fx(center, radius, player.slot.color, true)
	var targets: Array[Hurtbox] = CombatQuery.in_circle(player.get_tree(), DamageInfo.Team.ENEMIES, center, radius)
	var landed: Array[Hurtbox] = _deliver(info, targets)
	for hurtbox: Hurtbox in landed:
		var enemy := hurtbox.receiver as Enemy
		if enemy == null:
			continue
		var away := Vector3(enemy.global_position.x - center.x, 0.0, enemy.global_position.z - center.z)
		enemy.shove((away.normalized() if away.length_squared() > 0.01 else player.aim_direction) \
				* kd.clap_knockback, player)
	if not landed.is_empty():
		player.freeze(info.hitstop)
		# Manos blindadas: escudo por cada enemigo que toca el Aplauso.
		if has_upgrade(&"champaka_manos_oso"):
			player.health.add_shield(player.health.shield + CLAP_SHIELD * landed.size(), CLAP_SHIELD_TIME)
	say("¡Aplauso!", player.slot.color.lightened(0.3), 0.8)
	return landed


func _deliver(info: DamageInfo, targets: Array[Hurtbox]) -> Array[Hurtbox]:
	var landed: Array[Hurtbox] = []
	for hurtbox: Hurtbox in targets:
		if hurtbox.take_hit(info.clone()):
			landed.append(hurtbox)
	return landed


func swipe_range() -> float:
	return kd.swipe_range * player.reach_multiplier()


func clap_radius() -> float:
	return kd.clap_radius * player.reach_multiplier()


## Raíz del árbol mundial (reliquia): una fila de raíces sale del piso hacia adelante.
func _root_line(from: Vector3, direction: Vector3) -> void:
	var start := Vector3(from.x, 0.0, from.z)
	var end: Vector3 = start + direction * kd.root_line_length
	var world: Node = _world()
	# Palos que salen del piso uno detrás del otro.
	var count: int = 8
	for i: int in count:
		var spike := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.02
		mesh.bottom_radius = 0.16
		mesh.height = 1.0
		spike.mesh = mesh
		spike.material_override = Fx.flat_material(ROOT_COLOR, 0.2)
		world.add_child(spike)
		var t: float = (i + 1.0) / count
		spike.global_position = start.lerp(end, t) + Vector3(randf_range(-0.25, 0.25), 0.0, randf_range(-0.25, 0.25))
		spike.rotation = Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-0.3, 0.3))
		spike.scale = Vector3(1.0, 0.01, 1.0)
		var tween: Tween = spike.create_tween()
		tween.tween_interval(t * 0.25)
		tween.tween_property(spike, "scale", Vector3(1.0, 1.0, 1.0), 0.08).set_ease(Tween.EASE_OUT)
		tween.tween_interval(0.25)
		tween.tween_property(spike, "scale", Vector3(1.0, 0.01, 1.0), 0.15)
		tween.tween_callback(spike.queue_free)
	var timer: SceneTreeTimer = player.get_tree().create_timer(0.15, false)
	timer.timeout.connect(func() -> void:
		if not is_instance_valid(player):
			return
		var info: DamageInfo = make_hit(kd.root_line_damage, DamageInfo.Kind.BASIC)
		info.tags.append(&"proc")
		info.source = &"reliquia:raiz_mundial"
		info.is_melee = false
		info.origin = start
		Combat.deliver(info, CombatQuery.in_line(player.get_tree(), DamageInfo.Team.ENEMIES, start, end,
				kd.root_line_width)))


# --- Pasiva: menos daño y esporas ---

func modify_incoming(info: DamageInfo) -> void:
	info.amount *= 1.0 - kd.damage_reduction - upgrade_value(&"champaka_piel_hongo")
	if sliding:
		info.amount *= 1.0 - kd.belly_damage_reduction
		info.knockback = 0.0  # nada lo frena


func _on_damage_taken(info: DamageInfo) -> void:
	spores += info.final_amount
	while spores >= spores_per_mushroom():
		spores -= spores_per_mushroom()
		var angle: float = randf() * TAU
		spawn_mushroom(player.global_position + Vector3(cos(angle), 0.0, sin(angle)) * 1.6)


func spores_per_mushroom() -> float:
	return upgrade_value(&"champaka_esporulacion", kd.spores_per_mushroom)


## Un hongo de Champaka. `heal` < 0 = el de las esporas. Con ADN fúngico puede salir potenciado.
func spawn_mushroom(at: Vector3, heal: float = -1.0) -> HealMushroom:
	var boost: StringName = &""
	if has_upgrade(&"champaka_escudo") and Combat.roll(upgrade_value(&"champaka_escudo")):
		boost = [&"damage", &"max_health", &"attack_speed"][randi() % 3]
	return announce(&"_grow_mushroom", [at, mushroom_heal() if heal < 0.0 else heal * _mushroom_boost(), boost]) \
			as HealMushroom


func _grow_mushroom(at: Vector3, heal: float, boost: StringName) -> HealMushroom:
	var mushroom := HealMushroom.new()
	mushroom.heal_amount = heal
	mushroom.boost = boost
	_world().add_child(mushroom)
	mushroom.global_position = RoomGround.nearest(player, Vector3(at.x, 0.0, at.z), 0.4)
	return mushroom


func _mushroom_boost() -> float:
	return (1.0 + upgrade_value(&"champaka_hongos_gorditos")) * (1.0 + 0.1 * hero(&"champaka_hongos"))


func mushroom_heal() -> float:
	return kd.mushroom_heal * _mushroom_boost()


## Abrazador serial: agarrar un hongo le baja los cooldowns que están cargando (no la definitiva).
func on_mushroom_taken() -> void:
	if not has_upgrade(&"champaka_abrazador_serial"):
		return
	var cut: float = upgrade_value(&"champaka_abrazador_serial")
	for cooldown: AbilityCooldown in [hug_cooldown, dodge_cooldown]:
		if not cooldown.is_ready() or cooldown.charges < cooldown.max_charges:
			cooldown.reduce(cooldown.time_until_next_charge() * cut)


## Papá del grupo (lo usa PlayerCharacter para los aliados cerca).
func dad_radius() -> float:
	return 5.0 if has_upgrade(&"champaka_papa_presente") else kd.dad_radius


func dad_reduction() -> float:
	return upgrade_value(&"champaka_papa_presente", kd.dad_reduction)


func bloom_radius() -> float:
	return kd.bloom_radius * (1.3 if has_upgrade(&"champaka_micelio") else 1.0)


func apply_upgrade_stats(_mods: StatModifiers) -> void:
	dodge_cooldown.max_charges = 1 + (1 if has_upgrade(&"champaka_panzazo_doble") else 0)


## Onda expansiva: rematar un élite o un boss hace brotar un hongo cerca que cura 10.
func _on_enemy_died(enemy: Node3D) -> void:
	if not has_upgrade(&"champaka_onda_fuerte") or not is_instance_valid(player):
		return
	var victim := enemy as Enemy
	if not is_real():
		return
	if victim == null or not (victim.is_elite or victim.is_in_group(&"boss")) or victim.last_hitter != player:
		return
	var angle: float = randf() * TAU
	spawn_mushroom(player.global_position + Vector3(cos(angle), 0.0, sin(angle)) * 1.4, BOSS_MUSHROOM_HEAL)


# --- Abrazo de Oso ---

## Devuelve false si no había a quién abrazar (no gasta el cooldown).
func _hug() -> bool:
	var ally: PlayerCharacter = _raging_ally_near()
	if ally != null:
		act(&"_hug_ally", [ally])
		return true
	var hurtbox: Hurtbox = CombatQuery.nearest(player.get_tree(), DamageInfo.Team.ENEMIES,
			player.global_position, kd.hug_range)
	var enemy: Enemy = hurtbox.receiver as Enemy if hurtbox != null else null
	if enemy == null:
		return false
	act(&"_hug_enemy", [enemy])
	return true


func _hug_ally(ally: PlayerCharacter) -> void:
	hug_cooldown.use()
	player.end_action()
	player.start_action(0.4, 0.0)
	player.play_model_action(&"Hug", 0.4)
	if ally.kit is TaliKit:
		(ally.kit as TaliKit).calm_fury()
	elif ally.kit is AgucciKit:
		(ally.kit as AgucciKit).calm_possession()
	ally.health.heal(kd.hug_ally_heal)
	Fx.ring_burst(_world(), ally.global_position, 1.6, SPORE_COLOR, 0.4)
	say("Ya está, ya pasó...", SPORE_COLOR, 1.1)


func _hug_enemy(enemy: Enemy) -> void:
	hug_cooldown.use()
	player.end_action()
	cancel_scheduled()
	var to_enemy: Vector3 = enemy.global_position - player.global_position
	to_enemy.y = 0.0
	if to_enemy.length_squared() > 0.01:
		player.aim_direction = to_enemy.normalized()
		player.face_aim_now()
	say("¡Abrazo de oso!", player.slot.color.lightened(0.3), 1.1)
	if enemy is GronkGigante:
		# Al boss no lo puede levantar: solo el apretón.
		player.start_action(0.4, 0.0)
		player.play_model_action(&"HugSlam", 0.4)
		_crush(enemy)
		return
	var hold: float = (kd.hug_hold_elite if enemy.is_elite else kd.hug_hold) + 0.5 * hero(&"champaka_abrazo")
	player.start_action(hold + 0.2, 0.0)
	# Abre, envuelve y lo levanta; la pose de levantarlo queda mientras lo tiene.
	player.play_model_action(&"Hug", hold + 0.2)
	enemy.set_controlled(true, player)
	var held_at: Vector3 = player.global_position + player.aim_direction * 1.1 + Vector3.UP * 0.6
	var tween: Tween = player.create_tween()
	var carry: Callable = func(point: Vector3) -> void:
		if is_instance_valid(enemy):
			enemy.carry_to(point, player)
	tween.tween_method(carry, enemy.global_position, held_at, 0.15)
	tween.tween_interval(hold)
	tween.tween_method(carry, held_at, Vector3(held_at.x, 0.0, held_at.z), 0.12).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		if is_instance_valid(enemy):
			enemy.set_controlled(false, player)
			player.play_model_action(&"HugSlam", 0.35)
			_crush(enemy))


func _crush(enemy: Enemy) -> void:
	if not is_instance_valid(player) or not enemy.is_targetable():
		return
	var info: DamageInfo = make_hit(kd.hug_damage * (1.0 + upgrade_value(&"champaka_abrazo_fuerte")))
	info.hitstop = Balance.combat.hitstop_heavy
	info.shake = Balance.combat.shake_heavy * 0.6
	info.mark_strong()
	info.knockback = 2.0
	enemy.hurtbox.take_hit(info)
	burst_fx(enemy.global_position, 1.8, player.slot.color, true)
	Sound.play("hit_heavy", -2.0)
	# Abrazo grupal: si el abrazo lo mata, tira un hongo cerca.
	if enemy.health.is_dead and has_upgrade(&"champaka_abrazo_cura"):
		var angle: float = randf() * TAU
		spawn_mushroom(enemy.global_position + Vector3(cos(angle), 0.0, sin(angle)) * 1.2,
				upgrade_value(&"champaka_abrazo_cura"))


## Tali en Furia o Agucci en Posesión cerca: el abrazo los calma.
func _raging_ally_near() -> PlayerCharacter:
	for node: Node in player.get_tree().get_nodes_in_group(&"players"):
		var ally := node as PlayerCharacter
		if ally == null or ally == player or ally.health.is_dead \
				or ally.global_position.distance_to(player.global_position) > kd.hug_range:
			continue
		if ally.kit is TaliKit and (ally.kit as TaliKit).in_fury:
			return ally
		if ally.kit is AgucciKit and (ally.kit as AgucciKit).possessed:
			return ally
	return null


# --- Panzazo ---

## Sin invulnerabilidad (GDD): se mueve con una acción, no con la esquiva común.
func do_dodge() -> void:
	dodge_cooldown.use()
	cancel_scheduled()
	player.end_action()
	_slide_direction = dodge_direction()
	_slide_time = kd.belly_duration
	_slide_hit.clear()
	sliding = true
	player.start_action(kd.belly_duration, 0.0)
	player.play_model_action(&"Dodge", kd.belly_duration)
	player.action_velocity = _slide_direction * kd.belly_distance * (1.0 + upgrade_value(&"champaka_panzazo_largo")) \
			/ kd.belly_duration
	trail_fx(player.slot.color, 1.0, kd.belly_duration)
	Sound.play("dodge", -6.0)
	say("¡Panzazo!", player.slot.color.lightened(0.3), 0.8)


func can_dodge() -> bool:
	return dodge_cooldown.is_ready() and not sliding


## Panza fértil: pega más cuanta menos vida tiene (por cada 1% que le falta, el valor del nivel).
func belly_damage() -> float:
	var missing: float = (1.0 - player.health.ratio()) * 100.0
	return kd.belly_damage * (1.0 + missing * upgrade_value(&"champaka_panzazo_hongo"))


func _slide_tick(delta: float) -> void:
	_slide_time -= delta
	for hurtbox: Hurtbox in CombatQuery.in_circle(player.get_tree(), DamageInfo.Team.ENEMIES,
			player.global_position + _slide_direction * 0.5, 1.2):
		if hurtbox.receiver in _slide_hit:
			continue
		_slide_hit.append(hurtbox.receiver)
		var info: DamageInfo = make_hit(belly_damage())
		info.knockback = kd.belly_knockback
		info.stun = kd.belly_stun
		info.mark_strong()
		hurtbox.take_hit(info)
	if _slide_time <= 0.0 or not player.is_in_action():
		_land()


func _land() -> void:
	sliding = false
	player.play_model_action(&"BellyHit", 0.3)
	burst_fx(player.global_position + _slide_direction * 0.6, 1.4, player.slot.color)


# --- Floración del Hongo ---

var _bloom: Node3D


func ult_active() -> bool:
	return is_instance_valid(_bloom) and not _bloom.is_queued_for_deletion()


func bloom_duration() -> float:
	return kd.bloom_duration + 1.0 * hero(&"champaka_floracion") + upgrade_value(&"champaka_floracion_larga")


## Curación por segundo de la Floración: la de la duración base repartida (con más duración, cura más).
func bloom_heal_per_second(is_self: bool) -> float:
	return (kd.bloom_heal_self if is_self else kd.bloom_heal_allies) / kd.bloom_duration


func _use_ultimate() -> bool:
	var zone := FloracionZone.new()
	_bloom = zone
	_world().add_child(zone)
	zone.global_position = Vector3(player.global_position.x, 0.0, player.global_position.z)
	zone.setup(self, bloom_duration())
	say("¡Floración!", SPORE_COLOR, 1.4)
	player.play_model_action(&"Bloom", 0.9)
	shake_camera(Balance.combat.shake_light)
	return true


# --- Funga venenosa (reliquia): veneno alrededor ---

func funga_dps() -> float:
	return kd.funga_dps[clampi(RunState.stage, 0, kd.funga_dps.size() - 1)]


func _funga_update(delta: float) -> void:
	var active: bool = has_upgrade(&"champaka_funga") and not player.health.is_dead
	if active and _funga_ring == null:
		_funga_ring = MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = kd.funga_radius - 0.06
		torus.outer_radius = kd.funga_radius
		_funga_ring.mesh = torus
		_funga_ring.material_override = Fx.flat_material(Color(0.55, 0.8, 0.25, 0.6), 0.6)
		_funga_ring.position.y = 0.05
		_funga_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		player.add_child(_funga_ring)
	if _funga_ring != null:
		_funga_ring.visible = active
	if not active or not in_combat():
		return
	_funga_tick -= delta
	if _funga_tick > 0.0:
		return
	_funga_tick = FUNGA_TICK
	var info: DamageInfo = make_tick(funga_dps() * FUNGA_TICK)
	info.source = &"reliquia:funga_venenosa"
	info.is_melee = false
	Combat.deliver(info, CombatQuery.in_circle(player.get_tree(), DamageInfo.Team.ENEMIES,
			player.global_position, kd.funga_radius))


# --- Ayudas ---

## ¿Hay pelea? (enemigos en la sala; los que se van corriendo ya no cuentan).
func in_combat() -> bool:
	return not player.get_tree().get_nodes_in_group(&"enemies").is_empty()


## Jugadores vivos (incluido él) cerca de un punto.
func _allies_in(center: Vector3, radius: float) -> Array[PlayerCharacter]:
	var result: Array[PlayerCharacter] = []
	for node: Node in player.get_tree().get_nodes_in_group(&"players"):
		var ally := node as PlayerCharacter
		if ally != null and not ally.health.is_dead and not ally.is_downed() \
				and ally.global_position.distance_to(center) <= radius:
			result.append(ally)
	return result


func _world() -> Node:
	return player.get_parent()


func hud_bar() -> Dictionary:
	return {"label": "Esporas %d/%d" % [roundi(spores), roundi(spores_per_mushroom())],
			"value": spores / spores_per_mushroom(), "color": SPORE_COLOR, "pulse": false}


func hud_abilities() -> Array[Dictionary]:
	return [cooldown_slot("Abrazo", hug_cooldown), cooldown_slot("Panzazo", dodge_cooldown),
			ult_slot("Floración")]


func strong_cooldowns() -> Array[AbilityCooldown]:
	return [hug_cooldown]


func ability_cooldowns() -> Array[AbilityCooldown]:
	return [hug_cooldown]


func debug_lines() -> Array[String]:
	return ["Esporas %d" % roundi(spores), "Aplauso %d%%" % roundi(clap_chance() * 100.0)]
