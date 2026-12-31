class_name HitEffects
extends Node3D
## Efectos de golpe (pedido del grupo, 2026-11-16: que pegar se sienta todavía mejor):
##   chispas al pegar (más grandes y doradas en los críticos), una nubecita de sombra cuando
##   muere un enemigo (la sombra lo suelta) y polvo al esquivar.
## Pegar y recibir se leen distinto (2026-12-29): pegar son chispas claras que brillan y salen
## disparadas, con un destello en el punto de impacto; recibir daño son gotas rojas más grandes y pesadas, que caen y casi no brillan.
## Los personajes con estilo propio (CharacterData.effect_style) usan AttackEffects en vez de las
## chispas comunes.
## Usa pools de partículas (CLAUDE.md: nada de crear nodos sin parar).

const SPARKS := 10
const FLASHES := 10
const HURTS := 8
const PUFFS := 6
const DUSTS := 4
## Colores en lineal (así los toma el material): en pantalla se ven más claros que acá.
const SPARK_COLOR := Color(1.0, 0.78, 0.42)
const CRIT_COLOR := Color(1.0, 0.6, 0.1)
const HURT_COLOR := Color(1.0, 0.07, 0.1)
const PUFF_COLOR := Color(0.2, 0.06, 0.38)
const DUST_COLOR := Color(0.5, 0.4, 0.27)
## Brillo: por encima de 1,2 (el umbral del glow de las salas) las partículas resplandecen.
const SPARK_GLOW := 3.0
const FLASH_GLOW := 0.9
const HURT_GLOW := 1.6
const PUFF_GLOW := 1.0

var attack_effects := AttackEffects.new()
var _sparks: Array[CPUParticles3D] = []
var _flashes: Array[CPUParticles3D] = []
var _hurts: Array[CPUParticles3D] = []
var _puffs: Array[CPUParticles3D] = []
var _dusts: Array[CPUParticles3D] = []
var _next: Dictionary = {"spark": 0, "flash": 0, "hurt": 0, "puff": 0, "dust": 0}


func _ready() -> void:
	add_child(attack_effects)
	for i: int in SPARKS:
		_sparks.append(_make_sparks())
	for i: int in FLASHES:
		_flashes.append(_make_flash())
	for i: int in HURTS:
		_hurts.append(_make_hurt())
	for i: int in PUFFS:
		_puffs.append(_make_puff())
	for i: int in DUSTS:
		_dusts.append(_make_dust())
	Events.hit_landed.connect(_on_hit_landed)
	Events.enemy_died.connect(_on_enemy_died)
	Events.dodged.connect(_on_dodged)


## Dibuja una vez cada partícula en `at` (bajo el piso), para que se prepare al entrar a la sala.
func prewarm(at: Vector3) -> void:
	for pool: Array[CPUParticles3D] in [_sparks, _flashes, _hurts, _puffs, _dusts]:
		pool[0].global_position = at
		pool[0].restart()


func _on_hit_landed(info: DamageInfo, target: Node3D) -> void:
	if not is_instance_valid(target) or info.final_amount <= 0.0 or info.has_tag(&"tick"):
		return
	var at: Vector3 = target.global_position + Vector3.UP * 1.0
	var away: Vector3 = target.global_position - info.origin
	away.y = 0.0
	away = away.normalized() if away.length_squared() > 0.01 else Vector3.UP
	var big: bool = info.is_crit or info.final_amount >= 40.0
	if info.attacker_team == DamageInfo.Team.ENEMIES:
		var drops: CPUParticles3D = _take(_hurts, "hurt")
		drops.global_position = at
		drops.direction = (away + Vector3.UP * 0.9).normalized()
		drops.amount = 22 if big else 15
		drops.restart()
		return
	var attacker := _attacker_of(info)
	if attacker != null and attacker.effect_style() != null and info.kind != DamageInfo.Kind.PROC:
		attack_effects.impact(attacker.effect_style(), target, away if away != Vector3.UP else Vector3.RIGHT,
				info.tint if info.tint.a > 0.0 else attacker.effect_color(), info.is_strong())
		return
	var sparks: CPUParticles3D = _take(_sparks, "spark")
	sparks.global_position = at
	sparks.direction = (away + Vector3.UP * 0.6).normalized()
	sparks.color = CRIT_COLOR if info.is_crit else SPARK_COLOR
	sparks.amount = 26 if big else 16
	sparks.scale_amount_min = 0.12 if big else 0.1
	sparks.scale_amount_max = 0.55 if big else 0.42
	sparks.initial_velocity_max = 9.0 if big else 6.5
	sparks.restart()
	var flash: CPUParticles3D = _take(_flashes, "flash")
	# Del lado de afuera del golpe, para que no lo tape el cuerpo.
	flash.global_position = at + (away if away != Vector3.UP else Vector3.ZERO) * 0.45
	flash.color = sparks.color
	var flash_size: float = 1.7 if big else 1.2
	flash.scale_amount_min = flash_size
	flash.scale_amount_max = flash_size
	flash.restart()


