extends GutTest
## Modo online: lo que se puede probar sin conectar dos compus. Lo demás lo prueban los bots de
## tools/net_bot.gd (docs/ONLINE.md).


class Thing extends Node3D:
	const NET_METHODS: Array[StringName] = [&"open"]
	var opened: int = 0

	func open() -> bool:
		opened += 1
		return true

	func secret() -> void:
		opened += 100


func test_code_goes_and_comes_back() -> void:
	for address: Array in [["190.12.255.7", 24850], ["1.2.3.4", 1], ["255.255.255.255", 65535]]:
		var code: String = JoinCode.encode(address[0], address[1])
		assert_eq(code.length(), 11)
		assert_eq(JoinCode.parse(code.to_lower().replace("-", " "), 5), {"ip": address[0], "port": address[1]})


func test_code_rejects_garbage_and_accepts_an_ip() -> void:
	for text: String in ["", "hola", "ABCDE-FGH", "0000000000", "300.1.1.1", "1.2.3.4:abc"]:
		assert_eq(JoinCode.parse(text, 5), {}, text)
	assert_eq(JoinCode.parse(" 192.168.0.5 ", 24850), {"ip": "192.168.0.5", "port": 24850})
	assert_eq(JoinCode.parse("192.168.0.5:99", 24850), {"ip": "192.168.0.5", "port": 99})


func test_private_addresses() -> void:
	for ip: String in ["192.168.1.4", "10.0.0.2", "172.20.1.1", "100.70.1.1", "127.0.0.1"]:
		assert_true(JoinCode.is_private(ip), ip)
	for ip: String in ["190.12.1.7", "172.40.1.1", "8.8.8.8"]:
		assert_false(JoinCode.is_private(ip), ip)


func test_stun_answer() -> void:
	var packet := PackedByteArray()
	packet.resize(20)
	packet[0] = 1
	packet[1] = 1
	# XOR-MAPPED-ADDRESS de 190.12.1.7:24850
	packet.append_array([0, 0x20, 0, 8, 0, 1, 0x61 ^ 0x21, 0x12 ^ 0x12, 190 ^ 0x21, 12 ^ 0x12, 1 ^ 0xA4, 7 ^ 0x42])
	assert_eq(Stun.parse(packet), {"ip": "190.12.1.7", "port": 24850})
	assert_eq(Stun.parse(PackedByteArray([1, 1, 2])), {}, "un paquete cortado no rompe nada")
	assert_eq(Stun.request().size(), 20)


func test_snapshots_blend_and_ignore_old_ones() -> void:
	var buffer := SnapshotBuffer.new(0.05)
	assert_true(buffer.sample(1.0).is_empty())
	for i: int in 6:
		buffer.push(10.0 + i * 0.05, i, 100.0 + i * 0.05)
	buffer.push(10.1, 99, 100.26)
	assert_eq(buffer.latest(), 5, "uno viejo que llega tarde no cuenta")
	var sample: Dictionary = buffer.sample(100.25)
	assert_eq(int(sample["to"]) - int(sample["from"]), 1)
	assert_between(float(sample["t"]), 0.0, 1.0)
	assert_lt(buffer.render_time(100.25), 10.25, "se muestra un instante del pasado")
	assert_lte(float(buffer.sample(200.0)["t"]), 3.01, "si se corta, no sigue de largo para siempre")


func test_player_state_goes_and_comes_back() -> void:
	PlayerManager.reset()
	var slot: PlayerSlot = PlayerManager.join(false, 70)
	slot.character = Balance.get_character(&"tali")
	var player: PlayerCharacter = load("res://scenes/characters/player_character.tscn").instantiate()
	player.setup(slot)
	add_child_autofree(player)
	player.global_position = Vector3(3.25, 0, -7.5)
	player.health.current = 42.0
	player.status.apply(StatusEffects.VULNERABLE, 1.0)
	var state: Variant = NetPlayers.decode(Net.players.encode(player))[1]
	assert_almost_eq(state.position.x, 3.25, 0.01)
	assert_almost_eq(state.position.z, -7.5, 0.01)
	assert_almost_eq(state.health, 42.0, 0.1)
	assert_eq(state.life, NetPlayers.Life.ALIVE)
	assert_eq(state.status, player.status.to_mask())
	assert_lt(Net.players.encode(player).size(), 200, "chico, porque va 30 veces por segundo")
	PlayerManager.reset()


func test_offline_everything_happens_here() -> void:
	assert_false(Net.online)
	var thing := Thing.new()
	add_child_autofree(thing)
	Net.room.do(thing, &"open")
	Net.room.order(thing, &"open")
	Net.room.share(thing, &"open")
	assert_eq(thing.opened, 2, "share() solo avisa a las demás")
	assert_true(Net.decides(thing))
	assert_false(Net.is_ghost(thing))
	assert_true(Net.is_mine(3))


func test_only_listed_methods_can_be_asked_for() -> void:
	var thing := Thing.new()
	add_child_autofree(thing)
	assert_true(NetRoom.allowed(thing, &"open"))
	assert_false(NetRoom.allowed(thing, &"secret"))
	assert_false(NetRoom.allowed(thing, &"queue_free"))
	assert_false(NetRoom.allowed(self, &"queue_free"))


func test_listed_methods_exist() -> void:
	for path: String in _scripts("res://scripts"):
		var script := load(path) as Script
		if script == null:
			continue
		var names: Array = script.get_script_method_list().map(func(m: Dictionary) -> String: return m["name"])
		for method: StringName in script.get_script_constant_map().get("NET_METHODS", []):
			assert_has(names, String(method), path)


func test_levels_from_others_are_cleaned() -> void:
	assert_eq(Net.clean_levels({"no_existe": 5}), {})
	var upgrade: McoiniaUpgrade = Balance.mcoinia.upgrades[0]
	var id: String = String(upgrade.id)
	assert_eq(Net.clean_levels({id: 999}), {id: upgrade.max_level()})


func test_arrow_sits_on_the_border() -> void:
	var area := Rect2(100, 100, 800, 400)
	assert_eq(AllyArrows.border_point(area, Vector2.RIGHT), Vector2(900, 300))
	assert_eq(AllyArrows.border_point(area, Vector2.UP), Vector2(500, 100))
	assert_true(area.grow(0.1).has_point(AllyArrows.border_point(area, Vector2(1, -1).normalized())))


## Crear, unirse y cortar, con una conexión de verdad adentro de esta compu (sin router ni internet).
func test_host_opens_and_stops() -> void:
	PlayerManager.reset()
	Net.host_game(false, 24877)
	assert_true(Net.is_host)
	assert_eq(Net.my_index, 0)
	var slot: PlayerSlot = PlayerManager.join(false, 71)
	assert_eq(slot.index, 0)
	assert_null(PlayerManager.join(false, 72), "uno solo por compu")
	assert_false(Net.everyone_ready())
	PlayerManager.set_ready(slot, true)
	assert_true(Net.everyone_ready())
	Net.stop()
	assert_false(Net.online)
	assert_eq(PlayerManager.player_count(), 0)
	PlayerManager.reset()


func _scripts(folder: String) -> Array[String]:
	var result: Array[String] = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			result.append(folder.path_join(file))
	for sub: String in DirAccess.get_directories_at(folder):
		result.append_array(_scripts(folder.path_join(sub)))
	return result
