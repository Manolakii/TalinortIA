class_name RunLog
extends Node
## Registro de balance de cada partida (pedido del grupo, 2026-11-26: "que cuando digamos 'esto
## pega mucho' lo veamos con números"). Lo maneja RunState. Al terminar la partida guarda un
## archivo en user://registros/ (JSON) con, por jugador:
##   daño hecho por fuente (golpe común, habilidades, definitiva, compañero, cada objeto y cada
##   reliquia), daño recibido por enemigo, caídas (dónde y quién), oro ganado y gastado, y qué
##   eligió y dónde. Y por sala: cuánto duró, cuánto daño recibieron y cuántos cayeron.
## tools/resumen_registros.py junta varios registros y saca promedios.
## Corriendo los tests (GUT) nunca escribe archivos.

const FOLDER := "user://registros"
const BASIC := "Golpe común"
const ABILITIES := "Habilidades y esquiva"
const ULTIMATE := "Definitiva"
const COMPANION := "Compañero (Dúo)"

var active: bool = false
var save_enabled: bool = true
## Dónde quedó guardado el último registro ("" si todavía no se guardó ninguno).
var last_path: String = ""
## Lo que se va juntando (se guarda tal cual en el JSON).
var data: Dictionary = {}
var _room: Dictionary = {}
## La última sala que terminó (los premios se eligen después de terminarla).
var _last_room_title: String = "Birig Bamba"
var _room_start_ms: int = 0
## Último enemigo que le pegó a cada jugador (para saber quién lo tiró).
var _last_hitter: Dictionary = {}


func _ready() -> void:
	for arg: String in OS.get_cmdline_args():
		if arg.contains("gut_cmdln"):
			save_enabled = false
	Events.hit_landed.connect(_on_hit_landed)
	Events.player_downed.connect(_on_player_downed)


func begin(seed_value: int, difficulty: int) -> void:
	active = true
	_room = {}
	_last_room_title = "Birig Bamba"
	_last_hitter.clear()
	data = {
		"semilla": seed_value,
		"fecha": Time.get_datetime_string_from_system(false, true),
		"dificultad": difficulty,
		"jugadores": {},
		"salas": [],
		"resultado": "",
	}


## Un jugador (se crea la primera vez que hace algo).
func player_entry(index: int) -> Dictionary:
	var players: Dictionary = data.get("jugadores", {})
	var key: String = str(index)
	if not players.has(key):
		players[key] = {
			"personaje": _character_of(index),
			"danio_por_fuente": {},
			"recibido_por_enemigo": {},
			"caidas": [],
			"oro_ganado": 0,
			"oro_gastado": 0,
			"elecciones": [],
		}
		data["jugadores"] = players
	return players[key]


# --- Salas ---

func room_started(title: String) -> void:
	if not active:
		return
	room_finished("sin terminar")
	_room = {"sala": title, "segundos": 0.0, "danio_recibido": 0.0, "caidas": 0, "resultado": ""}
	_room_start_ms = Time.get_ticks_msec()


func room_finished(result: String) -> void:
	if not active or _room.is_empty():
		return
	_room["segundos"] = snappedf((Time.get_ticks_msec() - _room_start_ms) / 1000.0, 0.1)
	_room["resultado"] = result
	_last_room_title = _room["sala"]
	(data["salas"] as Array).append(_room)
	_room = {}


func room_title() -> String:
	return _room.get("sala", _last_room_title)


# --- Elecciones y oro ---

## `kind`: "objeto", "reliquia" o "mejora".
func picked(index: int, kind: String, id: StringName) -> void:
	if not active:
		return
	(player_entry(index)["elecciones"] as Array).append({"tipo": kind, "id": String(id), "donde": room_title()})


func gold(index: int, amount: int) -> void:
	if not active or amount == 0:
		return
	var entry: Dictionary = player_entry(index)
	if amount > 0:
		entry["oro_ganado"] = int(entry["oro_ganado"]) + amount
	else:
		entry["oro_gastado"] = int(entry["oro_gastado"]) - amount


# --- Golpes ---

