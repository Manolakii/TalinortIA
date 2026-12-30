extends GutTest
## Prototipo del Stage 2 (2026-12-30): las cuentas del viaje, el vacío y la forma de las plataformas.

var config: SkyPrototypeConfig


func before_each() -> void:
	config = SkyPrototypeConfig.new()


func test_trip_distance() -> void:
	for seconds: float in [5.0, 8.0]:
		config.trip_seconds = seconds
		# Lo mismo a fondo todo el tiempo, menos lo que se pierde al arrancar (o al frenar).
		assert_almost_eq(config.travelled(seconds), config.trip_speed * (seconds - config.speed_up_seconds * 0.5), 0.01)
		assert_almost_eq(config.remaining(seconds), config.trip_speed * (seconds - config.slow_down_seconds * 0.5), 0.01)
	assert_almost_eq(config.remaining(0.0), 0.0, 0.0001, "Al llegar no falta nada")


func test_speed_matches_the_distance() -> void:
	var walked: float = 0.0
	for i: int in 1700:
		walked += config.speed_at(100.0, 1.7 - i * 0.001) * 0.001
	assert_almost_eq(walked, config.remaining(1.7), 0.05, "La plataforma no patina al frenar")
	assert_eq(config.speed_at(0.0, INF), 0.0)
	assert_almost_eq(config.speed_at(3.0, INF), config.trip_speed, 0.001, "Sin fecha de llegada sigue a crucero")


func test_new_platform_is_ready_before_it_shows() -> void:
	var cover: float = config.seconds_to_cover(SkyPrototype.VIEW_AHEAD)
	assert_gte(config.remaining(cover), SkyPrototype.VIEW_AHEAD - 0.01)
	assert_gt(config.trip_seconds - cover, 1.0, "Queda más de un segundo para armarla")


func test_gates_line_up() -> void:
	for kind: int in 2:
		var platform := SkyPlatform.new()
		autofree(platform)
		platform.setup(kind, config, 1)
		for x: float in [SkyPlatform.SHIP_X, SkyPlatform.BRIDGE_X]:
			for z: float in [platform.north(), platform.south()]:
				assert_false(_rail_at(platform, Vector2(x, z)), "Hueco del portón en %.0f, %.0f" % [x, z])
		for post: Array in platform.posts():
			for box: AABB in platform.blocks():
				assert_false(box.grow(0.3).has_point(post[0] + Vector3.UP), "Nadie espera adentro de un contenedor")
		for boat: Vector3 in platform.boat_spots():
			var touching: bool = platform.floors().any(func(rect: Rect2) -> bool:
				return rect.grow(0.05).intersects(Rect2(Vector2(boat.x, boat.z) - SkyPlatform.BOAT * 0.5, SkyPlatform.BOAT)))
			assert_true(touching, "La lancha queda pegada al borde")


func _rail_at(platform: SkyPlatform, spot: Vector2) -> bool:
	return platform.rails().any(func(rail: Array) -> bool:
		return Geometry2D.get_closest_point_to_segment(spot, rail[0], rail[1]).distance_to(spot) < 0.5)


func test_whole_run_stays_where_online_positions_reach() -> void:
	var z: float = 0.0
	for i: int in config.trips:
		var here := SkyPlatform.new()
		var there := SkyPlatform.new()
		autofree(here)
		autofree(there)
		here.setup(i, config, 1)
		there.setup(i + 1, config, 1)
		z += here.north() - config.bridge_length - there.south()
	assert_lt(absf(z) + 12.0, 163.0)


func test_void_is_everything_but_the_floor() -> void:
	var zone := SkyVoid.new()
	zone.floors = [Rect2(-5, -5, 10, 10), Rect2(-1, -15, 2, 10)] as Array[Rect2]
	zone.blocks = [Rect2(2, -1, 2, 2)] as Array[Rect2]
	add_child_autofree(zone)
	assert_false(zone.contains(Vector3.ZERO))
	assert_false(zone.contains(Vector3(0, 0, -10)), "El puente es piso")
	assert_true(zone.contains(Vector3(4, 0, -10)))
	assert_false(zone.contains(zone.respawn_point(Vector3(9, 0, 3))), "Se vuelve a piso firme")
	assert_true(zone._nav_blocked(Vector3(3, 0, 0)), "Los enemigos rodean los contenedores")
	assert_true(zone._nav_blocked(Vector3(4.8, 0, 3)), "y no caminan por el borde")
	var dir: Vector3 = zone.avoid_direction(Vector3(-4, 0, 0), Vector3.LEFT, 1.0)
	assert_false(RoomNav.path_blocked(Vector3(-4, 0, 0), dir, zone._nav_blocked))


func test_platform_builds_step_by_step() -> void:
	var platform := SkyPlatform.new()
	add_child_autofree(platform)
	platform.setup(1, config, 3)
	assert_false(platform.is_built())
	var steps: int = 1
	while not platform.build_step():
		steps += 1
	assert_gt(steps, 15, "En pedacitos, para que no se note")
	assert_not_null(platform.ship)
	assert_not_null(platform.bridge)


func test_bridge_lets_pass_only_when_finished() -> void:
	var bridge := SkyBridge.new()
	add_child_autofree(bridge)
	bridge.setup(config)
	bridge.show_part(0.5)
	assert_almost_eq(bridge.world_floor().size.y, config.bridge_length * 0.5, 0.7)
	assert_not_null(bridge._barrier)
	bridge.open_end()
	assert_almost_eq(bridge.world_floor().size.y, config.bridge_length, 0.2)
	assert_null(bridge._barrier)


func test_online_start_goes_back_to_normal() -> void:
	var join: GDScript = load("res://scripts/ui/join_screen.gd")
	assert_eq(join.game_scene, join.GAME_SCENE, "El juego de siempre arranca en Birig Bamba")
