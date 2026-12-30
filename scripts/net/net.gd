extends Node
## Jugar cada uno en su compu (docs/ONLINE.md). Un jugador crea la partida (el anfitrión) y los
## demás se unen. Con `online` en false no pasa nada de esto: el modo en la misma pantalla es el
## de siempre.
##
## Quién decide qué:
##   - Tu personaje lo maneja TU compu, sin esperar a nadie: moverte, pegar y esquivar es inmediato.
##   - Los demás personajes son copias que repiten lo que hizo cada uno (NetPlayers).
##   - Los enemigos, las salas y los premios los decide la compu del anfitrión (NetEnemies, NetRoom).
##   - Si un ataque te pega o no, lo decide tu pantalla: si lo esquivaste en la tuya, lo esquivaste.
##   - El oro, los objetos y la McoinIA de cada uno son de su compu.

enum Mode { OFF, HOST, CLIENT }

## Si cambia lo que se mandan las compus, hay que subirlo: con números distintos no se conectan.
const PROTOCOL := 2
const PORT := 24850
const MAX_PEERS := 3
const CONNECT_TIME := 45.0

## Canales: así un paquete perdido de uno no frena a los otros.
const CH_EVENTS := 0
const CH_PLAYERS := 1
const CH_ENEMIES := 2

signal lobby_changed
## No se pudo (o se cortó) la conexión: texto para mostrar.
signal failed(text: String)
signal joined
## Texto suelto para mostrar arriba ("P2 se fue").
signal notice(text: String)
## Un jugador se fue de la partida en curso.
signal player_gone(slot_index: int)
## Se cayó el anfitrión en plena partida.
signal host_lost

var mode: Mode = Mode.OFF
var online: bool = false
var is_host: bool = false
var is_client: bool = false
var connecting: bool = false
## Mi lugar (0 = P1, el anfitrión).
var my_index: int = 0
## Quiénes están: índice -> {peer, character, ready, levels, same_files, seq}.
var members: Dictionary[int, Dictionary] = {}
## La partida ya arrancó: no entra nadie más (y el que se va no vuelve).
var in_game: bool = false
## Se cayó el anfitrión y todavía se está mostrando el final.
var host_gone: bool = false

var link: NetLink
var players: NetPlayers
var enemies: NetEnemies
var room: NetRoom

var _seq: int = 0
var _applying: bool = false
var _connect_left: float = 0.0
var _target: Array = []
var _local_port: int = 0
## Mi código, para pasárselo al anfitrión si no puedo entrar directo.
var my_code: String = ""
var _fingerprint: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	link = NetLink.new()
	link.name = "Link"
	add_child(link)
	players = NetPlayers.new()
	players.name = "Players"
	add_child(players)
	enemies = NetEnemies.new()
	enemies.name = "Enemies"
	add_child(enemies)
	room = NetRoom.new()
	room.name = "Room"
	add_child(room)
	add_child(NetOverlay.new())
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	Events.player_joined.connect(_on_local_change)
	Events.player_character_changed.connect(_on_local_change)
	Events.player_ready_changed.connect(_on_local_change)
	Events.player_left.connect(_on_local_left)


func _process(delta: float) -> void:
	if not connecting:
		return
	_connect_left -= delta
	if _connect_left <= 0.0:
		_fail("No se pudo entrar. Fijate que el código esté bien y que la partida siga abierta.")


## Hora de esta compu, en segundos.
static func now() -> float:
	return Time.get_ticks_usec() / 1_000_000.0


func _set_mode(value: Mode) -> void:
	mode = value
	online = value != Mode.OFF
	is_host = value == Mode.HOST
	is_client = value == Mode.CLIENT


# --- Crear y unirse ---

## Crea la partida. `internet`: averiguar el código y pedirle al router que abra el puerto.
func host_game(internet: bool = true, port: int = PORT) -> void:
	stop()
	if not internet:
		_open_server(port)
		return
	connecting = true
	_connect_left = 10.0
	link.searching_internet = true
	# Primero se pregunta la dirección con ese puerto, y recién después lo usa el juego.
	link.ask_public_address(port, func(stun: Stun) -> void:
		if not connecting:
			return
		connecting = false
		if _open_server(port):
			link.on_public_address(stun)
			link.open_router_port(port))


func _open_server(port: int) -> bool:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(port, MAX_PEERS, 3) != OK:
		stop()
		failed.emit("No se pudo crear la partida: el puerto %d está ocupado. ¿Hay otro TalinortIA abierto?" % port)
		return false
	peer.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.multiplayer_peer = peer
	link.enet = peer.host
	_set_mode(Mode.HOST)
	my_index = 0
	members = {0: _new_member(1)}
	members[0]["levels"] = MetaProgress.all_levels()
	link.start_beacon(func() -> Dictionary:
		return {"port": port, "players": members.size(), "open": not in_game and members.size() <= MAX_PEERS})
	joined.emit()
	lobby_changed.emit()
	return true


