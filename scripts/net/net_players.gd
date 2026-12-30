class_name NetPlayers
extends Node
## Los personajes entre compus. Cada una manda el suyo 30 veces por segundo (dónde está, hacia dónde
## apunta, su vida) y avisa cada cosa que hace ("hice tal ataque"). Las demás repiten esa acción con
## su copia, usando la misma tirada de azar, así que se ve igual en todas.

const SEND_INTERVAL := 1.0 / 30.0
## Si pasa este tiempo sin noticias, la copia se queda quieta.
const STALE_TIME := 0.5

enum Life { ALIVE, DEAD, DOWNED, OUT }

## Estado de una copia en un momento.
class PlayerState:
	var position: Vector3
	var aim: float
	var aim_point: Vector3
	var move: Vector2
	var held: int
	var health: float
	var max_health: float
	var shield: float
	var shield_max: float
	var status: int
	var life: int
	var locked: bool
	var time_left: float
	var progress: float
	var ult: float
	var gauges: PackedFloat32Array
	var room: int

var _send_timer: float = 0.0
var _buffers: Dictionary[int, SnapshotBuffer] = {}
## Acciones que esperan su momento, por jugador: {time, method, args, seed, aim, point}.
var _acts: Dictionary[int, Array] = {}
var _gold_sent: int = -1
var _gold_timer: float = 0.0
var _stats_sent: Dictionary = {}


func reset() -> void:
	_buffers.clear()
	_acts.clear()
	_gold_sent = -1
	_stats_sent.clear()


func remove(index: int) -> void:
	_buffers.erase(index)
	_acts.erase(index)
	var player: PlayerCharacter = find(index)
	if player != null:
		Fx.ring_burst(player.get_parent(), player.global_position, 2.0, player.slot.color, 0.5)
		player.remove_from_group(&"players")
		player.remove_from_group(&"enemy_targets")
		player.queue_free()


## El personaje de un lugar en la escena actual, o null.
func find(index: int) -> PlayerCharacter:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerCharacter
		if player != null and player.slot != null and player.slot.index == index and not player.is_queued_for_deletion():
			return player
	return null


func mine() -> PlayerCharacter:
	return find(Net.my_index)


## Empieza una sala o escena nueva: lo que quedaba en camino de la anterior no sirve.
func clear_pending() -> void:
	for buffer: SnapshotBuffer in _buffers.values():
		buffer.clear()
	_acts.clear()


func _physics_process(delta: float) -> void:
	if not Net.online or not Net.in_game:
		return
	_share_gold(delta)
	_send_timer -= delta
	if _send_timer > 0.0:
		return
	_send_timer += SEND_INTERVAL
	if _send_timer < 0.0:
		_send_timer = 0.0
	var player: PlayerCharacter = mine()
	if player != null and player.kit != null:
		_state.rpc(encode(player))


# --- Estado ---

func encode(player: PlayerCharacter) -> PackedByteArray:
	var out := StreamPeerBuffer.new()
	out.put_u32(int(Net.now() * 1000.0) & 0xFFFFFFFF)
	out.put_u16(Net.room.serial & 0xFFFF)
	out.put_float(player.global_position.x)
	out.put_float(player.global_position.z)
	out.put_half(atan2(-player.aim_direction.x, -player.aim_direction.z))
	out.put_half(player.aim_point.x)
	out.put_half(player.aim_point.z)
	var move: Vector2 = player.get_move_input()
	out.put_8(roundi(move.x * 100.0))
	out.put_8(roundi(move.y * 100.0))
	out.put_u16(RemoteInput.held_bits(player.slot.input))
	out.put_half(player.health.current)
	out.put_half(player.health.max_health)
	out.put_half(player.health.shield)
	out.put_half(player.health.shield_max)
	out.put_u32(player.status.to_mask())
	var life: int = Life.ALIVE
	if player.is_out():
		life = Life.OUT
	elif player.is_downed():
		life = Life.DOWNED
	elif player.health.is_dead:
		life = Life.DEAD
	out.put_u8(life | (8 if player.menu_locked else 0))
	out.put_half(player.down_time_left())
	out.put_half(player.revive.progress if player.revive != null else 0.0)
	out.put_half(player.kit.ult_charge)
	var gauges: PackedFloat32Array = player.kit.net_gauges()
	out.put_u8(gauges.size())
	for value: float in gauges:
		out.put_half(value)
	return out.data_array


