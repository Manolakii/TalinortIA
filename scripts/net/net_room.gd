class_name NetRoom
extends Node
## Las salas entre compus. Todas arman la misma sala, con la misma semilla. Lo que pasa después
## (abrir un cofre, romper una vasija, elegir una puerta, ganar un desafío) se avisa así:
##   - do(): alguien quiere usar algo que es de todos. Decide el anfitrión y lo hacen todas.
##   - order(): lo decide solo el anfitrión (terminó la oleada, se cayó la torre).
##   - share(): ya pasó en mi compu y las demás lo repiten (le pegué a una vasija).
## Sin online, do() y order() llaman a la función y listo, y share() no hace nada.
##
## Cada script dice en NET_METHODS qué se le puede pedir desde otra compu.

## Se está esperando a alguien (o ya no).
signal waiting_changed(waiting: bool)

## Las cosas de la sala se buscan por su clase y su lugar. NET_REACH, en su script, agranda esto.
const REACH := 0.5
## Lo máximo que se espera a que los demás terminen de armar la sala.
const LOAD_LIMIT := 40.0

## Número de sala: sube en cada una. Un mensaje de otra sala no se mezcla con esta.
var serial: int = 0
## La sala ya está armada en esta compu.
var built: bool = false
## Se está yendo de la sala.
var changing: bool = false
var is_waiting: bool = false

## Mensajes de una sala que acá todavía no está: [sala, función, datos].
var _early: Array = []
## Hasta qué sala terminó de armar cada jugador.
var _loaded: Dictionary[int, int] = {}
## Puntos de encuentro: quiénes llegaron a cada uno.
var _meetings: Dictionary[String, Array] = {}
var _meeting: int = 0
## Anfitrión: lo que se avisa al terminar de hacer lo que se está haciendo, en orden.
var _outbox: Array = []
var _depth: int = 0


func reset() -> void:
	serial = 0
	built = false
	changing = false
	_early.clear()
	_loaded.clear()
	_meetings.clear()
	_outbox.clear()
	_depth = 0
	_set_waiting(false)


# --- Cambiar de sala ---

## Empieza a irse de la sala (el fundido a negro).
func leave() -> void:
	changing = true
	built = false


## Se empieza a armar una sala nueva.
func enter() -> void:
	if not Net.online:
		return
	leave()
	Net.enemies.clear_room()
	Net.players.clear_pending()
	serial += 1
	_meeting = 0
	changing = false


## Ya está armada. El juego arranca cuando todos la tienen.
func ready_now() -> void:
	if not Net.online or built:
		return
	built = true
	Net.enemies.room_ready()
	var early: Array = _early
	_early = []
	for message: Array in early:
		_receive(message[0], message[1], message[2])
	_loaded[Net.my_index] = serial
	_say_loaded.rpc(serial)
	_wait_for_everyone()


@rpc("any_peer", "reliable")
func _say_loaded(room: int) -> void:
	var index: int = Net.index_of_peer(multiplayer.get_remote_sender_id())
	if index >= 0:
		_loaded[index] = room


func everyone_loaded() -> bool:
	for index: int in Net.members:
		if _loaded.get(index, 0) < serial:
			return false
	return true


func _wait_for_everyone() -> void:
	if everyone_loaded():
		return
	var room: int = serial
	var limit: float = Net.now() + LOAD_LIMIT
	get_tree().paused = true
	_set_waiting(true)
	while Net.online and serial == room and not everyone_loaded() and Net.now() < limit:
		await get_tree().process_frame
	_set_waiting(false)
	if serial == room or not Net.online:
		get_tree().paused = false


func _set_waiting(value: bool) -> void:
	if is_waiting != value:
		is_waiting = value
		waiting_changed.emit(value)


## Punto de encuentro: sigue recién cuando llegaron todos (por ejemplo, cuando todos eligieron su
## mejora). Las compus tienen que pasar por los mismos, en el mismo orden.
func meet() -> void:
	if not Net.online:
		return
	_meeting += 1
	var key: String = "%d:%d" % [serial, _meeting]
	_arrive(key, Net.my_index)
	_reached.rpc(key)
	while Net.online and not _everyone_at(key):
		_set_waiting(true)
		await get_tree().process_frame
	_set_waiting(false)


@rpc("any_peer", "reliable")
func _reached(key: String) -> void:
	var index: int = Net.index_of_peer(multiplayer.get_remote_sender_id())
	if index >= 0:
		_arrive(key, index)