func join_game(ip: String, port: int = PORT) -> void:
	stop()
	connecting = true
	_connect_left = CONNECT_TIME
	_target = [ip, port]
	if JoinCode.is_private(ip):
		_connect_to(0)
		return
	link.ask_public_address(0, func(stun: Stun) -> void:
		if not connecting:
			return
		my_code = JoinCode.encode(stun.ip, stun.port) if stun.ip != "" else ""
		link.hard_network = stun.changes_port
		_local_port = stun.used_port
		_connect_to(_local_port)
		link.changed.emit())


func _connect_to(local_port: int) -> void:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(_target[0], _target[1], 3, 0, 0, local_port) != OK:
		_fail("Esa dirección no funciona.")
		return
	peer.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.multiplayer_peer = peer


func _on_connected() -> void:
	_tune_timeout(1)
	_hello.rpc_id(1, PROTOCOL, fingerprint(), MetaProgress.all_levels())


func _on_connection_failed() -> void:
	if not connecting:
		return
	if _connect_left > 1.0:
		# Se insiste con el mismo puerto: el anfitrión puede estar abriendo el camino.
		multiplayer.multiplayer_peer = null
		_connect_to.call_deferred(_local_port)
		return
	_fail("No se pudo entrar a la partida.")


func _fail(text: String) -> void:
	stop()
	failed.emit(text)


## Corta todo y vuelve al modo de siempre.
func stop() -> void:
	link.close()
	connecting = false
	my_code = ""
	_local_port = 0
	if multiplayer.multiplayer_peer != null and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		var peer: MultiplayerPeer = multiplayer.multiplayer_peer
		multiplayer.multiplayer_peer = null
		peer.close()
	var was_online: bool = online or host_gone
	_set_mode(Mode.OFF)
	in_game = false
	host_gone = false
	members.clear()
	my_index = 0
	players.reset()
	enemies.reset()
	room.reset()
	if was_online:
		_applying = true
		PlayerManager.reset()
		_applying = false


## Que se note rápido si alguien se cae, pero que aguante una carga lenta.
func _tune_timeout(peer_id: int) -> void:
	var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if peer != null and peer.get_peer(peer_id) != null:
		peer.get_peer(peer_id).set_timeout(32, 6000, 15000)
		# ENet tira posiciones a propósito cuando la demora sube: acá conviene que lleguen igual.
		peer.get_peer(peer_id).throttle_configure(5000, ENetPacketPeer.PACKET_THROTTLE_SCALE, 0)


# --- Sala de espera ---

func _new_member(peer_id: int) -> Dictionary:
	return {"peer": peer_id, "character": "", "ready": false, "levels": {}, "same_files": true, "seq": 0}


@rpc("any_peer", "reliable")
func _hello(protocol: int, files: int, levels: Dictionary) -> void:
	if not is_host:
		return
	var id: int = multiplayer.get_remote_sender_id()
	if protocol != PROTOCOL:
		_reject(id, "Tienen versiones distintas del juego. Actualicen los dos y prueben de nuevo.")
		return
	if in_game:
		_reject(id, "Esa partida ya empezó.")
		return
	var index: int = -1
	for i: int in Balance.player_slots.max_players:
		if not members.has(i):
			index = i
			break
	if index < 0:
		_reject(id, "La partida está llena.")
		return
	_tune_timeout(id)
	members[index] = _new_member(id)
	members[index]["levels"] = clean_levels(levels)
	members[index]["same_files"] = files == fingerprint()
	_welcome.rpc_id(id, index)
	_send_lobby()


