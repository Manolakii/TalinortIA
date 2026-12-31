class_name NetEnemies
extends Node
## Los enemigos entre compus. La IA corre solo en la del anfitrión, que manda 20 veces por segundo
## dónde está cada uno, y avisa cada ataque para que arranque igual en todas (con su aviso naranja).
## Si un ataque te pega lo decide tu compu, con lo que ves en tu pantalla.
##
## Tus golpes se ven al instante: tu compu hace la cuenta y le cuenta el resultado al anfitrión.

const SEND_INTERVAL := 1.0 / 20.0
const TYPES_FOLDER := "res://scenes/enemies/"
## Precisión de las posiciones que se mandan: 1/200 de metro.
const POSITION_STEPS := 200.0
const FLAG_WAITING := 1
const FLAG_ASLEEP := 2
const FLAG_CONTROLLED := 4
const FLAG_AWAKE := 8

## Quién decide un golpe: acá, en otra compu (pega, pero acá solo se ve) o en otra compu (y acá no pasa nada).
enum Judge { HERE, GHOST, MISS }

class EnemyState:
	var flags: int
	var position: Vector3
	var yaw: float
	var health: float
	var shield: float
	var status: int
	var bonus: float

var _by_id: Dictionary[int, Enemy] = {}
var _next_id: int = 1
var _send_timer: float = 0.0
## Anfitrión: recién nacidos que hay que avisar (al final del cuadro, ya con todo puesto).
var _born: Array[Enemy] = []
## Copias armadas por un script de la sala, que esperan que el anfitrión diga cuál es cada una.
var _orphans: Array[Enemy] = []
var _buffer := SnapshotBuffer.new(SEND_INTERVAL)
## Copias: ataques que esperan su momento, por enemigo.
var _acts: Dictionary[int, Array] = {}
## Mis golpes en viaje: {seq, id, amount, time}.
var _pending: Array[Dictionary] = []
var _outbox: Array = []
var _seq: int = 0
## Anfitrión: último golpe recibido de cada jugador.
var _acked: Array[int] = [0, 0, 0, 0]
var _seen: Array = []
## Mensajes de una sala que esta compu todavía no terminó de armar.
var _early: Array = []


func reset() -> void:
	clear_room()
	_early.clear()
	_next_id = 1
	_seq = 0
	_acked = [0, 0, 0, 0]


## Se cambia de sala: los enemigos de la anterior ya no cuentan.
func clear_room() -> void:
	for id: int in _by_id:
		var enemy: Enemy = find(id)
		# Los de la sala que queda guardada (al entrar a un desafío) no se tocan.
		if enemy != null and Net.is_client and enemy.is_inside_tree():
			enemy.queue_free()
	_by_id.clear()
	_born.clear()
	_orphans.clear()
	_acts.clear()
	_pending.clear()
	_outbox.clear()
	_seen.clear()
	_buffer.clear()


## La sala nueva ya está armada: se procesa lo que llegó mientras tanto.
func room_ready() -> void:
	var waiting: Array = _early
	_early = []
	for message: Array in waiting:
		_receive(message[0], message[1], message[2])


func find(id: int) -> Enemy:
	# Sin tipo: asignar a un Enemy uno que ya se borró es un error.
	var enemy: Variant = _by_id.get(id)
	return enemy as Enemy if is_instance_valid(enemy) else null


func _physics_process(delta: float) -> void:
	if not Net.online or not Net.in_game:
		return
	if Net.is_host:
		_announce_births()
		if not _seen.is_empty():
			_hits_seen.rpc(Net.room.serial, _seen)
			_seen = []
		_send_timer -= delta
		if _send_timer <= 0.0:
			_send_timer = maxf(_send_timer + SEND_INTERVAL, 0.0)
			_send_snapshot()
	elif not _outbox.is_empty():
		_hits.rpc_id(1, Net.room.serial, _outbox)
		_outbox = []


# --- Nacer, irse y morir ---

func register(enemy: Enemy) -> void:
	if Net.is_host:
		enemy.net_id = _next_id
		_next_id += 1
		_by_id[enemy.net_id] = enemy
		_born.append(enemy)
	elif enemy.net_id == 0:
		enemy.net_id = -1
		_orphans.append(enemy)


func _announce_births() -> void:
	if _born.is_empty():
		return
	var news: Array = []
	for enemy: Variant in _born:
		if is_instance_valid(enemy) and enemy.is_inside_tree() and not enemy.health.is_dead:
			news.append(enemy.net_birth())
	_born.clear()
	if not news.is_empty():
		_tell(&"births", news)


## Manda algo ordenado a todas las compus, con el número de sala.
func _tell(what: StringName, data: Variant) -> void:
	_message.rpc(Net.room.serial, what, data)


