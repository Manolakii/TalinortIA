class_name ChamanSombra
extends Enemy
## Chamán de la Sombra (GDD, Stage 1): mantiene ciegos a los Talinorteanos y los acelera
## un 20%. Se mantiene lejos.
## Desde el 2026-12-31 (pedido del grupo: "no hace nada más que tener un aurita y escapar"):
##   - Tira frascos de fuego de sombra, que dejan el piso prendido unos segundos (ShadowFlask).
##   - Si alguien se le acerca, explota la sombra a su alrededor: corta, con aviso, y después hay que aprovechar
##     hasta la próxima. Reemplaza a la zona del piso que lastimaba siempre y no dejaba pegarle.
##   - Reza y enciende a los cegados cercanos: por un rato corren y atacan mucho más. Se le puede cortar.
## Si lo matás, los cegados cercanos se aturden 3 s y algunos despiertan y huyen.

enum Cast { NONE, FIRE, RALLY, BURST }

const AURA_REFRESH := 0.25
## Empieza la explosión con el jugador bien adentro, no en el borde.
const BURST_TRIGGER := 0.85

var _aura_timer: float = 0.0
var _casting: Cast = Cast.NONE
var _cast_time: float = 0.0
var _fire_timer: float = 0.0
var _rally_timer: float = 0.0
var _burst_timer: float = 0.0
var _target: Node3D
var _strafe: float = 0.3
var _strafe_time: float = 0.0
## Las llamas que lo rodean mientras reza.
var _glow: ShadowFlames


func _ready() -> void:
	enemy_id = &"chaman_sombra"
	super._ready()
	# Con más de uno en la sala, que no hagan todo a la vez.
	_fire_timer = randf_range(0.8, 0.6 * attack_interval_time())
	_rally_timer = randf_range(1.5, 0.45 * data.rally_interval)


func _think(delta: float) -> void:
	_aura_timer -= delta
	if _aura_timer <= 0.0:
		_aura_timer = AURA_REFRESH
		for blinded: Enemy in _blinded_nearby():
			blinded.status.apply(StatusEffects.SHADOW_HASTE, AURA_REFRESH * 2.0)
	if status.has(StatusEffects.STUN):
		stop(delta)
		return
	if status.has(StatusEffects.FEAR):
		steer(-flat_direction_to(fear_origin), data.move_speed * 1.3, delta)
		return
	_target = nearest_target()
	if _target == null:
		stop(delta)
		return
	_fire_timer -= delta
	_rally_timer -= delta
	_burst_timer -= delta
	if _casting != Cast.NONE:
		_cast_time += delta
		stop(delta)
		turn_towards(flat_direction_to(_target.global_position), delta)
		if _casting == Cast.FIRE and _cast_time >= windup_time():
			_casting = Cast.NONE
			_aim_fire()
		elif _casting == Cast.RALLY and _cast_time >= rally_windup():
			_casting = Cast.NONE
			act(&"_rally")
		elif _casting == Cast.BURST and _cast_time >= burst_windup():
			_casting = Cast.NONE
			act(&"_burst")
		return
	_strafe_time -= delta
	if _strafe_time <= 0.0:
		_strafe_time = randf_range(1.4, 2.6)
		_strafe = [-0.6, -0.3, 0.3, 0.6].pick_random()
	keep_distance(_target, data.preferred_distance, delta, _strafe)
	if status.has(StatusEffects.BLIND):
		return
	if _burst_timer <= 0.0 and flat_distance_to(_target.global_position) <= data.burst_radius * BURST_TRIGGER:
		_burst_timer = data.burst_interval * Scaling.current_attack_pace()
		act(&"_start_burst")
	elif _rally_timer <= 0.0 and not _to_rally().is_empty():
		_rally_timer = data.rally_interval * Scaling.current_attack_pace()
		act(&"_start_rally")
	elif _fire_timer <= 0.0 and flat_distance_to(_target.global_position) <= data.attack_range:
		_fire_timer = attack_interval_time()
		act(&"_start_fire")


func _net_actions() -> Array[StringName]:
	return [&"_start_fire", &"_throw_fire", &"_start_rally", &"_rally", &"_start_burst", &"_burst"]


func rally_windup() -> float:
	return data.rally_windup * Scaling.current_windup()


func burst_windup() -> float:
	return data.burst_windup * Scaling.current_windup()


# --- Explosión de sombra ---

func _start_burst() -> void:
	_casting = Cast.BURST
	_cast_time = 0.0
	_stop_glow()
	telegraph.show_circle(data.burst_radius, burst_windup())
	if model != null:
		model.play_action("Spellcast_Raise", burst_windup())


func _burst() -> void:
	_casting = Cast.NONE
	telegraph.hide_telegraph()
	var info: DamageInfo = make_attack(data.burst_damage / data.damage)
	info.is_melee = false
	Combat.deliver(info, CombatQuery.in_circle(get_tree(), DamageInfo.Team.PLAYERS, global_position,
			data.burst_radius))
	Fx.ring_burst(get_parent(), global_position, data.burst_radius, ShadowZone.SHADOW_COLOR.lightened(0.25), 0.35)
	var flames := ShadowFlames.make(data.burst_radius * 0.75, 16, 1.5)
	get_parent().add_child(flames)
	flames.global_position = Vector3(global_position.x, 0.05, global_position.z)
	flames.create_tween().tween_callback(flames.put_out.bind(0.25)).set_delay(0.2)
	Sound.play("shadow_fire", -2.0)


