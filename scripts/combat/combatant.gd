class_name Combatant
extends CharacterBody3D
## Base de todo lo que pelea (jugadores y enemigos): vida, estados, hurtbox,
## empuje, hitstop y destello al recibir daño.
##
## Las subclases llaman a setup_combatant() y, en su _physics_process, a combat_tick():
## si devuelve false, están congeladas por hitstop y no hacen nada en ese frame.

signal hit_taken(info: DamageInfo)
signal hit_avoided(info: DamageInfo)
signal died(info: DamageInfo)

var team: DamageInfo.Team = DamageInfo.Team.ENEMIES
var health: HealthComponent
var status: StatusEffects
var hurtbox: Hurtbox
## Empuje recibido; se suma al movimiento y se va frenando solo.
var knockback_velocity: Vector3 = Vector3.ZERO
## Altura del piso donde camina (se toma la primera vez que se mueve). Se mueven "flotando",
## sin gravedad: si un choque contra una esquina lo subía, quedaba en el aire para siempre y
## pasaba por arriba de las paredes (el Gronk Gigante, reportado por el grupo, 2026-11-20).
var ground_height: float = NAN
var hitstop_left: float = 0.0

var _config: CombatConfig
var _flash_materials: Array[StandardMaterial3D] = []
var _flash_tween: Tween
var _last_flash: int = -1000
var _jitter_node: Node3D
var _jitter_base: Vector3 = Vector3.ZERO
## Burbuja del escudo (pedido del grupo: no se notaba quién tenía escudo).
var _shield_bubble: MeshInstance3D
var _shield_material: ShaderMaterial
var _shield_amount: float = 0.0
var _shield_tween: Tween
const SHIELD_COLOR := Color(0.72, 0.88, 1.0)
const SHIELD_SHADER: Shader = preload("res://assets/shaders/shield_bubble.gdshader")


func setup_combatant(which_team: DamageInfo.Team, max_health: float, radius: float,
		height: float, jitter_node: Node3D) -> void:
	_config = Balance.combat
	team = which_team
	_jitter_node = jitter_node
	if health == null:
		health = HealthComponent.new()
		health.name = "Health"
		add_child(health)
		health.died.connect(_on_health_died)
		status = StatusEffects.new()
		status.name = "Status"
		add_child(status)
		hurtbox = Hurtbox.new()
		hurtbox.name = "Hurtbox"
		hurtbox.team = which_team
		add_child(hurtbox)
		health.shield_changed.connect(_on_shield_changed)
		health.shield_broken.connect(_on_shield_broken)
	health.setup(max_health)
	hurtbox.radius = radius
	hurtbox.height = height


## Devuelve false si está congelado por hitstop.
func combat_tick(delta: float) -> bool:
	if hitstop_left > 0.0:
		hitstop_left -= delta
		if _jitter_node != null:
			var shake := Vector3(randf_range(-0.06, 0.06), 0.0, randf_range(-0.04, 0.04))
			_jitter_node.position = _jitter_base + (shake if hitstop_left > 0.0 else Vector3.ZERO)
		return false
	health.tick(delta)
	status.tick(delta)
	knockback_velocity = knockback_velocity.lerp(Vector3.ZERO,
			1.0 - exp(-_config.knockback_damping * delta))
	return true


func freeze(seconds: float) -> void:
	if seconds <= 0.0:
		return
	if hitstop_left <= 0.0 and _jitter_node != null:
		_jitter_base = _jitter_node.position
	hitstop_left = maxf(hitstop_left, seconds)


func is_frozen() -> bool:
	return hitstop_left > 0.0


func is_targetable() -> bool:
	return health != null and not health.is_dead


func receive_hit(info: DamageInfo) -> bool:
	if Net.online and not info.from_net:
		var judge: NetEnemies.Judge = Net.enemies.judge(self, info)
		if judge != NetEnemies.Judge.HERE:
			return judge == NetEnemies.Judge.GHOST and not health.is_dead
	if health.is_dead:
		return false
	if info.from_net:
		_take(info)
		return true
	if health.is_invulnerable():
		_on_blocked_by_invulnerability(info)
		hit_avoided.emit(info)
		return false
	var miss_text: String = _try_avoid(info)
	if miss_text != "":
		Events.hit_avoided.emit(self, miss_text)
		hit_avoided.emit(info)
		return false

	if is_instance_valid(info.attacker) and info.attacker.has_method("outgoing_damage_multiplier"):
		info.amount *= info.attacker.outgoing_damage_multiplier(info)
	_modify_incoming(info)
	_take(info)
	return true


## El golpe conectó: descuenta la vida, empuja, aturde y avisa.
func _take(info: DamageInfo) -> void:
	var amount: float = info.amount
	health.apply_damage(info)
	if Net.online:
		_share_hit(info, amount)
	if info.knockback > 0.0:
		knockback_velocity = info.push_direction(global_position) * info.knockback
	if info.stun > 0.0:
		_get_stunned(info.stun)
	# La micro pausa y la sacudida de los golpes de los jugadores son solo de los fuertes (2026-12-29).
	var weighty: bool = info.attacker_team == DamageInfo.Team.ENEMIES or info.is_strong()
	if weighty:
		freeze(info.hitstop)
	flash()
	if weighty and info.shake > 0.0 and not info.from_net:
		Events.camera_shake_requested.emit(info.shake)
	_after_hit(info)
	hit_taken.emit(info)
	Events.hit_landed.emit(info, self)