## De qué fuente sale un golpe de un jugador.
static func source_of(info: DamageInfo) -> String:
	if info.source != &"":
		return String(info.source)
	if info.attacker is DuoCompanion:
		return COMPANION
	var player := info.attacker as PlayerCharacter
	if player != null and player.kit != null and player.kit.ult_active():
		return ULTIMATE
	if player != null and player.specials != null and player.specials.is_basic_hit():
		return BASIC
	return ABILITIES


func _on_hit_landed(info: DamageInfo, target: Node3D) -> void:
	# Los atajos de prueba ("matar a todos") no cuentan.
	if not active or not is_instance_valid(target) or info.final_amount <= 0.0 or info.amount >= 99999.0:
		return
	var hitter: int = RunState._slot_of(info.attacker)
	if hitter >= 0 and target is Enemy:
		var by_source: Dictionary = player_entry(hitter)["danio_por_fuente"]
		var source: String = source_of(info)
		by_source[source] = snappedf(float(by_source.get(source, 0.0)) + info.final_amount, 0.1)
		return
	var victim: int = RunState._slot_of(target)
	if victim >= 0 and info.attacker_team == DamageInfo.Team.ENEMIES:
		var enemy_name: String = _enemy_name(info)
		var taken: Dictionary = player_entry(victim)["recibido_por_enemigo"]
		taken[enemy_name] = snappedf(float(taken.get(enemy_name, 0.0)) + info.final_amount, 0.1)
		_last_hitter[victim] = enemy_name
		if not _room.is_empty():
			_room["danio_recibido"] = snappedf(float(_room["danio_recibido"]) + info.final_amount, 0.1)


func _on_player_downed(player: Node3D) -> void:
	var index: int = RunState._slot_of(player)
	if not active or index < 0:
		return
	(player_entry(index)["caidas"] as Array).append({"donde": room_title(),
			"quien": _last_hitter.get(index, "?")})
	if not _room.is_empty():
		_room["caidas"] = int(_room["caidas"]) + 1


# --- Guardar ---

## Cierra el registro y lo guarda. Devuelve la ruta del archivo ("" si no se guardó).
## `result`: "ganaron", "perdieron" o "abandonaron".
func finish(result: String) -> String:
	if not active:
		return ""
	room_finished(result if result != "ganaron" else "ganada")
	active = false
	data["resultado"] = result
	data["donde_termino"] = (data["salas"] as Array).back().get("sala", "") if not (data["salas"] as Array).is_empty() else ""
	var indexes: Array[int] = []
	for source: Dictionary in [RunState.stats, RunState.items, RunState.specials, RunState.upgrades]:
		for index: Variant in source:
			if not indexes.has(int(index)):
				indexes.append(int(index))
	for key: Variant in data["jugadores"]:
		if not indexes.has(int(key)):
			indexes.append(int(key))
	for index: int in indexes:
		var entry: Dictionary = player_entry(index)
		for key: StringName in RunState.STAT_KEYS:
			entry[String(key)] = RunState.get_stat(index, key)
		entry["objetos"] = RunState.get_items(index)
		entry["reliquias"] = RunState.get_specials(index)
		entry["mejoras"] = RunState.get_upgrades(index)
	if not save_enabled:
		return ""
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var stamp: String = String(data["fecha"]).replace(":", "-").replace(" ", "_")
	var path: String = "%s/partida_%s_%d.json" % [FOLDER, stamp, int(data["semilla"])]
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("No se pudo guardar el registro de la partida en %s" % path)
		return ""
	file.store_string(JSON.stringify(data, "\t"))
	last_path = path
	return path


func _enemy_name(info: DamageInfo) -> String:
	if is_instance_valid(info.attacker) and info.attacker is Enemy:
		return String((info.attacker as Enemy).enemy_id)
	if info.source != &"":
		return String(info.source)
	if is_instance_valid(info.attacker):
		return String(info.attacker.name)
	return "trampa o zona"


## El personaje de ese jugador (del que está en la sala o, si no, de su lugar en el grupo).
func _character_of(index: int) -> String:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerCharacter
		if player != null and player.slot != null and player.slot.index == index and player.data != null:
			return String(player.data.id)
	for slot: PlayerSlot in PlayerManager.active_slots():
		if slot.index == index and slot.character != null:
			return String(slot.character.id)
	return ""
