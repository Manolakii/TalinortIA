class_name ItemEffects
extends Node
## Objetos de sala CON EFECTO (pedido del grupo, 2026-11-16, inspirados en Risk of Rain 2):
## sirven para cualquier personaje. Desde el 2026-11-20 tienen niveles (el nivel nuevo reemplaza
## al anterior). Los números de cada nivel están en data/items/generic_items.tres.
## Algunos efectos viven en otros lados: Osito de peluche y Pluma de pájaro → PlayerCharacter;
## Mira de Pipo y Anteojos de cerca → Enemy (damage_bonus_against); Munición de reserva → kits.
##
##   bleed        Cuchillo oxidado: chance de sangrado (3 golpecitos de `amount` del golpe).
##   sling        Honda del abuelo: chance de tirarle una piedra al más cercano (`amount` del golpe).
##   chain        Ukelele de cantina: chance de rayo que salta a `extra` enemigos (+1 por copia).
##   on_kill_blast Petardo de Birig Bamba: al matar, explosión de `amount` (radio `extra`).
##   on_kill_shield Huevo de Gronk: al matar, escudo de `amount` por `extra` s (hasta 50% de la vida).
##   first_hit    Mira de Pipo: +`amount` a enemigos con más del `extra`% de vida.
##   close_range  Anteojos de cerca: +`amount` a enemigos a menos de `extra` m.
##   block        Osito de peluche: chance de bloquear un golpe.
##   extra_dodge  Pluma de pájaro: +1 carga de esquiva; después de esquivar, el próximo golpe
##                común pega `extra`% más.
##   medkit       Botiquín de Champaka: 1,2 s después de recibir daño, cura `amount` (cada 33 s).
##   still_heal   Hongo enraizado: quieto 1 s y con pelea, cura `amount` de la vida por segundo.
##   ult_rush     Impulso Fadied: después de la definitiva, +`amount` de velocidad de ataque y
##                de movimiento por `extra` s.
##   extra_ability_charge Munición de reserva: +1 carga de la habilidad fuerte.
##   ability_flat Catalizador de alma: cada golpe de habilidad pega `amount` más (fijo).
##   on_kill_heal Galletas de reserva: matar cura `amount`.
##   coin_flip    Cara o cruz: cada golpe común pega `amount` más o menos (50 y 50).

const PROC_COLOR := Color(1.0, 0.92, 0.6)
const BLEED_COLOR := Color(0.75, 0.15, 0.15)

var player: PlayerCharacter
var _still_time: float = 0.0
var _last_position: Vector3
var _heal_tick: float = 0.0
## Botiquín: cuándo se puede volver a usar (pedido del grupo, 2026-12-03: cooldown de 33 s).
var _medkit_ready_at: float = 0.0
const MEDKIT_COOLDOWN := 33.0
## Impulso Fadied: hasta cuándo dura.
var _rush_until: float = 0.0
## Pluma de pájaro: el próximo golpe común pega más.
var _feather_ready: bool = false
var _was_dodging: bool = false


func setup(owner_player: PlayerCharacter) -> void:
	player = owner_player
	Events.hit_landed.connect(_on_hit_landed)
	Events.ultimate_used.connect(_on_ultimate_used)
	player.hit_taken.connect(_on_hit_taken)


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


## Impulso Fadied: velocidad extra (de ataque y de movimiento) que da ahora.
func rush_bonus() -> float:
	return _v(&"ult_rush") if stacks(&"ult_rush") > 0 and _now() < _rush_until else 0.0


func _on_ultimate_used(user: Node3D) -> void:
	if user == player and stacks(&"ult_rush") > 0:
		_rush_until = _now() + _x(&"ult_rush")


## Multiplicador de este golpe: Pluma de pájaro (después de esquivar) y Cara o cruz.
func damage_multiplier_for(info: DamageInfo) -> float:
	if info == null or info.kind != DamageInfo.Kind.BASIC or info.has_tag(&"tick"):
		return 1.0
	var mult: float = 1.0
	if _feather_ready:
		_feather_ready = false
		mult *= 1.0 + _x(&"extra_dodge") / 100.0
	if stacks(&"coin_flip") > 0:
		mult *= 1.0 + _v(&"coin_flip") * (1.0 if Combat.rng.randf() < 0.5 else -1.0)
	return mult


## Número de un objeto con efecto (`field`: chance, amount o extra).
static func item_for(effect: StringName) -> GenericItem:
	for item: GenericItem in Balance.generic_items.items:
		if item.effect == effect:
			return item
	return null


