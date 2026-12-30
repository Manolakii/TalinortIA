class_name SnapshotBuffer
extends RefCounted
## Guarda los últimos estados que mandó otra compu y dice cuáles dos mezclar ahora. Se muestra un
## pasado cercano (`delay`): así, aunque los paquetes lleguen salteados, el movimiento es parejo.
## El retraso se acomoda solo: con buena conexión es corto, y si llegan desparejos se estira.

const MIN_DELAY := 0.045
const MAX_DELAY := 0.25
const KEEP := 24

var delay: float = 0.08
## Cada cuánto manda el otro (segundos).
var interval: float = 1.0 / 30.0
var _times: Array[float] = []
var _states: Array = []
## Diferencia entre mi reloj y el del otro, con el viaje más rápido visto hace poco.
var _offset: float = INF
var _jitter: float = 0.0


func _init(send_interval: float) -> void:
	interval = send_interval
	delay = send_interval * 2.0


func is_empty() -> bool:
	return _states.is_empty()


func clear() -> void:
	_times.clear()
	_states.clear()


## `sent` es la hora del que lo mandó y `now` la mía, en segundos.
func push(sent: float, state: Variant, now: float) -> void:
	var travel: float = now - sent
	if _offset == INF or absf(travel - _offset) > 2.0:
		_offset = travel
		_jitter = 0.0
		clear()
	elif travel < _offset:
		_offset = travel
	else:
		# Si la conexión empeora de verdad, el reloj la sigue de a poco.
		_offset += (travel - _offset) * 0.01
	var late: float = maxf(travel - _offset, 0.0)
	_jitter = maxf(late, lerpf(_jitter, late, 0.03))
	delay = clampf(interval * 1.5 + _jitter * 1.1, MIN_DELAY, MAX_DELAY)
	if not _times.is_empty() and sent <= _times[-1]:
		return  # llegó tarde, desordenado
	_times.append(sent)
	_states.append(state)
	if _times.size() > KEEP:
		_times.pop_front()
		_states.pop_front()


## La hora del otro que se está mostrando.
func render_time(now: float) -> float:
	return now - _offset - delay if _offset != INF else -INF


## {from, to, t}: los dos estados a mezclar. Si faltan paquetes, `t` pasa de 1 un poquito (sigue de largo).
func sample(now: float) -> Dictionary:
	if _states.is_empty():
		return {}
	var at: float = render_time(now)
	var i: int = _times.size() - 1
	while i > 0 and _times[i] > at:
		i -= 1
	if i == _times.size() - 1:
		if i == 0:
			return {"from": _states[0], "to": _states[0], "t": 0.0}
		var gap: float = maxf(_times[i] - _times[i - 1], 0.001)
		return {"from": _states[i - 1], "to": _states[i], "t": 1.0 + clampf(at - _times[i], 0.0, 0.1) / gap}
	return {"from": _states[i], "to": _states[i + 1],
			"t": clampf((at - _times[i]) / maxf(_times[i + 1] - _times[i], 0.001), 0.0, 1.0)}


func latest() -> Variant:
	return _states[-1] if not _states.is_empty() else null