# --- Fuego de sombra ---

func _start_fire() -> void:
	_casting = Cast.FIRE
	_cast_time = 0.0
	if model != null:
		model.play_attack(windup_time())


func _aim_fire() -> void:
	# Un poco adelante de donde va: el fuego le corta el paso.
	var landing: Vector3 = _target.global_position
	var mover := _target as CharacterBody3D
	if mover != null:
		landing += Vector3(mover.velocity.x, 0.0, mover.velocity.z) * data.flight_time * 0.4
	act(&"_throw_fire", [landing])


func _throw_fire(landing: Vector3) -> void:
	_casting = Cast.NONE
	var flask := ShadowFlask.new()
	flask.fire_dps = data.fire_dps
	flask.fire_time = data.fire_time
	get_parent().add_child(flask)
	var info: DamageInfo = make_attack()
	info.is_melee = false
	flask.launch(global_position + Vector3.UP * 1.9, landing, data.flight_time, data.impact_radius, info)


# --- Rezo ---

## Los cegados que encendería ahora: los más cercanos que no lo están.
func _to_rally() -> Array[Enemy]:
	var near: Array[Enemy] = _blinded_nearby(data.rally_radius).filter(func(enemy: Enemy) -> bool:
		return not enemy.status.has(StatusEffects.FRENZY) and not enemy.asleep and not enemy.waiting)
	near.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return flat_distance_to(a.global_position) < flat_distance_to(b.global_position))
	return near.slice(0, data.rally_targets)


## Levanta el bastón y se le junta la sombra alrededor. Si lo aturden, se corta.
func _start_rally() -> void:
	_casting = Cast.RALLY
	_cast_time = 0.0
	if model != null:
		model.play_action("Spellcast_Raise", rally_windup())
	Dialogue.say("chaman_rezo", global_position + Vector3.UP * 3.0, ShadowZone.SHADOW_COLOR.lightened(0.5))
	Sound.play("shadow", -4.0)
	_stop_glow()
	_glow = ShadowFlames.make(data.body_radius * 1.6, 9, data.body_height * 0.8)
	_glow.position.y = 0.05
	add_child(_glow)


## Un hilo de sombra le llega a cada uno y lo enciende.
func _rally() -> void:
	_casting = Cast.NONE
	_stop_glow()
	Fx.ring_burst(get_parent(), global_position, 3.0, ShadowZone.SHADOW_COLOR.lightened(0.2), 0.35)
	Sound.play("shadow_fire", -2.0)
	var from: Vector3 = global_position + Vector3.UP * 2.1
	for blinded: Enemy in _to_rally():
		var to: Vector3 = blinded.global_position + Vector3.UP * 0.9
		Fx.beam(get_parent(), from, (to - from).normalized(), from.distance_to(to), 0.16,
				ShadowZone.SHADOW_COLOR.lightened(0.35), 0.35)
		# En las copias (online) no hace nada: el estado llega del anfitrión.
		blinded.status.apply(StatusEffects.FRENZY, data.rally_time)


func _on_interrupted() -> void:
	_casting = Cast.NONE
	telegraph.hide_telegraph()
	_stop_glow()


func _stop_glow() -> void:
	if is_instance_valid(_glow):
		_glow.put_out(0.25)
	_glow = null


## Los cegados (Talinorteanos y Honderos) a cierta distancia.
func _blinded_nearby(radius: float = -1.0) -> Array[Enemy]:
	if radius < 0.0:
		radius = data.aura_radius
	var result: Array[Enemy] = []
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy == null or enemy == self or enemy.awake:
			continue
		if not (enemy is TalinorteanoCegado or enemy is HonderoCegado):
			continue
		if flat_distance_to(enemy.global_position) <= radius:
			result.append(enemy)
	return result


func _on_died(info: DamageInfo) -> void:
	# Se rompe la sombra: se tiene que notar.
	Fx.ring_burst(get_parent(), global_position, data.death_radius * 0.5, ShadowZone.SHADOW_COLOR, 0.6)
	Events.camera_shake_requested.emit(Balance.combat.shake_heavy * 0.4)
	Events.floating_text_requested.emit(global_position + Vector3.UP * 3.0, "¡Se rompió la sombra!",
			ShadowZone.SHADOW_COLOR.lightened(0.5))
	# Online: a quién despierta lo decide el anfitrión.
	for blinded: Enemy in _blinded_nearby(data.death_radius) if not Net.is_client else ([] as Array[Enemy]):
		blinded.status.apply(StatusEffects.STUN, data.death_stun)
		if randf() < data.wake_chance:
			blinded.wake_and_flee()
		else:
			Events.floating_text_requested.emit(blinded.global_position + Vector3.UP * 2.4, "¿Eh?",
					Color(0.85, 0.95, 1.0))
	_stop_glow()
	super._on_died(info)


func _build_extras() -> void:
	var robe := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = data.body_radius * 0.5
	cone.bottom_radius = data.body_radius * 1.25
	cone.height = data.body_height * 0.75
	robe.mesh = cone
	robe.position.y = data.body_height * 0.375
	robe.material_override = Fx.flat_material(data.body_color.darkened(0.25))
	visual.add_child(robe)
	var orb := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.16
	sphere.height = 0.32
	orb.mesh = sphere
	orb.position = Vector3(data.body_radius + 0.2, data.body_height * 1.05, 0.0)
	orb.material_override = Fx.flat_material(ShadowZone.SHADOW_COLOR.lightened(0.3), 3.0)
	visual.add_child(orb)