## Solo niveles que existen y dentro de su máximo.
static func clean_levels(levels: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for id: Variant in levels:
		var upgrade: McoiniaUpgrade = Balance.mcoinia.get_upgrade(StringName(str(id)))
		if upgrade != null:
			result[str(id)] = clampi(int(levels[id]), 0, upgrade.max_level())
	return result


func _reject(id: int, text: String) -> void:
	_rejected.rpc_id(id, text)
	get_tree().create_timer(0.5).timeout.connect(func() -> void:
		var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
		if is_host and peer != null and multiplayer.get_peers().has(id):
			peer.disconnect_peer(id))


@rpc("authority", "reliable")
func _rejected(text: String) -> void:
	_fail(text)


@rpc("authority", "reliable")
func _welcome(index: int) -> void:
	connecting = false
	_set_mode(Mode.CLIENT)
	my_index = index
	joined.emit()


func _send_lobby() -> void:
	_lobby.rpc(members, RunState.difficulty)
	_apply_lobby()


@rpc("authority", "reliable")
func _lobby(state: Dictionary, difficulty: int) -> void:
	RunState.difficulty = difficulty
	members.clear()
	for index: int in state:
		members[index] = state[index]
	_apply_lobby()


## Arma los lugares de los demás (y corrige el mío si el anfitrión dijo otra cosa).
func _apply_lobby() -> void:
	_applying = true
	for index: int in Balance.player_slots.max_players:
		var member: Dictionary = members.get(index, {})
		var slot: PlayerSlot = PlayerManager.slots[index]
		var character: CharacterData = Balance.get_character(StringName(member["character"])) \
				if not member.is_empty() and member["character"] != "" else null
		if index == my_index:
			if slot != null and character != null and member["seq"] == _seq:
				slot.character = character
				slot.is_ready = member["ready"]
			if slot != null:
				slot.peer_id = multiplayer.get_unique_id()
				slot.meta_levels = MetaProgress.all_levels()
			continue
		if character == null:
			if slot != null:
				PlayerManager.leave(index)
			continue
		if slot == null:
			slot = PlayerManager.add_remote(index, character)
		slot.character = character
		slot.is_ready = member["ready"]
		slot.peer_id = member["peer"]
		slot.meta_levels = member["levels"]
	_applying = false
	lobby_changed.emit()


## Cambié de personaje o confirmé: se ve ya en mi pantalla y se avisa.
func _on_local_change(slot: PlayerSlot) -> void:
	if not online or _applying or slot.remote or in_game:
		return
	slot.peer_id = multiplayer.get_unique_id()
	slot.meta_levels = MetaProgress.all_levels()
	_send_my_choice(String(slot.character.id), slot.is_ready)


func _on_local_left(index: int) -> void:
	if online and not _applying and index == my_index and not in_game:
		_send_my_choice("", false)


func _send_my_choice(character: String, is_ready: bool) -> void:
	_seq += 1
	if is_host:
		_choose(my_index, character, is_ready, _seq)
	else:
		_choice.rpc_id(1, character, is_ready, _seq)


@rpc("any_peer", "reliable")
func _choice(character: String, is_ready: bool, seq: int) -> void:
	var index: int = index_of_peer(multiplayer.get_remote_sender_id())
	if is_host and index >= 0 and not in_game:
		_choose(index, character, is_ready, seq)


func _choose(index: int, character: String, is_ready: bool, seq: int) -> void:
	# Si dos eligen el mismo a la vez, se lo queda el que llegó primero.
	if character != "" and _taken(character, index):
		is_ready = false
		character = ""
		for data: CharacterData in Balance.roster.characters:
			if not _taken(String(data.id), index):
				character = String(data.id)
				break
	members[index]["character"] = character
	members[index]["ready"] = is_ready and character != ""
	members[index]["seq"] = seq
	_send_lobby()


func _taken(character: String, except_index: int) -> bool:
	for index: int in members:
		if index != except_index and members[index]["character"] == character:
			return true
	return false


func index_of_peer(peer_id: int) -> int:
	for index: int in members:
		if members[index]["peer"] == peer_id:
			return index
	return -1


func peer_of(index: int) -> int:
	return members[index]["peer"] if members.has(index) else 0


## Cambió la dificultad (solo la cambia el anfitrión).
func share_difficulty() -> void:
	if is_host:
		_send_lobby()


## Están todos (los que se conectaron) con su personaje confirmado.
func everyone_ready() -> bool:
	for index: int in members:
		if not members[index]["ready"]:
			return false
	return not members.is_empty()


## Alguien tiene archivos del juego distintos a los del anfitrión.
func different_files() -> bool:
	for index: int in members:
		if not members[index]["same_files"]:
			return true
	return false


## El anfitrión arranca: todas las compus empiezan la misma partida, con la misma semilla.
func start_game(scene: String, seed_value: int = 0) -> void:
	if not is_host:
		return
	# Con una semilla elegida no cuentan las salas recientes (ver RunState.start_run).
	var recent: Variant = null
	if seed_value == 0:
		seed_value = randi_range(1, 2_000_000_000)
		recent = RoomMemory.snapshot()
	_begin.rpc(seed_value, RunState.difficulty, scene, recent)


@rpc("authority", "call_local", "reliable")
func _begin(seed_value: int, difficulty: int, scene: String, recent: Variant) -> void:
	room.reset()
	room.leave()
	enemies.reset()
	players.reset()
	in_game = true
	RunState.difficulty = difficulty
	PlayerManager.joining_open = false
	for slot: PlayerSlot in PlayerManager.active_slots():
		slot.input.consume_all()
	RunState.start_run(seed_value, recent)
	get_tree().change_scene_to_file(scene)


# --- Los que se van ---

func _on_peer_disconnected(id: int) -> void:
	var index: int = index_of_peer(id)
	# Si el que se fue es el anfitrión, lo maneja _on_server_disconnected.
	if index < 0 or not online or (is_client and id == 1):
		return
	var label: String = Balance.player_slots.labels[index]
	members.erase(index)
	if not in_game:
		if is_host:
			_send_lobby()
		notice.emit("%s se fue" % label)
		return
	# En partida: su personaje desaparece y los demás siguen. No puede volver a entrar.
	players.remove(index)
	_applying = true
	PlayerManager.leave(index)
	_applying = false
	room.on_player_gone(index)
	player_gone.emit(index)
	notice.emit("%s se desconectó. La partida sigue sin %s." % [label, label])


func _on_server_disconnected() -> void:
	if not online:
		if connecting:
			_fail("El anfitrión cortó la conexión.")
		return
	if in_game:
		_lose_host()
	else:
		_fail("El anfitrión cerró la partida.")


## El juego queda quieto y se muestra el final, con la McoinIA de lo jugado hasta acá.
func _lose_host() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_set_mode(Mode.OFF)
	host_gone = true
	room.reset()
	host_lost.emit()
	var scene: Node = get_tree().current_scene
	if scene != null and scene.has_method("show_host_lost"):
		get_tree().paused = true
		scene.call("show_host_lost")
		return
	RunState.end_run()
	stop()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


# --- Consultas para el resto del juego ---

## El lugar del jugador dueño de algo que pega (el jugador, su torreta, su tortuga...). -1 = nadie.
static func owner_index(node: Variant) -> int:
	if not is_instance_valid(node):
		return -1
	if node is PlayerCharacter:
		var slot: PlayerSlot = (node as PlayerCharacter).slot
		return slot.index if slot != null else -1
	for property: String in ["player", "owner_player"]:
		if property in node and is_instance_valid(node.get(property)) and node.get(property) is PlayerCharacter:
			return owner_index(node.get(property))
	if "kit" in node and is_instance_valid(node.get("kit")) and node.get("kit") is CharacterKit:
		return owner_index((node.get("kit") as CharacterKit).player)
	return -1


## Algo de un jugador de otra compu: acá solo se ve, no decide nada.
func is_ghost(node: Variant) -> bool:
	if not online:
		return false
	var index: int = owner_index(node)
	return index >= 0 and index != my_index


## Lo que hace este nodo lo decide esta compu: lo mío, o (si no es de nadie) si soy el anfitrión.
func decides(node: Variant) -> bool:
	if not online:
		return true
	var index: int = owner_index(node)
	return index == my_index if index >= 0 else is_host


## La demora de ida y vuelta (segundos): con el anfitrión o, si soy yo, con el que está más lejos.
func worst_ping() -> float:
	var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	var worst: float = 0.0
	if online and peer != null:
		for id: int in ([1] if is_client else Array(multiplayer.get_peers())):
			var link_to: ENetPacketPeer = peer.get_peer(id)
			if link_to != null:
				worst = maxf(worst, link_to.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME) / 1000.0)
	return worst