func _on_enemy_died(enemy: Node3D) -> void:
	if not is_instance_valid(enemy):
		return
	var puff: CPUParticles3D = _take(_puffs, "puff")
	puff.global_position = enemy.global_position + Vector3.UP * 0.8
	puff.restart()
	var victim := enemy as Enemy
	var killer: Combatant = victim.last_hitter as Combatant if victim != null and is_instance_valid(victim.last_hitter) else null
	if killer != null and killer.effect_style() != null:
		attack_effects.death(killer.effect_style(), enemy, killer.effect_color())
	# Matar un élite tiene que sentirse (pulido, 2026-11-26): sacudida fuerte y un aro de sombra
	# que se abre (el sonido propio lo pone Sound).
	if enemy is Enemy and (enemy as Enemy).is_elite:
		Events.camera_shake_requested.emit(Balance.combat.shake_heavy * 0.7)
		var at := Vector3(enemy.global_position.x, 0.0, enemy.global_position.z)
		Fx.ring_burst(enemy.get_parent(), at, 3.2, Color(0.55, 0.3, 0.85), 0.45)


func _attacker_of(info: DamageInfo) -> Combatant:
	return info.attacker as Combatant if is_instance_valid(info.attacker) else null


func _on_dodged(who: Node3D) -> void:
	if not is_instance_valid(who):
		return
	var dust: CPUParticles3D = _take(_dusts, "dust")
	dust.global_position = who.global_position + Vector3.UP * 0.15
	dust.restart()


func _take(pool: Array[CPUParticles3D], key: String) -> CPUParticles3D:
	var index: int = _next[key]
	_next[key] = (index + 1) % pool.size()
	return pool[index]


func _base(amount: int, lifetime: float, color: Color, glow: float = 1.0, additive: bool = false) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.emitting = false
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = amount
	particles.lifetime = lifetime
	particles.local_coords = false
	particles.color = color
	particles.mesh = Fx.soft_particle_mesh(1.0, glow, additive)
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	particles.color_ramp = fade
	add_child(particles)
	return particles


func _make_sparks() -> CPUParticles3D:
	var sparks: CPUParticles3D = _base(16, 0.28, SPARK_COLOR, SPARK_GLOW, true)
	sparks.spread = 55.0
	sparks.initial_velocity_min = 3.0
	sparks.initial_velocity_max = 6.5
	sparks.gravity = Vector3(0, -14, 0)
	sparks.damping_min = 4.0
	sparks.damping_max = 8.0
	sparks.scale_amount_min = 0.1
	sparks.scale_amount_max = 0.42
	return sparks


## Destello del impacto: una sola luz redonda que se apaga enseguida.
func _make_flash() -> CPUParticles3D:
	var flash: CPUParticles3D = _base(1, 0.16, SPARK_COLOR, FLASH_GLOW, true)
	flash.gravity = Vector3.ZERO
	flash.initial_velocity_min = 0.0
	flash.initial_velocity_max = 0.0
	return flash


## Recibir daño: gotas rojas, más grandes y pesadas que las chispas, sin sumar luz (se quedan rojas).
func _make_hurt() -> CPUParticles3D:
	var drops: CPUParticles3D = _base(15, 0.28, HURT_COLOR, HURT_GLOW)
	drops.spread = 75.0
	drops.initial_velocity_min = 2.5
	drops.initial_velocity_max = 5.0
	drops.gravity = Vector3(0, -20, 0)
	drops.scale_amount_min = 0.25
	drops.scale_amount_max = 0.5
	return drops


func _make_puff() -> CPUParticles3D:
	var puff: CPUParticles3D = _base(20, 0.7, PUFF_COLOR, PUFF_GLOW)
	puff.direction = Vector3.UP
	puff.spread = 70.0
	puff.initial_velocity_min = 1.0
	puff.initial_velocity_max = 2.8
	puff.gravity = Vector3(0, 1.5, 0)
	puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	puff.emission_sphere_radius = 0.5
	puff.scale_amount_min = 0.6
	puff.scale_amount_max = 1.2
	_soften_on_ground(puff)
	return puff


func _make_dust() -> CPUParticles3D:
	var dust: CPUParticles3D = _base(16, 0.45, DUST_COLOR)
	dust.direction = Vector3.UP
	dust.spread = 85.0
	dust.initial_velocity_min = 0.8
	dust.initial_velocity_max = 2.2
	dust.gravity = Vector3(0, -1.0, 0)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = 0.4
	dust.scale_amount_min = 0.35
	dust.scale_amount_max = 0.7
	_soften_on_ground(dust)
	return dust


## Se desvanece donde toca el piso, para que no se vea el corte recto.
func _soften_on_ground(particles: CPUParticles3D) -> void:
	var material: StandardMaterial3D = (particles.mesh as QuadMesh).material
	material.proximity_fade_enabled = true
	material.proximity_fade_distance = 0.35
