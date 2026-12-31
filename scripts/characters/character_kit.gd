class_name CharacterKit
extends Node
## Base de los kits de personaje. Decide qué hace cada botón; el PlayerCharacter
## se encarga del movimiento, la esquiva y los estados.
##
## Este kit base solo esquiva (lo usan los personajes que todavía no tienen kit).

var player: PlayerCharacter
var data: CharacterData
var dodge_cooldown: AbilityCooldown
## Barra de definitiva, de 0 a 100.
var ult_charge: float = 0.0
## True cuando el golpe común ya conectó y solo queda su recuperación:
## ahí una habilidad o la definitiva lo pueden cortar (feel).
var basic_recovery: bool = false

var _scheduled: Array[Dictionary] = []
## Los golpes comunes ya no congelan al que pega (la micro pausa quedó para los fuertes, 2026-12-29),
## pero esos instantes frenaban el combo y los cooldowns. Se siguen descontando acá, sin que se note,
## para que todos peguen al mismo ritmo que antes.
var _rhythm_pause: float = 0.0


func setup(owner_player: PlayerCharacter) -> void:
	player = owner_player
	data = owner_player.data
	dodge_cooldown = AbilityCooldown.new(data.dodge_recharge, data.dodge_charges)
	_setup()


## Cooldowns, barras y acciones programadas. Lo llama el jugador si no está congelado.
func tick(delta: float) -> void:
	var pause: float = minf(_rhythm_pause, delta)
	_rhythm_pause -= pause
	_tick_scheduled(delta)
	dodge_cooldown.tick(delta - pause)
	_tick(delta - pause)


## Lee los botones (con buffer) y dispara acciones.
func handle_input() -> void:
	if player.has_buffered(PlayerInput.Action.DODGE) and can_dodge():
		player.consume_buffered(PlayerInput.Action.DODGE)
		act(&"do_dodge")
	_handle_ultimate()
	_handle_input()


## Definitiva con la barra llena. El dúo Maestro y Stewie lo sobreescribe (Cambio y Relevo).
func _handle_ultimate() -> void:
	var wants_ult: bool = player.has_buffered(PlayerInput.Action.ULTIMATE)
	if wants_ult and ult_charge >= 100.0 and can_start_skill():
		player.consume_buffered(PlayerInput.Action.ULTIMATE)
		act(&"use_ultimate")


## Usa la definitiva. Devuelve false si no se pudo.
func use_ultimate() -> bool:
	player.end_action()
	if not _use_ultimate():
		return false
	ult_charge = 0.0
	Events.ultimate_used.emit(player)
	return true


# --- Online: repetir en las otras compus lo que hace mi personaje ---

## Acciones que se repiten en las otras compus (cada kit suma las suyas en _net_actions).
const BASE_ACTIONS: Array[StringName] = [&"do_dodge", &"use_ultimate", &"skill"]

var _acting: bool = false


## Hace una acción del kit y, si se juega online, avisa para que la copia haga lo mismo en las otras
## compus, con la misma tirada de azar. Todo lo que el jugador "hace" (atacar, tirar una habilidad,
## transformarse) tiene que pasar por acá. Si la acción devuelve false, no pasó nada y no se manda.
func act(method: StringName, args: Array = []) -> Variant:
	if not Net.online or _acting:
		return callv(method, args)
	# La copia no decide: espera a que le llegue.
	if player.is_remote():
		return false
	assert(is_net_action(method), "Falta agregar %s a _net_actions()" % method)
	var aim: Vector3 = player.aim_direction
	var point: Vector3 = player.aim_point
	var at: Vector3 = player.global_position
	var packed: Array = args.duplicate()
	var seed_value: int = randi()
	var result: Variant = _act_with_seed(method, args, seed_value)
	if not (result is bool and result == false):
		Net.players.send_act(player, method, packed, seed_value, aim, point, at)
	return result


## Lo hizo el original en su compu: lo repite la copia.
func repeat_act(method: StringName, args: Array, seed_value: int) -> void:
	if is_net_action(method):
		_act_with_seed(method, args, seed_value)


func _act_with_seed(method: StringName, args: Array, seed_value: int) -> Variant:
	_acting = true
	seed(seed_value)
	Combat.rng.seed = seed_value
	var result: Variant = callv(method, args)
	randomize()
	Combat.rng.randomize()
	_acting = false
	return result


## Corta lo que estaba haciendo y arranca una habilidad.
func skill(method: StringName, args: Array = []) -> void:
	if not _net_actions().has(method):
		return
	_start_skill()
	callv(method, args)


func _start_skill() -> void:
	player.end_action()


