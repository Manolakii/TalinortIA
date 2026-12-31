class_name SpiritTurtle
extends Combatant
## Alma de la Tortuga (definitiva del Maestro Uwey, rework del grupo 2026-12-03): una tortuga
## espiritual grande que pelea sola 20 s. Pega adelante en área cada 1,4 s y usa una sola vez cada
## una de sus tres habilidades, de a una por vez:
##   Provocar: los enemigos cercanos le pegan a ella 3 s y recibe 30% menos (no ataca mientras).
##   Caudal de Agua: un chorro adelante 3 s, más ancho y más corto que el Riel del Croco (no ataca).
##   Caparazón: escudo de 10 a los aliados cercanos.
## Los enemigos la pueden atacar. La barra de la definitiva no se carga mientras está.

const SPIRIT := Color(0.55, 0.9, 1.0)
## Modelo de Stewie (hecho de cero, 2026-12-31) y su alto en el juego.
const MODEL_PATH := "res://assets/models/characters/maestro/stewie.glb"
const MODEL_HEIGHT := 2.1
const WATER := Color(0.3, 0.6, 1.0)
const WATER_SHADER: Shader = preload("res://assets/shaders/fx/water_jet.gdshader")
const WATER_TICK := 0.25

enum Special { TAUNT, WATER, SHELL }

var kit: MaestroKit
var kd: MaestroKitData
var _time_left: float = 20.0
var _attack_cooldown: float = 0.8
var _used: Array[int] = []
## Habilidad en curso y cuánto le queda.
var _special: int = -1
var _special_left: float = 0.0
var _water_tick: float = 0.0
var _water_beam: MeshInstance3D
var _facing: Vector3 = Vector3.FORWARD
var visual: Node3D
var _done: bool = false
var _model: PlayerModel
var _last_position: Vector3


func setup(owner_kit: MaestroKit) -> void:
	kit = owner_kit
	kd = kit.kd
	_time_left = kd.turtle_duration
	_facing = kit.player.aim_direction
	collision_layer = 0
	collision_mask = 0
	_build()
	var health_bonus: float = 1.0 + kit.upgrade_value(&"maestro_caparazon_reforzado") \
			+ MetaProgress.bonus_for(kit.player.slot, &"maestro_stewie")
	setup_combatant(DamageInfo.Team.PLAYERS, kd.turtle_health * health_bonus, 1.2, 1.6, visual)
	add_to_group(&"enemy_targets")
	health.died.connect(func(_info: DamageInfo) -> void: _leave())
	_entrance()


func can_be_targeted_by_enemies() -> bool:
	return is_targetable() and not _done


func effect_style() -> EffectStyle:
	return kit.data.effect_style if is_instance_valid(kit) else null


func effect_color() -> Color:
	return SPIRIT


func target_priority() -> float:
	return 0.6 if _special == Special.TAUNT else 1.4


func _modify_incoming(info: DamageInfo) -> void:
	info.knockback = 0.0
	info.stun = 0.0
	if _special == Special.TAUNT:
		info.amount *= 1.0 - kd.taunt_damage_reduction


func _physics_process(delta: float) -> void:
	if _done or not is_instance_valid(kit) or not is_instance_valid(kit.player):
		if not _done:
			_vanish()
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_leave()
		return
	if _model != null:
		var moved: float = Vector2(global_position.x - _last_position.x, global_position.z - _last_position.z).length()
		_model.update(minf(moved / maxf(delta, 0.0001), 4.0), false, delta)
		_last_position = global_position
	else:
		visual.position.y = 0.15 + sin(Time.get_ticks_msec() * 0.003) * 0.12
	var target: Hurtbox = CombatQuery.nearest(get_tree(), DamageInfo.Team.ENEMIES, global_position, 14.0)
	if target != null and _special != Special.WATER:
		var to_target: Vector3 = target.global_position - global_position
		to_target.y = 0.0
		if to_target.length_squared() > 0.01:
			_facing = _facing.slerp(to_target.normalized(), minf(delta * 6.0, 1.0)).normalized()
			visual.rotation.y = atan2(-_facing.x, -_facing.z)
	if _special != Special.WATER and _special != Special.TAUNT:
		_walk(target, delta)
	if _special >= 0:
		_update_special(delta)
		return
	if kit.is_real():
		_choose_special(target)
	if _special >= 0:
		return
	_attack_cooldown -= delta
	if _attack_cooldown <= 0.0 and target != null:
		_attack_cooldown = kd.turtle_attack_interval
		_basic_attack()


## Camina hacia el enemigo más cercano (hasta quedar a tiro) sin alejarse mucho del Maestro.
func _walk(target: Hurtbox, delta: float) -> void:
	var goal: Vector3
	var stop: float
	var owner_position: Vector3 = kit.player.global_position
	if target != null and target.global_position.distance_to(owner_position) <= kd.turtle_leash:
		goal = target.global_position
		stop = kd.turtle_attack_reach
	else:
		goal = owner_position
		stop = 3.0
	var to_goal := Vector3(goal.x - global_position.x, 0.0, goal.z - global_position.z)
	if to_goal.length() <= stop:
		return
	global_position += to_goal.normalized() * minf(kd.turtle_speed * delta, to_goal.length() - stop)