static func decode(data: PackedByteArray) -> Array:
	var from := StreamPeerBuffer.new()
	from.data_array = data
	var time: float = from.get_u32() / 1000.0
	var state := PlayerState.new()
	state.room = from.get_u16()
	state.position.x = from.get_float()
	state.position.z = from.get_float()
	state.aim = from.get_half()
	state.aim_point.x = from.get_half()
	state.aim_point.z = from.get_half()
	state.move.x = from.get_8() / 100.0
	state.move.y = from.get_8() / 100.0
	state.held = from.get_u16()
	state.health = from.get_half()
	state.max_health = from.get_half()
	state.shield = from.get_half()
	state.shield_max = from.get_half()
	state.status = from.get_u32()
	var flags: int = from.get_u8()
	state.life = flags & 7
	state.locked = flags & 8 != 0
	state.time_left = from.get_half()
	state.progress = from.get_half()
	state.ult = from.get_half()
	for i: int in from.get_u8():
		state.gauges.append(from.get_half())
	return [time, state]


@rpc("any_peer", "call_remote", "unreliable_ordered", Net.CH_PLAYERS)
func _state(data: PackedByteArray) -> void:
	var index: int = Net.index_of_peer(multiplayer.get_remote_sender_id())
	if index < 0 or index == Net.my_index or data.size() < 40:
		return
	var decoded: Array = decode(data)
	var state: PlayerState = decoded[1]
	# Todavía está en la sala anterior (o ya pasó a la que sigue).
	if state.room != Net.room.serial & 0xFFFF:
		return
	_buffer(index).push(decoded[0], state, Net.now())


func _buffer(index: int) -> SnapshotBuffer:
	if not _buffers.has(index):
		_buffers[index] = SnapshotBuffer.new(SEND_INTERVAL)
	return _buffers[index]


## Pone la copia donde estaba el original hace un instante y hace las acciones que ya tocaban.
func drive(player: PlayerCharacter, delta: float) -> void:
	var index: int = player.slot.index
	var buffer: SnapshotBuffer = _buffer(index)
	var sample: Dictionary = buffer.sample(Net.now())
	if sample.is_empty():
		player.velocity = Vector3.ZERO
	else:
		var from: PlayerState = sample["from"]
		var to: PlayerState = sample["to"]
		var t: float = sample["t"]
		var target: Vector3 = from.position.lerp(to.position, t)
		target.y = player.global_position.y
		var step: Vector3 = target - player.global_position
		# Un salto grande (reaparecer, el Paso de Sombra) no se desliza: aparece ahí.
		player.velocity = step / maxf(delta, 0.001) if step.length() < 3.0 else Vector3.ZERO
		if step.length() >= 3.0:
			player.global_position = target
			player.reset_physics_interpolation()
		player.global_position = target
		var angle: float = lerp_angle(from.aim, to.aim, minf(t, 1.0))
		player.aim_direction = Vector3(-sin(angle), 0.0, -cos(angle))
		player.aim_point = from.aim_point.lerp(to.aim_point, minf(t, 1.0))
		var input := player.slot.input as RemoteInput
		input.move = to.move
		input.set_held_bits(to.held)
		player.menu_locked = to.locked
		_apply_vitals(player, to)
	_run_due_acts(player, buffer)