## Algo que ya decidió mi compu (dónde brota un hongo, que se rompió la torreta): lo hace y lo avisa
## siempre, aunque pase en el medio de otra acción. Las copias esperan el aviso.
func announce(method: StringName, args: Array = []) -> Variant:
	if player.is_remote():
		return null
	if Net.online:
		assert(is_net_action(method), "Falta agregar %s a _net_actions()" % method)
		Net.players.send_act(player, method, args, randi(), player.aim_direction, player.aim_point,
				player.global_position)
	return callv(method, args)


## Desde cuándo la copia no coincide con el original en algo (Furia, Posesión).
var _differs_since: float = -1.0


## Copias: ¿hay que cambiar de forma para quedar igual que el original? Espera un instante, porque la
## acción que lo transforma y su estado llegan por caminos distintos.
func _must_follow(mine: bool, theirs: bool) -> bool:
	if mine == theirs:
		_differs_since = -1.0
		return false
	if _differs_since < 0.0:
		_differs_since = Net.now()
	if Net.now() - _differs_since < 0.2:
		return false
	_differs_since = -1.0
	return true


## Sacude la cámara, pero solo por lo que hace el personaje de esta compu.
func shake_camera(amount: float) -> void:
	if is_real():
		Events.camera_shake_requested.emit(amount)


func is_net_action(method: StringName) -> bool:
	return BASE_ACTIONS.has(method) or _net_actions().has(method)


func _net_actions() -> Array[StringName]:
	return []


## Barras y estados propios del kit (Furia, Hambre, almas...) para que se vean bien en las otras compus.
func net_gauges() -> PackedFloat32Array:
	return PackedFloat32Array()


func set_net_gauges(_values: PackedFloat32Array) -> void:
	pass


## Lo que hace este personaje se decide en esta compu (no es la copia de otro).
func is_real() -> bool:
	return not player.is_remote()


## Puede empezar una habilidad: está libre o en la recuperación de un golpe común.
func can_start_skill() -> bool:
	if player.can_act():
		return true
	return player.is_in_action() and basic_recovery and not player.is_dodging()


func can_dodge() -> bool:
	return dodge_cooldown.is_ready() and not player.is_dodging()


## Esquiva genérica: cancela lo que esté haciendo.
func do_dodge() -> void:
	dodge_cooldown.use()
	cancel_scheduled()
	player.start_dodge(dodge_direction(), data.dodge_distance, data.dodge_duration)


## Hacia donde camina; si está quieto, hacia donde apunta.
func dodge_direction() -> Vector3:
	var move: Vector2 = player.get_move_input()
	if move != Vector2.ZERO:
		return Vector3(move.x, 0.0, move.y).normalized()
	return player.aim_direction


## ¿La definitiva está en uso? Cada kit lo dice (el rayo del Croco, la Noche del Agucci...).
func ult_active() -> bool:
	return false


func add_ult(points: float) -> void:
	# Mientras la definitiva está en uso no se carga la próxima (reportado por el grupo: el
	# rayo del Croco cargaba su propia definitiva).
	if ult_active() or player.is_remote():
		return
	var before: float = ult_charge
	ult_charge = clampf(ult_charge + points * player.modifiers.ult_charge_multiplier(), 0.0, 100.0)
	if before < 100.0 and ult_charge >= 100.0:
		Hints.show("definitiva")


## Delta para los cooldowns de habilidades (el Reloj Uwey los acorta).
func cd_delta(delta: float) -> float:
	return delta / (1.0 - player.modifiers.cooldown_reduction())


## Velocidad de ataque (Guantes de Gronk): los tiempos del golpe común se dividen por esto.
func attack_speed() -> float:
	var rush: float = player.item_effects.rush_bonus() if player.item_effects != null else 0.0
	return player.modifiers.attack_speed_multiplier() * (1.0 + rush)


## Cooldowns de la habilidad fuerte (Munición de reserva les suma una carga).
func strong_cooldowns() -> Array[AbilityCooldown]:
	return []


## Vida base del cuerpo actual (el dúo la cambia según el cuerpo).
func base_max_health() -> float:
	return data.max_health


## Las mejoras de personaje que suman estadísticas las agregan acá (cada kit las define).
func apply_upgrade_stats(_mods: StatModifiers) -> void:
	pass


func has_upgrade(upgrade_id: StringName) -> bool:
	return RunState.has_upgrade(player.slot.index, upgrade_id)


## Nivel de una mejora (0 = no la tiene).
func upgrade_level(upgrade_id: StringName) -> int:
	return RunState.get_upgrades(player.slot.index).count(upgrade_id)


## Valor de la mejora a su nivel (o `fallback` si no la tiene).
func upgrade_value(upgrade_id: StringName, fallback: float = 0.0) -> float:
	var level: int = upgrade_level(upgrade_id)
	if level <= 0:
		return fallback
	var upgrade: CharacterUpgrade = Balance.upgrades.get_upgrade(upgrade_id)
	return upgrade.value_at(level) if upgrade != null and not upgrade.levels.is_empty() else fallback