@rpc("authority", "call_remote", "reliable", Net.CH_EVENTS)
func _message(room: int, what: StringName, data: Variant) -> void:
	_receive(room, what, data)


func _receive(room: int, what: StringName, data: Variant) -> void:
	if room > Net.room.serial or (room == Net.room.serial and not Net.room.built):
		_early.append([room, what, data])
		return
	if room < Net.room.serial:
		return
	match what:
		&"births":
			for birth: Dictionary in data:
				_be_born(birth)
		&"act":
			_queue_act(data)
		&"died":
			_die(data)
		&"gone":
			var enemy: Enemy = find(data)
			_by_id.erase(data)
			if enemy != null and not enemy.health.is_dead:
				enemy.net_leave()


func _be_born(birth: Dictionary) -> void:
	var enemy: Enemy = _adopt(birth)
	if enemy == null:
		var path: String = birth["scene"]
		if not path.begins_with(TYPES_FOLDER) or not ResourceLoader.exists(path):
			return
		enemy = (load(path) as PackedScene).instantiate() as Enemy
		if enemy == null:
			return
		enemy.net_id = birth["id"]
		enemy.net_prepare(birth)
		var scene: Node = get_tree().current_scene
		var parent: Node = scene.get_node_or_null(NodePath(birth["parent"]))
		(parent if parent != null else scene).add_child(enemy)
	enemy.net_id = birth["id"]
	enemy.net_finish(birth)
	_by_id[enemy.net_id] = enemy


## Si un script de la sala ya armó este mismo enemigo acá, se usa ese.
func _adopt(birth: Dictionary) -> Enemy:
	var best: Enemy = null
	var nearest: float = 4.0
	for enemy: Variant in _orphans:
		if is_instance_valid(enemy) and String(enemy.enemy_id) == birth["type"] \
				and enemy.flat_distance_to(birth["position"]) < nearest:
			best = enemy
			nearest = enemy.flat_distance_to(birth["position"])
	_orphans.erase(best)
	return best


## Volvieron a una sala guardada: sus enemigos se presentan de nuevo.
func register_again(enemy: Enemy) -> void:
	enemy.net_id = 0
	register(enemy)


## Lo sacó del juego algo que no fue un golpe (se escapó, se durmió para siempre...).
func left(enemy: Enemy) -> void:
	if not Net.is_host or not _by_id.has(enemy.net_id):
		return
	_by_id.erase(enemy.net_id)
	if Net.room.built and not Net.room.changing:
		_tell(&"gone", enemy.net_id)


func died(enemy: Enemy, info: DamageInfo) -> void:
	if not Net.is_host:
		return
	if _born.has(enemy):
		_announce_births()
	_tell(&"died", [enemy.net_id, Net.owner_index(info.attacker)])


func _die(data: Array) -> void:
	var enemy: Enemy = find(data[0])
	if enemy == null or enemy.health.is_dead:
		return
	var info := DamageInfo.new()
	info.from_net = true
	info.attacker = Net.players.find(data[1])
	info.amount = 999999.0
	enemy.health.shield = 0.0
	enemy.health.apply_damage(info)


# --- Dónde están ---

func _send_snapshot() -> void:
	var out := StreamPeerBuffer.new()
	out.put_u32(int(Net.now() * 1000.0) & 0xFFFFFFFF)
	out.put_u16(Net.room.serial & 0xFFFF)
	for seq: int in _acked:
		out.put_u32(seq)
	var alive: Array[Enemy] = []
	for id: int in _by_id.keys():
		var enemy: Enemy = find(id)
		if enemy == null:
			_by_id.erase(id)
		elif enemy.is_inside_tree() and not enemy.health.is_dead and not _born.has(enemy):
			alive.append(enemy)
	out.put_u8(mini(alive.size(), 255))
	for enemy: Enemy in alive:
		out.put_u16(enemy.net_id)
		out.put_u8((FLAG_WAITING if enemy.waiting else 0) | (FLAG_ASLEEP if enemy.asleep else 0)
				| (FLAG_CONTROLLED if enemy.is_controlled else 0) | (FLAG_AWAKE if enemy.awake else 0))
		out.put_16(clampi(roundi(enemy.global_position.x * POSITION_STEPS), -32768, 32767))
		out.put_16(clampi(roundi(enemy.global_position.z * POSITION_STEPS), -32768, 32767))
		out.put_u8(roundi(wrapf(enemy.global_position.y, 0.0, 12.0) * 20.0) & 0xFF)
		out.put_u8(roundi(wrapf(enemy.facing_angle(), 0.0, TAU) / TAU * 256.0) & 0xFF)
		out.put_float(enemy.health.current)
		out.put_half(enemy.health.shield)
		out.put_u32(enemy.status.to_mask())
		out.put_u8(roundi(enemy.vulnerable_bonus * 100.0) if enemy.status.has(StatusEffects.VULNERABLE) else 0)
	_snapshot.rpc(out.data_array)


