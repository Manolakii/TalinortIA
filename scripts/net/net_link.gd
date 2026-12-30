class_name NetLink
extends Node
## Todo lo de "cómo llegar" a la otra compu: el código para internet, abrir el puerto del router
## (UPnP), el saludo que abre el camino cuando no se puede (los dos lados se mandan paquetes a la
## vez) y encontrar partidas en la misma red.

const LAN_PORT := 24851
const LAN_TAG := "talinortia"
const LAN_FORGET := 4.0
const PUNCH_TIME := 40.0

## Cambió algo de lo que se muestra (código, estado, partidas de la red).
signal changed

## Código para pasarles a los demás ("" = todavía no hay).
var code: String = ""
## El router abrió el puerto solo: el código alcanza y nadie tiene que hacer nada más.
var port_open: bool = false
## Se sabe que por internet no va a andar directo (el proveedor comparte la IP o cambia los puertos).
var hard_network: bool = false
var searching_internet: bool = false
## Partidas encontradas en esta red: ip -> {port, players, version, seen}.
var lan_games: Dictionary = {}

var _stun: Stun
var _stun_done: Callable
var _keep_alive: Array = []
var _keep_timer: float = 0.0
var _upnp_thread: Thread
var _upnp: UPNP
var _mapped_port: int = 0
var _beacon: PacketPeerUDP
var _beacon_timer: float = 0.0
var _beacon_info: Callable
## Número al azar de esta partida: con varias placas de red, el mismo aviso llega desde varias IP.
var _beacon_id: int = 0
var _listener: PacketPeerUDP
## Direcciones a las que hay que saludar para que puedan entrar: [ip, puerto, tiempo que queda].
var _punching: Array = []
var _punch_timer: float = 0.0
## Quién manda los saludos (el ENet del anfitrión).
var enet: ENetConnection


func _process(delta: float) -> void:
	if _stun != null:
		_stun.poll(delta)
		if _stun.done:
			var finished: Stun = _stun
			_stun = null
			_stun_done.call(finished)
	if _upnp_thread != null and not _upnp_thread.is_alive():
		_on_upnp_finished(_upnp_thread.wait_to_finish())
		_upnp_thread = null
	_tick_punch(delta)
	_tick_beacon(delta)
	_tick_listener(delta)


## Pregunta la dirección pública saliendo por `local_port` (0 = cualquiera) y avisa con el Stun.
func ask_public_address(local_port: int, callback: Callable) -> void:
	_stun = Stun.new()
	_stun_done = callback
	_stun.start(local_port)


# --- Anfitrión: internet ---

func on_public_address(stun: Stun) -> void:
	if stun.ip == "":
		searching_internet = _upnp_thread != null
		changed.emit()
		return
	hard_network = stun.changes_port
	if not port_open:
		code = JoinCode.encode(stun.ip, stun.port)
	_keep_alive = [stun.server_ip, stun.server_port]
	changed.emit()


## Le pide al router que abra el puerto (tarda unos segundos: va en otro hilo).
func open_router_port(port: int) -> void:
	searching_internet = true
	_upnp = UPNP.new()
	_upnp_thread = Thread.new()
	_upnp_thread.start(_run_upnp.bind(_upnp, port))


static func _run_upnp(upnp: UPNP, port: int) -> Dictionary:
	if upnp.discover(2000, 2, "InternetGatewayDevice") != UPNP.UPNP_RESULT_SUCCESS:
		return {}
	var gateway: UPNPDevice = upnp.get_gateway()
	if gateway == null or not gateway.is_valid_gateway():
		return {}
	if upnp.add_port_mapping(port, port, "TalinortIA", "UDP", 0) != UPNP.UPNP_RESULT_SUCCESS:
		return {}
	return {"ip": upnp.query_external_address(), "port": port}


func _on_upnp_finished(result: Dictionary) -> void:
	searching_internet = false
	if not result.is_empty():
		_mapped_port = result["port"]
		if not JoinCode.is_private(result["ip"]):
			port_open = true
			hard_network = false
			code = JoinCode.encode(result["ip"], result["port"])
	changed.emit()


## Un amigo que no pudo entrar pasó SU código: se le mandan saludos para abrir el camino.
func punch(ip: String, port: int) -> void:
	_punching.append([ip, port, PUNCH_TIME])


func is_punching() -> bool:
	return not _punching.is_empty()