func _get_stunned(seconds: float) -> void:
	status.apply(StatusEffects.STUN, seconds)


## Online: contarles a las otras compus que este golpe conectó.
func _share_hit(_info: DamageInfo, _amount: float) -> void:
	pass


# --- Escudo visible ---

func _on_shield_changed(amount: float, maximum: float) -> void:
	var before: float = _shield_amount
	_shield_amount = amount
	if amount <= 0.0:
		if _shield_bubble != null:
			_shield_bubble.visible = false
		return
	if _shield_bubble == null:
		_build_shield_bubble()
	var was_visible: bool = _shield_bubble.visible
	_shield_bubble.visible = true
	var ratio: float = clampf(amount / maxf(maximum, 0.01), 0.0, 1.0)
	# Más lleno, borde más grueso. Destella cuando absorbe un golpe o suma, no cuando se va gastando solo.
	_shield_material.set_shader_parameter("level", ratio)
	if was_visible and absf(amount - before) < 1.0:
		return
	if _shield_tween != null:
		_shield_tween.kill()
	_shield_tween = _shield_bubble.create_tween()
	_shield_tween.tween_method(func(value: float) -> void: _shield_material.set_shader_parameter("flash", value),
			1.0, 0.0, 0.25)
	if not was_visible:
		_shield_bubble.scale = Vector3.ONE * 0.6
		_shield_tween.parallel().tween_property(_shield_bubble, "scale", Vector3.ONE, 0.15)
	else:
		_shield_bubble.scale = Vector3.ONE


func _on_shield_broken() -> void:
	if _shield_bubble != null:
		_shield_bubble.visible = false
	if is_inside_tree():
		Fx.ring_burst(get_parent(), global_position, hurtbox.radius * 2.2, SHIELD_COLOR, 0.25)
		Events.floating_text_requested.emit(global_position + Vector3.UP * (hurtbox.height + 0.9),
				"¡Escudo roto!", SHIELD_COLOR)


func _build_shield_bubble() -> void:
	_shield_bubble = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	var size: float = maxf(hurtbox.radius * 1.7, hurtbox.height * 0.62)
	sphere.radius = size
	sphere.height = size * 2.0
	_shield_bubble.mesh = sphere
	_shield_material = ShaderMaterial.new()
	_shield_material.shader = SHIELD_SHADER
	_shield_material.set_shader_parameter("color", SHIELD_COLOR)
	_shield_bubble.material_override = _shield_material
	_shield_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shield_bubble.position.y = hurtbox.height * 0.5
	add_child(_shield_bubble)


# --- Efectos de golpe (AttackEffects) ---

## Cómo se ven los golpes de este personaje. null = los efectos comunes.
func effect_style() -> EffectStyle:
	return null


## Color del borde de sus golpes.
func effect_color() -> Color:
	return Color.WHITE


func clear_flash_materials() -> void:
	_flash_materials.clear()


## Las subclases registran acá los materiales que tienen que destellar.
func register_flash_material(material: StandardMaterial3D) -> void:
	material.emission_enabled = true
	material.emission = Color.WHITE
	material.emission_energy_multiplier = 0.0
	_flash_materials.append(material)


## Brillo sostenido de un color (por ejemplo, mientras carga un golpe). energy 0 = apagado.
func glow(color: Color, energy: float) -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		return  # el destello de daño tiene prioridad
	for material: StandardMaterial3D in _flash_materials:
		material.emission = color if energy > 0.0 else Color.WHITE
		material.emission_energy_multiplier = energy
	ComicActors.wake(_flash_materials)


## Destello de golpe. Con varios pegándole a la vez, el de cada golpe lo dejaba blanco todo el tiempo.
func flash() -> void:
	var now: int = Time.get_ticks_msec()
	if _flash_materials.is_empty() or now - _last_flash < roundi(_config.flash_gap * 1000.0):
		return
	_last_flash = now
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.set_parallel(true)
	for material: StandardMaterial3D in _flash_materials:
		material.emission_energy_multiplier = _config.flash_energy
		_flash_tween.tween_property(material, "emission_energy_multiplier", 0.0,
				_config.flash_duration)
	ComicActors.wake(_flash_materials)


## Velocidad de movimiento más el empuje recibido.
func move_with_knockback(move_velocity: Vector3) -> void:
	velocity = move_velocity + knockback_velocity
	velocity.y = 0.0
	move_and_slide()
	stay_on_ground()


## Vuelve a la altura del piso si un choque lo levantó o lo hundió.
func stay_on_ground() -> void:
	if is_nan(ground_height):
		ground_height = global_position.y
	elif absf(global_position.y - ground_height) > 0.01:
		global_position.y = ground_height


# --- Para sobreescribir ---

## Si el golpe se esquiva por algo propio (por ejemplo, la Suerte de Tali),
## devuelve el texto a mostrar. Si no, "".
func _try_avoid(_info: DamageInfo) -> String:
	return ""


## Ajusta un golpe antes de aplicarlo (por ejemplo, el élite Blindado recibe menos de frente).
func _modify_incoming(_info: DamageInfo) -> void:
	pass


## Lo llamó un golpe mientras era invulnerable (por ejemplo, durante la esquiva).
func _on_blocked_by_invulnerability(_info: DamageInfo) -> void:
	pass


func _after_hit(_info: DamageInfo) -> void:
	pass


func _on_health_died(info: DamageInfo) -> void:
	died.emit(info)