## Llamado cuando un golpe de este jugador conectó.
func on_damage_dealt(info: DamageInfo, _target: Node3D) -> void:
	add_ult(info.final_amount * data.ult_per_damage_dealt)
	_on_damage_dealt(info, _target)


## Llamado cuando este jugador recibió un golpe.
func on_damage_taken(info: DamageInfo) -> void:
	add_ult(info.final_amount * data.ult_per_damage_taken)
	_on_damage_taken(info)


# --- Programar acciones (respetan el hitstop y se cancelan con la esquiva) ---

func schedule(delay: float, callback: Callable) -> void:
	_scheduled.append({"time": delay, "callback": callback})


func cancel_scheduled() -> void:
	_scheduled.clear()


func _tick_scheduled(delta: float) -> void:
	if _scheduled.is_empty():
		return
	var due: Array[Callable] = []
	for i: int in range(_scheduled.size() - 1, -1, -1):
		_scheduled[i]["time"] -= delta
		if _scheduled[i]["time"] <= 0.0:
			due.append(_scheduled[i]["callback"])
			_scheduled.remove_at(i)
	due.reverse()
	for callback: Callable in due:
		if callback.is_valid() and _bound_objects_alive(callback):
			callback.call()


## Si algo programado usa un enemigo (o un nodo) que ya se borró, no se ejecuta.
## Por ejemplo, el veneno del kunai cuando el enemigo ya murió y desapareció.
static func _bound_objects_alive(callback: Callable) -> bool:
	for argument: Variant in callback.get_bound_arguments():
		if typeof(argument) == TYPE_OBJECT and not is_instance_valid(argument):
			return false
	return true


# --- Para sobreescribir en cada kit ---

func _setup() -> void:
	pass


func _tick(_delta: float) -> void:
	pass


func _handle_input() -> void:
	pass


## Devuelve true si la definitiva se usó (y hay que vaciar la barra).
func _use_ultimate() -> bool:
	return false


func _on_damage_dealt(_info: DamageInfo, _target: Node3D) -> void:
	pass


func _on_damage_taken(_info: DamageInfo) -> void:
	pass


## Si el jugador cae, el kit puede evitarlo (el dúo pasa el control al otro cuerpo).
## Devuelve true si lo resolvió.
func handle_owner_death(_info: DamageInfo) -> bool:
	return false


## El dueño cayó (o murió): cortar todo lo que esté cargando o en curso, para que no se
## pueda soltar una habilidad desde el piso (bug, 2026-11-26).
func on_owner_down() -> void:
	pass


## Texto si el golpe se esquiva por algo propio del kit; "" si no.
func try_avoid(_info: DamageInfo) -> String:
	return ""


func on_blocked_by_invulnerability(_info: DamageInfo) -> void:
	pass


## Cargas de esquiva sin mejoras (la primera vez que se arman las estadísticas).
var base_dodge_charges: int = -1


## Nivel de una mejora de Héroe comprada con McoinIA (GDD).
func hero(id: StringName) -> int:
	return MetaProgress.level_for(player.slot, id)


## Para que el kit cambie el daño que recibe su personaje (Champaka, punto ciego de Pipo).
func modify_incoming(_info: DamageInfo) -> void:
	pass


## Los cooldowns de la habilidad fuerte (para el Núcleo Uwey).
func ability_cooldowns() -> Array[AbilityCooldown]:
	return []


## Multiplicador para que los enemigos lo elijan (menos de 1 = atrae más).
func target_priority() -> float:
	return 1.0


func move_speed_multiplier() -> float:
	return 1.0


## Multiplicador de daño propio del kit (Hambre de Agucci, Vínculo del dúo...).
func outgoing_multiplier() -> float:
	return 1.0


## Arma un golpe de este jugador: crítico de sus datos, multiplicador del kit y hitstop liviano.
## `kind` dice qué es (pedido del grupo, 2026-12-03): solo el golpe común puede ser crítico (las
## habilidades, únicamente con la reliquia Mira encantada) y cada tipo suma su daño fijo extra
## (Catalizador de alma en habilidades; KingSlayer y Tótem cerámico en el golpe común).
## `source` es quien pega (por defecto el jugador).
func make_hit(base_damage: float, kind: DamageInfo.Kind = DamageInfo.Kind.ABILITY,
		source: Node3D = null) -> DamageInfo:
	var flat: float = player.flat_damage_bonus(kind) if base_damage > 0.0 else 0.0
	var info: DamageInfo = Combat.make_hit(source if source != null else player,
			DamageInfo.Team.PLAYERS, (base_damage + flat) * outgoing_multiplier(),
			player.crit_chance_for(kind), player.crit_multiplier())
	info.kind = kind
	info.hitstop = Balance.combat.hitstop_light
	if info.is_crit:
		info.hitstop += Balance.combat.hitstop_crit_bonus
	return info


