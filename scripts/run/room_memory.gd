class_name RoomMemory
extends RefCounted
## Las últimas salas de pelea que se vieron en cada escenario (variedad, 2026-12-30): en la partida
## siguiente salen menos. Se guarda en la compu (user://salas.cfg), así sirve también después de
## cerrar el juego. Las partidas con una semilla elegida no la usan ni la tocan: tienen que salir
## siempre iguales.
## Corriendo los tests (GUT) nunca se toca el archivo.

const PATH := "user://salas.cfg"

static var save_enabled: bool = true
static var _loaded: bool = false
## Clave del escenario ("0-1") -> rutas de las salas, de la más vieja a la más nueva.
static var _seen: Dictionary = {}


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	for arg: String in OS.get_cmdline_args():
		if arg.contains("gut_cmdln"):
			save_enabled = false
	if not save_enabled:
		return
	var config := ConfigFile.new()
	if config.load(PATH) == OK:
		_seen = config.get_value("salas", "vistas", {})


static func key(stage: int, scenario: int) -> String:
	return "%d-%d" % [stage, scenario]


## Copia de todo lo recordado (la partida usa la de cuando empezó).
static func snapshot() -> Dictionary:
	_ensure()
	return _seen.duplicate(true)


## Anota una sala. Quedan las últimas `limit` de ese escenario.
static func remember(stage: int, scenario: int, path: String, limit: int) -> void:
	_ensure()
	var rooms: Array = _seen.get(key(stage, scenario), [])
	rooms.erase(path)
	rooms.append(path)
	while rooms.size() > maxi(limit, 0):
		rooms.pop_front()
	_seen[key(stage, scenario)] = rooms
	if not save_enabled:
		return
	var config := ConfigFile.new()
	config.set_value("salas", "vistas", _seen)
	config.save(PATH)


static func reset_for_tests() -> void:
	_loaded = true
	save_enabled = false
	_seen = {}