## Valor, chance y extra del objeto con ese efecto, al nivel que lo tiene el jugador
## (pedido del grupo, 2026-11-20: los niveles reemplazan, no se suman).
func _v(effect: StringName) -> float:
	var item: GenericItem = item_for(effect)
	return item.value_at(stacks(effect)) if item != null else 0.0


func _c(effect: StringName) -> float:
	var item: GenericItem = item_for(effect)
	return item.chance_at(stacks(effect)) if item != null else 0.0


func _x(effect: StringName) -> float:
	var item: GenericItem = item_for(effect)
	return item.extra_at(stacks(effect)) if item != null else 0.0


func stacks(effect: StringName) -> int:
	return player.item_stacks(effect) if player != null else 0


func _physics_process(delta: float) -> void:
	if player == null or player.health.is_dead or player.is_remote():
		return
	# Pluma de pájaro: al empezar una esquiva, el próximo golpe común pega más.
	var dodging: bool = player.is_dodging()
	if dodging and not _was_dodging and stacks(&"extra_dodge") > 0:
		_feather_ready = true
	_was_dodging = dodging
	# Hongo quietito: si no se mueve, se cura de a poco.
	var moved: float = Vector2(player.global_position.x - _last_position.x,
			player.global_position.z - _last_position.z).length()
	_last_position = player.global_position
	_still_time = 0.0 if moved > 0.02 else _still_time + delta
	# Solo con pelea (pedido del grupo: al terminar la sala te quedabas quieto y te curabas todo).
	var fungus: int = stacks(&"still_heal")
	var fighting: bool = not player.get_tree().get_nodes_in_group(&"enemies").is_empty()
	if fungus > 0 and fighting and _still_time >= 1.0 and player.health.current < player.health.max_health:
		_heal_tick -= delta
		if _heal_tick <= 0.0:
			_heal_tick = 0.5
			player.health.heal(player.health.max_health * _v(&"still_heal") * 0.5)


## Daño fijo que se suma a la base de cada golpe. Catalizador de alma: a cada golpe de una
## habilidad (no a los daños en el tiempo, ni a las torretas, ni a objetos y reliquias).
func flat_damage_bonus(kind: DamageInfo.Kind) -> float:
	if kind == DamageInfo.Kind.ABILITY and stacks(&"ability_flat") > 0:
		return _v(&"ability_flat")
	return 0.0


## Daño extra contra este enemigo (lo pide Enemy al recibir un golpe del jugador).
func damage_bonus_against(enemy: Combatant) -> float:
	var bonus: float = 1.0
	var sight: int = stacks(&"first_hit")
	if sight > 0 and enemy.health.ratio() > _x(&"first_hit") / 100.0:
		bonus += _v(&"first_hit")
	var glasses: int = stacks(&"close_range")
	if glasses > 0 and Vector2(enemy.global_position.x - player.global_position.x,
			enemy.global_position.z - player.global_position.z).length() <= _x(&"close_range"):
		bonus += _v(&"close_range")
	return bonus


func _on_hit_landed(info: DamageInfo, target: Node3D) -> void:
	if player == null or player.is_remote() or info.attacker != player or not is_instance_valid(target) or target == player:
		return
	var victim := target as Combatant
	if victim == null or victim.team == DamageInfo.Team.PLAYERS:
		return
	if info.has_tag(&"proc") or info.has_tag(&"tick") or info.has_tag(&"echo"):
		return
	if victim.health.is_dead:
		_on_kill(victim)
		return
	var base: float = maxf(info.final_amount, info.amount)
	var knife: int = stacks(&"bleed")
	if knife > 0 and Combat.roll(_c(&"bleed")):
		_bleed(victim, base * _v(&"bleed"))
	var sling: int = stacks(&"sling")
	if sling > 0 and Combat.roll(_c(&"sling")):
		_sling(victim, base * _v(&"sling"))
	var uke: int = stacks(&"chain")
	if uke > 0 and Combat.roll(_c(&"chain")):
		_chain(victim, base * _v(&"chain"), int(_x(&"chain")))


func _proc_hit(amount: float, origin: Vector3, effect: StringName) -> DamageInfo:
	var info: DamageInfo = player.kit.make_hit(amount, DamageInfo.Kind.PROC)
	var item: GenericItem = item_for(effect)
	info.source = StringName("objeto:%s" % (item.id if item != null else effect))
	info.is_crit = false
	info.is_melee = false
	info.hitstop = 0.0
	info.knockback = 0.0
	info.origin = origin
	info.tags.append(&"proc")
	return info