func _tick_punch(delta: float) -> void:
	if enet == null:
		return
	_keep_timer -= delta
	if _keep_timer <= 0.0 and not _keep_alive.is_empty():
		# Sin esto, el router se olvida del camino a los 30 segundos.
		_keep_timer = 8.0
		enet.socket_send(_keep_alive[0], _keep_alive[1], Stun.request())
	_punch_timer -= delta
	if _punch_timer > 0.0:
		return
	_punch_timer = 0.25
	for target: Array in _punching:
		enet.socket_send(target[0], target[1], "hola".to_utf8_buffer())
		target[2] -= 0.25
	_punching = _punching.filter(func(t: Array) -> bool: return t[2] > 0.0)


# --- Red local ---

## Avisa en la red de la casa que hay una partida. `info` devuelve {port, players, version, open}.
func start_beacon(info: Callable) -> void:
	_beacon_info = info
	_beacon_id = randi()
	_beacon = PacketPeerUDP.new()
	_beacon.set_broadcast_enabled(true)
	_beacon.bind(0)


func _tick_beacon(delta: float) -> void:
	if _beacon == null:
		return
	_beacon_timer -= delta
	if _beacon_timer > 0.0:
		return
	_beacon_timer = 1.0
	var info: Dictionary = _beacon_info.call()
	if not info.get("open", false):
		return
	info["tag"] = LAN_TAG
	info["id"] = _beacon_id
	var packet: PackedByteArray = JSON.stringify(info).to_utf8_buffer()
	for address: String in _broadcast_addresses():
		_beacon.set_dest_address(address, LAN_PORT)
		_beacon.put_packet(packet)


## Con varias placas de red (VPN, Radmin), el aviso general sale por una sola: se manda por cada una.
static func _broadcast_addresses() -> Array[String]:
	var result: Array[String] = ["255.255.255.255"]
	for ip: String in IP.get_local_addresses():
		var parts: PackedStringArray = ip.split(".")
		if parts.size() == 4 and parts[0] != "127" and not ip.begins_with("169.254"):
			result.append("%s.%s.%s.255" % [parts[0], parts[1], parts[2]])
	return result


func start_listening() -> void:
	lan_games.clear()
	_listener = PacketPeerUDP.new()
	if _listener.bind(LAN_PORT) != OK:
		_listener = null


func stop_listening() -> void:
	if _listener != null:
		_listener.close()
		_listener = null


func _tick_listener(delta: float) -> void:
	if _listener == null:
		return
	var before: int = lan_games.size()
	var news: bool = false
	while _listener.get_available_packet_count() > 0:
		var text: String = _listener.get_packet().get_string_from_utf8()
		var ip: String = _listener.get_packet_ip()
		var data: Variant = JSON.parse_string(text)
		if not data is Dictionary or data.get("tag") != LAN_TAG or not data.get("port") is float:
			continue
		var id: int = int(data["id"]) if data.get("id") is float else 0
		var repeated: bool = false
		for other: String in lan_games:
			repeated = repeated or (other != ip and id != 0 and lan_games[other].get("id", 0) == id)
		if repeated:
			continue
		news = news or not lan_games.has(ip) or lan_games[ip]["players"] != int(data.get("players", 1))
		lan_games[ip] = {"port": int(data["port"]), "players": int(data.get("players", 1)), "seen": 0.0, "id": id}
	for ip: String in lan_games.keys():
		lan_games[ip]["seen"] += delta
		if lan_games[ip]["seen"] > LAN_FORGET:
			lan_games.erase(ip)
	if news or lan_games.size() != before:
		changed.emit()


## La IP de esta compu en la red de la casa (para escribirla a mano si hace falta).
static func local_ip() -> String:
	for ip: String in IP.get_local_addresses():
		if ip.begins_with("192.168.") or ip.begins_with("10."):
			return ip
	return ""


func close() -> void:
	stop_listening()
	if _beacon != null:
		_beacon.close()
		_beacon = null
	if _upnp_thread != null:
		_upnp_thread.wait_to_finish()
		_upnp_thread = null
	if _mapped_port != 0:
		# Se deja el router como estaba (en otro hilo, para no frenar el juego).
		var upnp: UPNP = _upnp
		var port: int = _mapped_port
		WorkerThreadPool.add_task(func() -> void: upnp.delete_port_mapping(port, "UDP"))
		_mapped_port = 0
	_stun = null
	_keep_alive.clear()
	_punching.clear()
	enet = null
	code = ""
	port_open = false
	hard_network = false
	searching_internet = false


func _exit_tree() -> void:
	close()