func _arrive(key: String, index: int) -> void:
	if not _meetings.has(key):
		_meetings[key] = []
	if not _meetings[key].has(index):
		_meetings[key].append(index)


func _everyone_at(key: String) -> bool:
	for index: int in Net.members:
		if not _meetings[key].has(index):
			return false
	return true


func on_player_gone(index: int) -> void:
	_loaded.erase(index)


# --- Usar cosas de la sala ---

## Alguien usa algo que es de todos. El método puede devolver false si ya no se puede: ahí no se avisa.
func do(thing: Node, method: StringName, args: Array = []) -> void:
	if not Net.online:
		thing.callv(method, args)
	elif Net.is_host:
		_run_and_tell(thing, method, args)
	else:
		_ask.rpc_id(1, serial, _pack(thing, method, args))


## Lo decide el anfitrión solo. En las demás compus no hace nada: les llega el aviso.
func order(thing: Node, method: StringName, args: Array = []) -> void:
	if not Net.online:
		thing.callv(method, args)
	elif Net.is_host:
		_run_and_tell(thing, method, args)


## Ya pasó acá: que lo repitan las demás.
func share(thing: Node, method: StringName, args: Array = []) -> void:
	if Net.online:
		_send(_pack(thing, method, args))


## Le pegaron a una cosa de la sala. true = el golpe cuenta acá, y a las demás ya se les avisó.
func hit_counts(thing: Node, info: DamageInfo, method: StringName, args: Array = []) -> bool:
	if not Net.online:
		return true
	if not Net.decides(info.attacker):
		return false
	share(thing, method, args)
	return true


func _run_and_tell(thing: Node, method: StringName, args: Array) -> void:
	# Se guarda antes de hacerlo: después capaz que ya no existe o se movió.
	var message: Array = _pack(thing, method, args)
	_outbox.append(message)
	_depth += 1
	var result: Variant = thing.callv(method, args)
	_depth -= 1
	if result is bool and result == false:
		for i: int in _outbox.size():
			if is_same(_outbox[i], message):
				_outbox.remove_at(i)
				break
	_flush()


func _send(message: Array) -> void:
	_outbox.append(message)
	_flush()


func _flush() -> void:
	if _depth > 0:
		return
	var messages: Array = _outbox
	_outbox = []
	for message: Array in messages:
		_told.rpc(serial, message)


@rpc("any_peer", "call_remote", "reliable", Net.CH_EVENTS)
func _ask(room: int, message: Array) -> void:
	if Net.is_host:
		_receive(room, &"ask", message)


@rpc("any_peer", "call_remote", "reliable", Net.CH_EVENTS)
func _told(room: int, message: Array) -> void:
	_receive(room, &"told", message)


func _receive(room: int, kind: StringName, message: Array) -> void:
	if room > serial or (room == serial and not built and not changing):
		_early.append([room, kind, message])
		return
	if room < serial or changing:
		return
	var thing: Node = _find(message[0], message[1])
	if thing == null or not allowed(thing, message[2]):
		return
	var args: Array = NetPack.unpack_all(message[3])
	if args.has(NetPack.MISSING):
		return
	if kind == &"ask":
		_run_and_tell(thing, message[2], args)
	else:
		thing.callv(message[2], args)


static func allowed(thing: Node, method: StringName) -> bool:
	var script: Script = thing.get_script()
	return script != null and (script.get_script_constant_map().get("NET_METHODS", []) as Array).has(method)


# --- Encontrar la misma cosa en la otra compu ---

func _pack(thing: Node, method: StringName, args: Array) -> Array:
	var type: String = "" if thing == get_tree().current_scene else String((thing.get_script() as Script).get_global_name())
	var at: Vector3 = (thing as Node3D).global_position if thing is Node3D and thing.is_inside_tree() else Vector3.ZERO
	return [type, at, method, NetPack.pack_all(args)]


func _find(type: String, at: Vector3) -> Node:
	var scene: Node = get_tree().current_scene
	if type == "" or scene == null:
		return scene
	var found: Array[Node] = scene.find_children("*", type, true, false)
	found = found.filter(func(node: Node) -> bool: return not node.is_queued_for_deletion())
	if found.is_empty():
		return null
	var reach: float = (found[0].get_script() as Script).get_script_constant_map().get("NET_REACH", REACH)
	var best: Node = null
	for node: Node in found:
		var distance: float = (node as Node3D).global_position.distance_to(at) if node is Node3D else 0.0
		if distance <= reach:
			best = node
			reach = distance
	return best