func _apply_vitals(player: PlayerCharacter, state: PlayerState) -> void:
	var health: HealthComponent = player.health
	if state.health < health.current - 0.5 and state.life == Life.ALIVE and not health.is_dead:
		player.flash()
	if health.current != state.health or health.max_health != state.max_health:
		health.current = state.health
		health.max_health = state.max_health
		health.changed.emit(health.current, health.max_health)
	if not is_equal_approx(health.shield, state.shield):
		health.shield = state.shield
		health.shield_max = maxf(state.shield_max, state.shield)
		health.shield_changed.emit(health.shield, health.shield_max)
	player.status.sync_mask(state.status)
	player.kit.ult_charge = state.ult
	player.kit.set_net_gauges(state.gauges)
	player.revive.sync_remote(state.life, state.time_left, state.progress)


# --- Acciones ---

## Mi personaje hizo algo: que lo repitan los demás.
func send_act(player: PlayerCharacter, method: StringName, args: Array, seed_value: int,
		aim: Vector3, point: Vector3, at: Vector3) -> void:
	_act.rpc(int(Net.now() * 1000.0) & 0xFFFFFFFF, Net.room.serial, method, NetPack.pack_all(args), seed_value, aim, point, at)


@rpc("any_peer", "call_remote", "reliable", Net.CH_EVENTS)
func _act(time_ms: int, room: int, method: StringName, args: Array, seed_value: int,
		aim: Vector3, point: Vector3, at: Vector3) -> void:
	var index: int = Net.index_of_peer(multiplayer.get_remote_sender_id())
	if index < 0 or index == Net.my_index or room != Net.room.serial:
		return
	if not _acts.has(index):
		_acts[index] = []
	_acts[index].append({"time": time_ms / 1000.0, "method": method, "args": args, "seed": seed_value,
			"aim": aim, "point": point, "at": at})


func _run_due_acts(player: PlayerCharacter, buffer: SnapshotBuffer) -> void:
	var queue: Array = _acts.get(player.slot.index, [])
	var time: float = buffer.render_time(Net.now())
	while not queue.is_empty() and queue[0]["time"] <= time:
		_repeat(player, queue.pop_front())


func _repeat(player: PlayerCharacter, act: Dictionary) -> void:
	var args: Array = NetPack.unpack_all(act["args"])
	if args.has(NetPack.MISSING):
		return
	player.aim_direction = act["aim"]
	player.aim_point = act["point"]
	player.global_position = Vector3(act["at"].x, player.global_position.y, act["at"].z)
	player.kit.repeat_act(act["method"], args, act["seed"])


# --- Lo que junta cada uno (cada compu manda lo suyo) ---

func _share_gold(delta: float) -> void:
	_gold_timer -= delta
	if _gold_timer > 0.0:
		return
	_gold_timer = 0.2
	var gold: int = RunState.get_gold(Net.my_index)
	var stats: Dictionary = RunState.stats.get(Net.my_index, {})
	if gold == _gold_sent and stats == _stats_sent:
		return
	_gold_sent = gold
	_stats_sent = stats.duplicate()
	_gold.rpc(gold, stats)


@rpc("any_peer", "reliable")
func _gold(amount: int, stats: Dictionary) -> void:
	var index: int = Net.index_of_peer(multiplayer.get_remote_sender_id())
	if index < 0:
		return
	RunState.stats[index] = stats
	if RunState.get_gold(index) != amount:
		RunState.gold[index] = amount
		Events.gold_changed.emit(index, amount)


## Conseguí un objeto, una mejora o una reliquia. `kind`: "item", "upgrade", "special", "bonus" o "mimic".
func share_loadout(kind: String, id: String, value: int = 0) -> void:
	_loadout.rpc(kind, id, value)


@rpc("any_peer", "reliable")
func _loadout(kind: String, id: String, value: int) -> void:
	var index: int = Net.index_of_peer(multiplayer.get_remote_sender_id())
	if index >= 0:
		RunState.apply_remote(index, kind, id, value)