@rpc("authority", "call_remote", "unreliable_ordered", Net.CH_ENEMIES)
func _snapshot(data: PackedByteArray) -> void:
	if not Net.room.built or data.size() < 23:
		return
	var from := StreamPeerBuffer.new()
	from.data_array = data
	var time: float = from.get_u32() / 1000.0
	if from.get_u16() != Net.room.serial & 0xFFFF:
		return
	var acks: Array[int] = []
	for i: int in 4:
		acks.append(from.get_u32())
	var states: Dictionary[int, EnemyState] = {}
	for i: int in from.get_u8():
		var id: int = from.get_u16()
		var state := EnemyState.new()
		state.flags = from.get_u8()
		state.position.x = from.get_16() / POSITION_STEPS
		state.position.z = from.get_16() / POSITION_STEPS
		state.position.y = from.get_u8() / 20.0
		state.yaw = from.get_u8() / 256.0 * TAU
		state.health = from.get_float()
		state.shield = from.get_half()
		state.status = from.get_u32()
		state.bonus = from.get_u8() / 100.0
		states[id] = state
	_buffer.push(time, states, Net.now())
	var mine: int = acks[Net.my_index]
	_pending = _pending.filter(func(hit: Dictionary) -> bool: return hit["seq"] > mine)
	for id: int in states:
		var enemy: Enemy = find(id)
		if enemy != null and not enemy.health.is_dead:
			_apply_vitals(enemy, states[id])


## La vida que dice el anfitrión, menos mis golpes que todavía no le llegaron.
func _apply_vitals(enemy: Enemy, state: EnemyState) -> void:
	var in_flight: float = 0.0
	for hit: Dictionary in _pending:
		if hit["id"] == enemy.net_id:
			in_flight += hit["amount"]
	var absorbed: float = minf(state.shield, in_flight)
	var shield: float = state.shield - absorbed
	var current: float = maxf(state.health - (in_flight - absorbed), 1.0)
	var health: HealthComponent = enemy.health
	if not is_equal_approx(health.shield, shield):
		health.shield = shield
		health.shield_max = maxf(health.shield_max, shield)
		health.shield_changed.emit(shield, health.shield_max)
	if absf(health.current - current) > 0.01:
		health.current = current
		health.changed.emit(current, health.max_health)
	enemy.status.sync_mask(state.status)
	if state.bonus > 0.0:
		enemy.vulnerable_bonus = state.bonus


## Cuánto atrás en el tiempo se ven los enemigos (segundos): viaje de ida y vuelta más la espera.
func lag() -> float:
	return round_trip() + _buffer.delay


func round_trip() -> float:
	var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if not Net.is_client or peer == null or peer.get_peer(1) == null:
		return 0.0
	return peer.get_peer(1).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME) / 1000.0


## Mueve una copia a donde estaba el original y hace los ataques que ya tocaban.
func drive(enemy: Enemy, delta: float) -> void:
	var now: float = Net.now()
	var sample: Dictionary = _buffer.sample(now)
	if not sample.is_empty():
		var from: EnemyState = sample["from"].get(enemy.net_id)
		var to: EnemyState = sample["to"].get(enemy.net_id)
		if to != null:
			if from == null:
				from = to
			var t: float = sample["t"]
			var target: Vector3 = from.position.lerp(to.position, t) \
					if from.position.distance_to(to.position) < 3.0 else to.position
			var angle: float = lerp_angle(from.yaw, to.yaw, minf(t, 1.0))
			enemy.net_place(target, Vector3(-sin(angle), 0.0, -cos(angle)), to.flags, delta)
	var queue: Array = _acts.get(enemy.net_id, [])
	var time: float = _buffer.render_time(now)
	while not queue.is_empty() and queue[0][1] <= time:
		var act: Array = queue.pop_front()
		if enemy.health.is_dead:
			continue
		var args: Array = NetPack.unpack_all(act[3])
		if not args.has(NetPack.MISSING):
			enemy.net_repeat(act[2], args, act[4], act[5], act[6])


# --- Ataques ---

func send_act(enemy: Enemy, method: StringName, args: Array, seed_value: int, look: Vector3, extra: Array) -> void:
	if _born.has(enemy):
		_announce_births()
	_tell(&"act", [enemy.net_id, Net.now(), method, NetPack.pack_all(args), seed_value, look, extra])


