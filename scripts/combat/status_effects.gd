class_name StatusEffects
extends Node
## Estados con duración: aturdido, ciego, asustado, agotado, ralentizado...

const STUN: StringName = &"stun"
const BLIND: StringName = &"blind"
const FEAR: StringName = &"fear"
const EXHAUSTED: StringName = &"exhausted"
const SLOW: StringName = &"slow"
## Más rápido (rastro del Croco). El multiplicador está en CombatConfig.
const HASTE: StringName = &"haste"
## Acelerado por el Chamán de la Sombra.
const SHADOW_HASTE: StringName = &"shadow_haste"
## Golpe Guía del Maestro: recibe más daño de Stewie y los aliados.
const MARKED: StringName = &"marked"
## Dentro de la Niebla de los Valles: sus ataques fallan más.
const FOGGED: StringName = &"fogged"
## Oculto en la nube de la Garrocha de Niebla: los enemigos no lo ven.
const HIDDEN: StringName = &"hidden"
## Bombito de Birig Bamba: +15% de velocidad.
const BOMBITO: StringName = &"bombito"
## Botas de cazarrecompensas: más velocidad después de esquivar.
const MAILMAN: StringName = &"mailman"
## Esporas de la Floración: el enemigo se confunde y les pega a los suyos (ya no lo usa la
## Floración desde el rework de 2026-12-03).
const CONFUSED: StringName = &"confused"
## Riel potenciador (mejora del Croco): el aliado pega 20% más.
const RAIL_BOOST: StringName = &"rail_boost"
## Recibe más daño (Bala reforzada del Croco, Sombra debilitante de Agucci). El cuánto lo guarda Enemy.
const VULNERABLE: StringName = &"vulnerable"
## Enraizado por la Floración de Champaka: lento, pega menos y ataca más lento.
const ROOTED: StringName = &"rooted"
## Encendido por el rezo del Chamán: corre y ataca mucho más seguido (más que SHADOW_HASTE).
const FRENZY: StringName = &"frenzy"

## Orden fijo para mandarlos por la red (online): agregar los nuevos al final.
const ORDER: Array[StringName] = [STUN, BLIND, FEAR, EXHAUSTED, SLOW, HASTE, SHADOW_HASTE, MARKED,
		FOGGED, HIDDEN, BOMBITO, MAILMAN, CONFUSED, RAIL_BOOST, VULNERABLE, ROOTED, FRENZY]

signal effect_started(effect: StringName)
signal effect_ended(effect: StringName)

var _timers: Dictionary[StringName, float] = {}
## Los que se pusieron recién acá (en una copia) y todavía no volvieron confirmados.
var _predicted: Dictionary[StringName, float] = {}
const PREDICT_TIME := 0.5
## Efectos que no le entran (el Gronk Gigante no se deja aturdir por los jugadores).
## `forced` los aplica igual (el boss se aturde solo contra una columna).
var immune: Array[StringName] = []
## Copia de alguien de otra compu (online): sus estados llegan de allá, acá no se pone ninguno.
var puppet: bool = false


## Aplica un efecto. Si ya estaba, se queda con la duración más larga.
func apply(effect: StringName, duration: float, forced: bool = false) -> void:
	if duration <= 0.0 or puppet:
		return
	if not forced and immune.has(effect):
		return
	var was_active: bool = has(effect)
	_timers[effect] = maxf(_timers.get(effect, 0.0), duration)
	if not was_active:
		effect_started.emit(effect)


func has(effect: StringName) -> bool:
	return _timers.get(effect, 0.0) > 0.0


func remaining(effect: StringName) -> float:
	return _timers.get(effect, 0.0)


func clear(effect: StringName) -> void:
	if _timers.erase(effect):
		effect_ended.emit(effect)


func clear_all() -> void:
	for effect: StringName in _timers.keys():
		clear(effect)


## En una copia: se ve ya, mientras el anfitrión lo confirma.
func predict(effect: StringName, duration: float) -> void:
	if duration <= 0.0 or immune.has(effect):
		return
	var was_active: bool = has(effect)
	_predicted[effect] = PREDICT_TIME
	_timers[effect] = maxf(_timers.get(effect, 0.0), duration)
	if not was_active:
		effect_started.emit(effect)


func to_mask() -> int:
	var mask: int = 0
	for i: int in ORDER.size():
		if has(ORDER[i]):
			mask |= 1 << i
	return mask


## Deja los estados como los tiene el original (menos los que se pusieron recién acá).
func sync_mask(mask: int) -> void:
	for i: int in ORDER.size():
		var effect: StringName = ORDER[i]
		if mask & (1 << i):
			var fresh: bool = not has(effect)
			# Se renueva con cada paquete; si dejan de llegar, se va solo.
			_timers[effect] = maxf(_timers.get(effect, 0.0), 0.4)
			if fresh:
				effect_started.emit(effect)
		elif has(effect) and not _predicted.has(effect):
			clear(effect)


## Lo llama el dueño en su _physics_process (así respeta el hitstop).
func tick(delta: float) -> void:
	for effect: StringName in _predicted.keys():
		_predicted[effect] -= delta
		if _predicted[effect] <= 0.0:
			_predicted.erase(effect)
	for effect: StringName in _timers.keys():
		_timers[effect] -= delta
		if _timers[effect] <= 0.0:
			_timers.erase(effect)
			effect_ended.emit(effect)
