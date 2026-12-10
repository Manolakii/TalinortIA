extends GutTest
## Variantes de las salas hechas a mano (2026-12-09): espejada, puente roto, lluvia, otra tropa,
## lo que pasa en el medio, y que la primera sala salga normal.

const ARROYO := "res://scenes/rooms/hand/1_arroyo.tscn"
const ABREVADERO := "res://scenes/rooms/hand/1_abrevadero.tscn"
const LODAZAL := "res://scenes/rooms/hand/1_lodazal.tscn"
const TORRE := "res://scenes/rooms/hand/2_torre.tscn"

var _config: StageRoomsConfig


func before_each() -> void:
	_config = Balance.stage_rooms(0)


func _room(path: String) -> RoomTemplate:
	var room: RoomTemplate = (load(path) as PackedScene).instantiate()
	autofree(room)
	return room


func _rng(seed_value: int = 1) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _zone(room: RoomTemplate) -> RoomZone:
	return room.find_children("*", "RoomZone", true, false)[0] as RoomZone


func test_mirror_flips_pieces_bridges_and_facing() -> void:
	var room := _room(ARROYO)
	var rocks_before: Array[float] = []
	for rock: Node in room.get_node("Rocks").get_children():
		rocks_before.append((rock as Node3D).position.x)
	var post: RoomPost = room.posts()[0]
	var post_x: float = post.position.x
	post.facing_deg = 90.0
	RoomVariants.mirror(room)
	var rocks: Array[Node] = room.get_node("Rocks").get_children()
	for i: int in rocks.size():
		assert_almost_eq((rocks[i] as Node3D).position.x, -rocks_before[i], 0.001)
	assert_almost_eq(post.position.x, -post_x, 0.001)
	assert_eq(post.facing_deg, -90.0, "Mira para el otro lado")
	# Los puentes de (-14..-10) y (10..14) quedan en (10..14) y (-14..-10).
	var bridges: Array[Rect2] = _zone(room).bridges
	assert_eq(bridges[0], Rect2(10.0, -2.5, 4.0, 5.0))
	assert_eq(bridges[1], Rect2(-14.0, -2.5, 4.0, 5.0))


func test_mirror_flips_where_the_tower_falls() -> void:
	var room := _room(TORRE)
	var tower: RoomEventFeature = room.find_children("*", "RoomEventFeature", true, false)[0]
	var before: Vector3 = tower.fall_dir
	RoomVariants.mirror(room)
	assert_eq(tower.fall_dir, Vector3(-before.x, before.y, before.z))


func test_broken_bridge_leaves_one_bridge_less() -> void:
	var room := _room(ARROYO)
	var before: int = _zone(room).bridges.size()
	RoomVariants.apply(room, {"broken_bridge": true}, _config, _rng())
	assert_eq(_zone(room).bridges.size(), before - 1)


func test_rooms_without_two_bridges_never_break_one() -> void:
	_config = _config.duplicate()
	_config.variant_broken_bridge_chance = 1.0
	var variants: Dictionary = RoomVariants.roll(_config, _room(ABREVADERO), _rng(), false)
	assert_false(variants["broken_bridge"])


func test_rain_grows_mud_and_fords() -> void:
	var room := _room(LODAZAL)
	var mud: RoomZone = _zone(room)
	var size_before: Vector2 = mud.size
	RoomVariants.apply(room, {"weather": &"rain"}, _config, _rng())
	assert_almost_eq(mud.size.x, size_before.x + _config.rain_zone_growth * 2.0, 0.01)
	var pond := _room(ABREVADERO)
	var ford: RoomZone = _zone(pond)
	var radius_before: float = ford.radius
	RoomVariants.apply(pond, {"weather": &"rain"}, _config, _rng())
	assert_almost_eq(ford.radius, radius_before + _config.rain_zone_growth, 0.01)


func test_rain_does_not_grow_water_with_bridges() -> void:
	var room := _room(ARROYO)
	var before: Vector2 = _zone(room).size
	RoomVariants.apply(room, {"weather": &"rain"}, _config, _rng())
	assert_eq(_zone(room).size, before, "Si crece, los puentes no llegan a la otra orilla")


func test_other_troop_mixes_posts_and_puts_a_group_to_sleep() -> void:
	var room := _room(ARROYO)
	var prefers: Array[String] = []
	for post: RoomPost in room.posts():
		prefers.append(String(post.prefer))
	RoomVariants.apply(room, {"troop": true}, _config, _rng(3))
	var after: Array[String] = []
	var sleeping: int = 0
	for post: RoomPost in room.posts():
		after.append(String(post.prefer))
		if post.kind == &"sleep":
			sleeping += 1
	prefers.sort()
	after.sort()
	assert_eq(after, prefers, "Los mismos grupos, en otros puestos")
	assert_eq(sleeping, 1, "Un grupo duerme")


func test_mid_fight_event_is_added_and_waits_for_the_fight() -> void:
	var room := _room(ARROYO)
	RoomVariants.apply(room, {"event": &"tree"}, _config, _rng())
	var events: Array = room.find_children("*", "RoomEventFeature", true, false)
	assert_eq(events.size(), 1)
	var tree: RoomEventFeature = events[0]
	assert_eq(tree.kind, &"tree")
	assert_eq(tree.fall_delay, _config.variant_event_delay)
	assert_true(absf(tree.position.x) > 20.0, "Sale del borde")
	assert_true(tree.fall_dir.x * tree.position.x < 0.0, "Se cae hacia el medio")


func test_rooms_with_their_own_event_get_no_extra_one() -> void:
	_config = _config.duplicate()
	_config.variant_event_chance = 1.0
	var variants: Dictionary = RoomVariants.roll(_config, _room(TORRE), _rng(), false)
	assert_eq(variants["event"], &"")


func test_first_room_is_always_normal() -> void:
	_config = _config.duplicate()
	_config.variant_mirror_chance = 1.0
	_config.variant_night_chance = 1.0
	_config.variant_troop_chance = 1.0
	var variants: Dictionary = RoomVariants.roll(_config, _room(ARROYO), _rng(), true)
	assert_false(variants["mirror"])
	assert_eq(variants["weather"], &"")
	assert_false(variants["troop"])
	assert_eq(RoomVariants.label(variants), "")


func test_label_names_the_variants() -> void:
	assert_eq(RoomVariants.label({"weather": &"night", "troop": true}), "De noche · Otra tropa")