## Este lugar juega en esta compu.
func is_mine(slot_index: int) -> bool:
	return not online or slot_index == my_index


## Un número que cambia si cambian los archivos del juego, para avisar si no tienen lo mismo.
func fingerprint() -> int:
	if _fingerprint == 0:
		# Exportado, todo el juego está en el .pck que va al lado del .exe: alcanza con ese archivo.
		var pack: String = OS.get_executable_path().get_basename() + ".pck"
		if OS.has_feature("template") and FileAccess.file_exists(pack):
			_fingerprint = hash(FileAccess.get_md5(pack))
		else:
			_fingerprint = hash(_files_of("res://scripts") + _files_of("res://data") + _files_of("res://scenes"))
	return _fingerprint


static func _files_of(folder: String) -> Array:
	var result: Array = []
	for file: String in DirAccess.get_files_at(folder):
		if not file.ends_with(".uid") and not file.ends_with(".import"):
			result.append(file.trim_suffix(".remap"))
			# Sin los finales de línea: git los cambia según la compu y es el mismo archivo.
			var bytes: PackedByteArray = FileAccess.get_file_as_bytes(folder.path_join(file))
			result.append(bytes.get_string_from_utf8().replace("\r", "").md5_text())
	for sub: String in DirAccess.get_directories_at(folder):
		result.append_array(_files_of(folder.path_join(sub)))
	return result