## Golpe en área adelante.
func _basic_attack() -> void:
	var center: Vector3 = global_position + _facing * kd.turtle_attack_reach
	var info: DamageInfo = kit.make_hit(kd.turtle_attack_damage, DamageInfo.Kind.SUMMON, self)
	info.origin = global_position
	info.knockback = 3.0
	info.is_melee = true
	info.hitstop = 0.0
	Combat.deliver(info, CombatQuery.in_circle(get_tree(), DamageInfo.Team.ENEMIES, center, kd.turtle_attack_radius))
	AttackEffects.strike(self, effect_style(), center, _facing, kd.turtle_attack_radius, 360.0, SPIRIT)
	Sound.play("hit_heavy", -8.0)
	_animate(&"Attack", 0.6)
	var tween: Tween = create_tween()
	tween.tween_property(visual, "scale", Vector3(1.1, 0.9, 1.1), 0.08)
	tween.tween_property(visual, "scale", Vector3.ONE, 0.15)


# --- Habilidades (una vez cada una, de a una) ---

## La tortuga decide sola cuándo usar cada habilidad.
func _choose_special(target: Hurtbox) -> void:
	var near_enemies: int = CombatQuery.in_circle(get_tree(), DamageInfo.Team.ENEMIES, global_position,
			kd.taunt_radius).size()
	var hurt_allies: int = 0
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var ally := node as PlayerCharacter
		if ally != null and not ally.health.is_dead and ally.health.ratio() < 0.75 \
				and ally.global_position.distance_to(global_position) <= kd.shell_radius:
			hurt_allies += 1
	var ending: bool = _time_left < 6.0
	if not _used.has(Special.SHELL) and (hurt_allies > 0 or (ending and near_enemies > 0)):
		_start_special(Special.SHELL)
	elif not _used.has(Special.TAUNT) and (near_enemies >= 3 or hurt_allies > 0 or (ending and near_enemies > 0)):
		_start_special(Special.TAUNT)
	elif not _used.has(Special.WATER) and target != null and (_enemies_in_water() >= 2 or ending):
		_start_special(Special.WATER)


func _start_special(special: int) -> void:
	kit.announce(&"turtle_special", [special])


func start_special(special: int) -> void:
	if _done or _used.has(special):
		return
	if _special >= 0:
		_end_special()
	_used.append(special)
	_special = special
	match special:
		Special.TAUNT:
			_special_left = kd.taunt_duration
			for hurtbox: Hurtbox in CombatQuery.in_circle(get_tree(), DamageInfo.Team.ENEMIES, global_position,
					kd.taunt_radius):
				var enemy := hurtbox.receiver as Enemy
				if enemy != null and not Net.is_client:
					enemy.focus_target = self
			glow(SPIRIT, 0.22)          # apenas: con más, quedaba toda blanca los 3 segundos
			_animate(&"Taunt", kd.taunt_duration)
			_say("¡Acá, cobardes!")
			Sound.play("roar", -6.0)
			# Golpes contra el piso para que se note.
			var stomp: Tween = create_tween().set_loops(3)
			stomp.tween_property(visual, "position:y", 0.9, 0.25).set_ease(Tween.EASE_OUT)
			stomp.tween_property(visual, "position:y", 0.0 if _model != null else 0.1, 0.2).set_ease(Tween.EASE_IN)
			stomp.tween_callback(func() -> void:
				Fx.ring_burst(get_parent(), global_position, kd.taunt_radius * 0.6, SPIRIT, 0.3))
		Special.WATER:
			_special_left = kd.water_duration
			_water_tick = 0.0
			_water_beam.visible = true
			_animate(&"Water", kd.water_duration)
			_say("¡Caudal de Agua!")
		Special.SHELL:
			_special_left = 0.6
			for node: Node in get_tree().get_nodes_in_group(&"players"):
				var ally := node as PlayerCharacter
				if ally != null and not ally.health.is_dead \
						and ally.global_position.distance_to(global_position) <= kd.shell_radius:
					ally.health.add_shield(ally.health.shield + kd.shell_shield)
			Fx.ring_burst(get_parent(), global_position, kd.shell_radius, SPIRIT, 0.5)
			_animate(&"Shell", 0.7)
			_say("¡Caparazón!")


func _update_special(delta: float) -> void:
	_special_left -= delta
	if _special == Special.WATER:
		var from: Vector3 = global_position + Vector3.UP * 0.8
		Fx.place_beam(_water_beam, from, _facing, kd.water_length)
		_water_tick -= delta
		if _water_tick <= 0.0:
			_water_tick += WATER_TICK
			var info: DamageInfo = kit.make_hit(kd.water_dps * WATER_TICK, DamageInfo.Kind.SUMMON, self)
			info.is_melee = false
			info.hitstop = 0.0
			info.knockback = 1.5
			info.tags.append(&"tick")
			Combat.deliver(info, CombatQuery.in_line(get_tree(), DamageInfo.Team.ENEMIES, from,
					from + _facing * kd.water_length, kd.water_width))
	if _special_left <= 0.0:
		_end_special()