## Cuchillo oxidado: tres golpecitos de sangrado, uno por segundo.
func _bleed(victim: Combatant, per_tick: float) -> void:
	for i: int in 3:
		var timer: SceneTreeTimer = player.get_tree().create_timer(0.5 + i * 1.0, false)
		timer.timeout.connect(func() -> void:
			if not is_instance_valid(victim) or not victim.is_targetable() or not is_instance_valid(player):
				return
			var tick: DamageInfo = _proc_hit(per_tick, victim.global_position, &"bleed")
			tick.tags.append(&"tick")
			victim.receive_hit(tick)
			Fx.ring_burst(victim.get_parent(), victim.global_position, 0.6, BLEED_COLOR, 0.15))


## Honda del abuelo: una piedra que sale de vos hacia el enemigo más cercano.
func _sling(victim: Combatant, amount: float) -> void:
	var target: Hurtbox = CombatQuery.nearest(player.get_tree(), DamageInfo.Team.ENEMIES,
			player.global_position, 14.0)
	if target == null:
		return
	var from: Vector3 = player.global_position + Vector3.UP * 1.4
	var to: Vector3 = target.global_position + Vector3.UP * 1.0
	Fx.beam(player.get_parent(), from, (to - from).normalized(), from.distance_to(to), 0.08,
			Color(0.6, 0.55, 0.48), 0.12)
	target.take_hit(_proc_hit(amount, from, &"sling"))
	if victim == target.receiver:
		Events.floating_text_requested.emit(to + Vector3.UP, "¡Hondazo!", PROC_COLOR)


## Ukelele de cantina: un rayo que salta de enemigo en enemigo.
func _chain(first: Combatant, amount: float, jumps: int) -> void:
	var hit: Array[Node] = [first]
	var from: Vector3 = first.global_position + Vector3.UP
	for i: int in jumps:
		var next: Hurtbox = null
		var best: float = 8.0
		for hurtbox: Hurtbox in CombatQuery.targets(player.get_tree(), DamageInfo.Team.ENEMIES):
			if hit.has(hurtbox.receiver):
				continue
			var d: float = hurtbox.global_position.distance_to(from)
			if d < best:
				best = d
				next = hurtbox
		if next == null:
			break
		hit.append(next.receiver)
		var to: Vector3 = next.global_position + Vector3.UP
		Fx.beam(player.get_parent(), from, (to - from).normalized(), from.distance_to(to), 0.07,
				Color(0.75, 0.9, 1.0), 0.15)
		next.take_hit(_proc_hit(amount, from, &"chain"))
		from = to


func _on_kill(victim: Combatant) -> void:
	var at := Vector3(victim.global_position.x, 0.0, victim.global_position.z)
	# Petardo de Birig Bamba: explota el que matás.
	var firecracker: int = stacks(&"on_kill_blast")
	if firecracker > 0:
		var radius: float = _x(&"on_kill_blast")
		var blast: DamageInfo = _proc_hit(_v(&"on_kill_blast"), at, &"on_kill_blast")
		blast.knockback = 4.0
		Combat.deliver(blast, CombatQuery.in_circle(player.get_tree(), DamageInfo.Team.ENEMIES, at, radius))
		Fx.ring_burst(victim.get_parent(), at, radius, Color(1.0, 0.75, 0.35), 0.25)
		Sound.play("explosion", -9.0)
	# Huevo de Gronk: escudo que se va sumando (hasta la mitad de la vida).
	# Galletas de reserva: matar cura un poco.
	if stacks(&"on_kill_heal") > 0 and not player.health.is_dead:
		player.health.heal(_v(&"on_kill_heal"))
	var egg: int = stacks(&"on_kill_shield")
	if egg > 0 and not player.health.is_dead:
		var cap: float = player.health.max_health * 0.5
		# Dura poco (pedido del grupo: estaba muy fuerte); cada muerte lo renueva.
		player.health.add_shield(minf(player.health.shield + _v(&"on_kill_shield"), cap), _x(&"on_kill_shield"))


## Botiquín de Champaka: un rato después de recibir daño, cura un poco.
func _on_hit_taken(info: DamageInfo) -> void:
	_still_time = 0.0
	var kits: int = stacks(&"medkit")
	if kits <= 0 or info.final_amount <= 0.0 or _now() < _medkit_ready_at:
		return
	_medkit_ready_at = _now() + MEDKIT_COOLDOWN
	var heal: float = _v(&"medkit")
	var timer: SceneTreeTimer = player.get_tree().create_timer(_x(&"medkit"), false)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(player) and not player.health.is_dead:
			player.health.heal(heal))