func _queue_act(data: Array) -> void:
	# La hora viaja igual que en los paquetes de posición (milisegundos).
	data[1] = (int(data[1] * 1000.0) & 0xFFFFFFFF) / 1000.0
	if not _acts.has(data[0]):
		_acts[data[0]] = []
	_acts[data[0]].append(data)


# --- Golpes ---

## ¿Quién decide este golpe? (solo se llama jugando online)
func judge(target: Node, info: DamageInfo) -> Judge:
	if target is Combatant and (target as Combatant).team == DamageInfo.Team.PLAYERS:
		return Judge.HERE if Net.decides(target) else Judge.MISS
	if Net.decides(info.attacker):
		return Judge.HERE
	return Judge.GHOST


## Le pegué a un enemigo: se le cuenta al anfitrión. `amount` ya tiene todos mis bonus.
func send_hit(enemy: Enemy, info: DamageInfo, amount: float) -> void:
	_seq += 1
	_pending.append({"seq": _seq, "id": enemy.net_id, "amount": info.final_amount, "time": Net.now()})
	_outbox.append([_seq, enemy.net_id, _pack_hit(info, amount), enemy.health.is_dead])


@rpc("any_peer", "call_remote", "reliable", Net.CH_ENEMIES)
func _hits(room: int, hits: Array) -> void:
	var index: int = Net.index_of_peer(multiplayer.get_remote_sender_id())
	if not Net.is_host or index < 0:
		return
	for hit: Array in hits:
		_acked[index] = maxi(_acked[index], hit[0])
		var enemy: Enemy = find(hit[1])
		if room != Net.room.serial or enemy == null or enemy.health.is_dead:
			continue
		var info: DamageInfo = _unpack_hit(hit[2])
		info.attacker = Net.players.find(index)
		info.from_net = true
		# En su pantalla lo mató: no puede quedar vivo por un punto de vida.
		if hit[3]:
			info.amount = maxf(info.amount, enemy.health.current + enemy.health.shield + 1.0)
		enemy.receive_hit(info)


## Anfitrión: este golpe conectó, que lo vean los demás.
func show_hit(enemy: Enemy, info: DamageInfo) -> void:
	_seen.append([enemy.net_id, Net.owner_index(info.attacker), _pack_hit(info, info.final_amount)])


@rpc("authority", "call_remote", "reliable", Net.CH_ENEMIES)
func _hits_seen(room: int, hits: Array) -> void:
	if room != Net.room.serial or not Net.room.built:
		return
	for hit: Array in hits:
		# Los míos ya los vi cuando pegué.
		if hit[1] == Net.my_index:
			continue
		var enemy: Enemy = find(hit[0])
		if enemy == null:
			continue
		var info: DamageInfo = _unpack_hit(hit[2])
		info.attacker = Net.players.find(hit[1])
		info.from_net = true
		info.final_amount = info.amount
		enemy.net_show_hit(info)


func _pack_hit(info: DamageInfo, amount: float) -> Array:
	return [amount, info.is_crit, info.kind, info.origin, info.knockback, info.stun, info.hitstop,
			info.shake, info.is_melee, info.tint, info.tags, info.source]


func _unpack_hit(data: Array) -> DamageInfo:
	var info := DamageInfo.new()
	info.amount = data[0]
	info.is_crit = data[1]
	info.kind = data[2]
	info.origin = data[3]
	info.knockback = data[4]
	info.stun = data[5]
	info.hitstop = data[6]
	info.shake = data[7]
	info.is_melee = data[8]
	info.tint = data[9]
	info.tags.assign(data[10])
	info.source = data[11]
	info.attacker_team = DamageInfo.Team.PLAYERS
	return info


# --- Lo que los jugadores les hacen a los enemigos (aturdir, asustar, empujar, agarrar) ---

const ORDERS: Array[StringName] = [&"order_status", &"order_vulnerable", &"order_fear", &"order_push",
		&"order_target", &"order_control", &"order_carry"]


func send_order(enemy: Enemy, order: StringName, args: Array) -> void:
	_order.rpc_id(1, Net.room.serial, enemy.net_id, order, NetPack.pack_all(args))


@rpc("any_peer", "call_remote", "reliable", Net.CH_ENEMIES)
func _order(room: int, id: int, order: StringName, args: Array) -> void:
	var enemy: Enemy = find(id)
	if not Net.is_host or room != Net.room.serial or enemy == null or enemy.health.is_dead or not ORDERS.has(order):
		return
	var unpacked: Array = NetPack.unpack_all(args)
	if not unpacked.has(NetPack.MISSING):
		enemy.callv(order, unpacked)