## Golpe de daño en el tiempo (zonas, quemaduras, venenos, el Riel): cuenta como habilidad para los
## bonus en porcentaje, pero no suma daño fijo por golpe ni hace crítico.
func make_tick(amount: float, kind: DamageInfo.Kind = DamageInfo.Kind.ABILITY) -> DamageInfo:
	var info: DamageInfo = Combat.make_hit(player, DamageInfo.Team.PLAYERS,
			amount * outgoing_multiplier(), 0.0, 1.0)
	info.kind = kind
	info.hitstop = 0.0
	info.tags.append(&"tick")
	return info


# --- Golpes: ritmo y efectos ---

## Entrega un golpe y hace sentir que conectó. Devuelve a cuántos les pegó.
## `shake`: sacudida si es fuerte (0 si el golpe ya trae la suya en info.shake).
func land_hit(info: DamageInfo, targets: Array[Hurtbox], shake: float = 0.0) -> int:
	var landed: int = Combat.deliver(info, targets)
	if landed > 0:
		feel_hit(info.is_strong(), info.hitstop, shake)
	return landed


## La micro pausa y la sacudida son solo de los golpes fuertes. En los comunes no se congela, pero
## esos instantes se descuentan igual.
func feel_hit(strong: bool, pause: float, shake: float = 0.0) -> void:
	if strong:
		player.freeze(pause)
		if shake > 0.0:
			shake_camera(shake)
		return
	# Congelarse dura cuadros enteros: se redondea igual, para que el combo no quede más rápido.
	var ticks: int = Engine.physics_ticks_per_second
	pause = ceilf(pause * ticks) / ticks
	var extra: float = pause - _rhythm_pause
	if extra > 0.0:
		_rhythm_pause = pause
		player.extend_action(extra)


## Atajos de AttackEffects con el estilo de este personaje.
func strike_fx(direction: Vector3, reach: float, angle_deg: float, color: Color, strong: bool = false) -> void:
	AttackEffects.strike(player, data.effect_style, player.global_position, direction, reach, angle_deg, color, strong)


func burst_fx(at: Vector3, radius: float, color: Color, strong: bool = false) -> void:
	AttackEffects.burst(player, data.effect_style, at, radius, color, strong)


func beam_fx(from: Vector3, direction: Vector3, length: float, width: float, color: Color, strong: bool = false) -> void:
	AttackEffects.beam(player, data.effect_style, from, direction, length, width, color, strong)


func trail_fx(color: Color, width: float, seconds: float) -> void:
	AttackEffects.dash_trail(player, data.effect_style, color, width, seconds)


## Texto flotante sobre el personaje.
func say(text: String, color: Color = Color.WHITE, size: float = 1.0, height: float = 2.5) -> void:
	var damage_numbers: Node = player.get_tree().get_first_node_in_group(&"damage_numbers")
	if damage_numbers != null:
		damage_numbers.show_text(player.global_position + Vector3.UP * height, text, color, size, player)


# --- HUD ---

## Barra propia del personaje (segundo renglón del panel). Vacío = no tiene.
## Claves: "label" (String), "value" (0 a 1), "color" (Color), "pulse" (bool).
func hud_bar() -> Dictionary:
	return {}


## Chips (por ejemplo, los modos del arma del Croco) y cuál está activo.
func hud_chips() -> Array[String]:
	return []


func hud_chip_active() -> int:
	return -1


## Habilidades para el panel: [{"name", "ratio" (0 = lista, 1 = recién usada), "text"}].
func hud_abilities() -> Array[Dictionary]:
	return [cooldown_slot("Esquiva", dodge_cooldown), ult_slot("Definitiva")]


## Ayudas para armar los huecos del panel.
static func cooldown_slot(slot_name: String, cd: AbilityCooldown) -> Dictionary:
	var ratio: float = 0.0
	var text: String = ""
	if cd.charges <= 0:
		ratio = clampf(cd.time_until_ready() / maxf(cd.recharge_time, 0.01), 0.0, 1.0)
		text = "%d" % ceili(cd.time_until_ready())
	elif cd.max_charges > 1:
		text = "%d" % cd.charges
	return {"name": slot_name, "ratio": ratio, "text": text}


func ult_slot(slot_name: String) -> Dictionary:
	return {"name": slot_name, "ratio": 1.0 - ult_charge / 100.0,
			"text": "¡Lista!" if ult_charge >= 100.0 else "%d%%" % roundi(ult_charge)}


## Líneas para el HUD de prueba.
func debug_lines() -> Array[String]:
	return ["Definitiva %d%%" % roundi(ult_charge), "Esquiva %d/%d" % [dodge_cooldown.charges, dodge_cooldown.max_charges]]