func _end_special() -> void:
	if _special == Special.TAUNT:
		glow(Color.BLACK, 0.0)
		for node: Node in get_tree().get_nodes_in_group(&"enemies"):
			var enemy := node as Enemy
			if enemy != null and enemy.focus_target == self:
				enemy.focus_target = null
	if _special == Special.WATER:
		_water_beam.visible = false
	_special = -1
	_attack_cooldown = 0.4


func _enemies_in_water() -> int:
	var from: Vector3 = global_position
	return CombatQuery.in_line(get_tree(), DamageInfo.Team.ENEMIES, from, from + _facing * kd.water_length,
			kd.water_width).size()


# --- Aparecer y desaparecer ---

## Aparición imponente (mejora): al aparecer pega a los cercanos.
func _entrance() -> void:
	visual.scale = Vector3.ONE * 0.1
	var tween: Tween = create_tween()
	tween.tween_property(visual, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Fx.ring_burst(get_parent(), global_position, kd.entrance_radius, SPIRIT, 0.45)
	if kit.has_upgrade(&"maestro_aparicion_imponente"):
		var info: DamageInfo = kit.make_hit(kit.upgrade_value(&"maestro_aparicion_imponente"), DamageInfo.Kind.SUMMON, self)
		info.knockback = 6.0
		Combat.deliver(info, CombatQuery.in_circle(get_tree(), DamageInfo.Team.ENEMIES, global_position, kd.entrance_radius))


## Se le acabó el tiempo o la rompieron.
func _leave() -> void:
	if is_instance_valid(kit) and kit.turtle == self:
		if kit.is_real():
			kit.announce(&"turtle_gone")
		elif _time_left < -1.0:
			vanish()
	else:
		vanish()


## Copia: que esté donde está la original.
func follow(point: Vector3) -> void:
	global_position = global_position.lerp(point, 0.15) if global_position.distance_to(point) < 4.0 else point


func vanish() -> void:
	_vanish()


func _vanish() -> void:
	if _done:
		return
	_done = true
	if _special >= 0:
		_end_special()
	remove_from_group(&"enemy_targets")
	Fx.ring_burst(get_parent(), global_position, 2.0, SPIRIT, 0.4)
	var tween: Tween = create_tween()
	tween.tween_property(visual, "scale", Vector3(0.01, 0.01, 0.01), 0.4)
	tween.tween_callback(queue_free)


func _animate(animation: StringName, duration: float) -> void:
	if _model != null:
		_model.play_action(animation, duration)


func _say(text: String) -> void:
	var numbers := get_tree().get_first_node_in_group(&"damage_numbers") as DamageNumbers
	if numbers != null:
		numbers.show_text(global_position + Vector3.UP * 2.5, text, SPIRIT, 1.0, self)


## Modelo de Stewie; si no carga, una tortuga translúcida de placeholder.
func _build() -> void:
	visual = Node3D.new()
	add_child(visual)
	_model = PlayerModel.new()
	visual.add_child(_model)
	if _model.setup(MODEL_PATH, MODEL_HEIGHT):
		for material: StandardMaterial3D in _model.materials:
			register_flash_material(material)
		_model.play_action(&"Spawn", 0.6)
		_last_position = global_position
		_build_water_beam()
		return
	_model.queue_free()
	_model = null
	var material := Fx.flat_material(Color(SPIRIT, 0.55), 1.4)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var shell := MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 1.3
	dome.height = 1.4
	dome.is_hemisphere = true
	shell.mesh = dome
	shell.position.y = 0.3
	shell.material_override = material
	visual.add_child(shell)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.38
	head_mesh.height = 0.7
	head.mesh = head_mesh
	head.position = Vector3(0, 0.6, -1.45)
	head.material_override = material
	visual.add_child(head)
	for i: int in 4:
		var leg := MeshInstance3D.new()
		var leg_mesh := CylinderMesh.new()
		leg_mesh.top_radius = 0.22
		leg_mesh.bottom_radius = 0.28
		leg_mesh.height = 0.5
		leg.mesh = leg_mesh
		leg.position = Vector3(0.9 if i % 2 == 0 else -0.9, 0.2, 0.8 if i < 2 else -0.8)
		leg.material_override = material
		visual.add_child(leg)
	register_flash_material(material)
	_build_water_beam()


func _build_water_beam() -> void:
	_water_beam = MeshInstance3D.new()
	var beam := PlaneMesh.new()
	beam.size = Vector2(kd.water_width, 1.0)
	_water_beam.mesh = beam
	var water := ShaderMaterial.new()
	water.shader = WATER_SHADER
	water.set_shader_parameter("edge_color", WATER)
	_water_beam.material_override = water
	_water_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_water_beam.visible = false
	_water_beam.top_level = true
	add_child(_water_beam)
