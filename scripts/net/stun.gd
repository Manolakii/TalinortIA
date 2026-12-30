class_name Stun
extends RefCounted
## Pregunta "¿con qué dirección salgo a internet?" a un servidor STUN público (lo mismo que hacen
## las videollamadas). Manda un número al azar y nada más: ningún dato del jugador.
## Se le pregunta a dos: si contestan puertos distintos, el router cambia de puerto con cada
## destino y no se va a poder conectar directo.

const SERVERS: Array = [["stun.l.google.com", 19302], ["stun.cloudflare.com", 3478]]
const MAGIC := 0x2112A442
const TIMEOUT := 2.0

var done: bool = false
var ip: String = ""
var port: int = 0
## El router usa un puerto distinto para cada destino.
var changes_port: bool = false
## Adónde contestaron (para mantener abierto el camino).
var server_ip: String = ""
var server_port: int = 0

## Puerto de esta compu por donde salió la pregunta.
var used_port: int = 0

var _socket := PacketPeerUDP.new()
var _lookups: Array[int] = []
var _addresses: Array[String] = ["", ""]
var _answers: Array[Dictionary] = [{}, {}]
var _next_send: float = 0.0
var _elapsed: float = 0.0


func start(local_port: int) -> bool:
	if _socket.bind(local_port, "0.0.0.0") != OK:
		done = true
		return false
	used_port = _socket.get_local_port()
	for server: Array in SERVERS:
		_lookups.append(IP.resolve_hostname_queue_item(server[0], IP.TYPE_IPV4))
	return true


func poll(delta: float) -> void:
	if done:
		return
	_elapsed += delta
	_next_send -= delta
	for i: int in SERVERS.size():
		if _addresses[i] == "" and _lookups[i] >= 0 \
				and IP.get_resolve_item_status(_lookups[i]) == IP.RESOLVER_STATUS_DONE:
			_addresses[i] = IP.get_resolve_item_address(_lookups[i])
			IP.erase_resolve_item(_lookups[i])
			_lookups[i] = -1
			_next_send = 0.0
	if _next_send <= 0.0:
		_next_send = 0.4
		for i: int in SERVERS.size():
			if _addresses[i] != "" and _answers[i].is_empty():
				_socket.set_dest_address(_addresses[i], SERVERS[i][1])
				_socket.put_packet(request())
	while _socket.get_available_packet_count() > 0:
		var packet: PackedByteArray = _socket.get_packet()
		var from: int = _addresses.find(_socket.get_packet_ip())
		var answer: Dictionary = parse(packet)
		if from >= 0 and not answer.is_empty():
			_answers[from] = answer
	var answered: int = _answers.filter(func(a: Dictionary) -> bool: return not a.is_empty()).size()
	if answered == SERVERS.size() or (answered > 0 and _elapsed > 1.0) or _elapsed > TIMEOUT:
		_finish()


func _finish() -> void:
	done = true
	for i: int in SERVERS.size():
		if _lookups[i] >= 0:
			IP.erase_resolve_item(_lookups[i])
		if _answers[i].is_empty():
			continue
		if ip == "":
			ip = _answers[i]["ip"]
			port = _answers[i]["port"]
			server_ip = _addresses[i]
			server_port = SERVERS[i][1]
		elif port != int(_answers[i]["port"]):
			changes_port = true
	_socket.close()


static func request() -> PackedByteArray:
	var packet := PackedByteArray()
	packet.resize(20)
	packet[1] = 0x01
	for i: int in 4:
		packet[4 + i] = (MAGIC >> (24 - i * 8)) & 0xFF
	for i: int in 12:
		packet[8 + i] = randi() & 0xFF
	return packet


## {ip, port} de la respuesta (XOR-MAPPED-ADDRESS o MAPPED-ADDRESS), o vacío.
static func parse(packet: PackedByteArray) -> Dictionary:
	if packet.size() < 20 or packet[0] != 0x01 or packet[1] != 0x01:
		return {}
	var at: int = 20
	var plain: Dictionary = {}
	while at + 4 <= packet.size():
		var kind: int = (packet[at] << 8) | packet[at + 1]
		var length: int = (packet[at + 2] << 8) | packet[at + 3]
		if at + 4 + length > packet.size():
			break
		if (kind == 0x0020 or kind == 0x0001) and length >= 8 and packet[at + 5] == 0x01:
			var secret: int = MAGIC if kind == 0x0020 else 0
			var bytes: Array[int] = []
			for i: int in 4:
				bytes.append(packet[at + 8 + i] ^ ((secret >> (24 - i * 8)) & 0xFF))
			var found: Dictionary = {"ip": "%d.%d.%d.%d" % bytes,
					"port": ((packet[at + 6] << 8) | packet[at + 7]) ^ (secret >> 16)}
			if kind == 0x0020:
				return found
			plain = found
		at += 4 + length + (4 - length % 4) % 4
	return plain
