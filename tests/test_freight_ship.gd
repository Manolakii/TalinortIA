extends "res://tests/helpers/kit_test.gd"
## La nave con la que Yole viene a buscarlos después del Gronk Gigante.

const SPOT := Vector3(2, 0, 3)

var _ship: FreightShip


func before_each() -> void:
	RunState.start_run(5)
	make_player(&"tali")
	_player.global_position = SPOT + Vector3(0.4, 0, 0.8)  # justo donde aterriza
	_ship = FreightShip.new()
	add_child_autofree(_ship)
	watch_signals(_ship)
	_ship.arrive(SPOT, [_player] as Array[PlayerCharacter])


func _fly(seconds: float) -> void:
	for i: int in ceili(seconds / DT):
		_ship._physics_process(DT)


func test_comes_flying_with_yole_and_lands() -> void:
	assert_gt(_ship.global_position.distance_to(SPOT), 20.0, "Llega de afuera de la pantalla")
	assert_eq(_ship.find_children("*", "YoleSajor", true, false).size(), 1, "La maneja Yole")
	_fly(1.0)
	assert_gt(_ship.global_position.y, 2.0)
	assert_signal_not_emitted(_ship, "landed")
	_fly(_ship.total_arrival_time())
	assert_signal_emitted(_ship, "landed")
	assert_almost_eq(_ship.global_position.distance_to(SPOT), 0.0, 0.01, "Aterriza donde dijo el anfitrión")


func test_nobody_ends_up_under_it() -> void:
	_fly(_ship.total_arrival_time() + 0.2)
	var offset: Vector3 = (_player.global_position - SPOT).rotated(Vector3.UP, -FreightShip.LANDED_YAW)
	assert_true(absf(offset.x) >= FreightShip.FOOTPRINT.x - 0.01 or absf(offset.z) >= FreightShip.FOOTPRINT.y - 0.01,
			"Corre al que estaba abajo")


func test_boards_everyone_and_leaves() -> void:
	_fly(_ship.total_arrival_time() + 0.5)
	_ship.take_aboard()
	_fly(1.2)
	var seat: Vector3 = _ship._body.to_global(FreightShip.SEATS[0])
	assert_almost_eq(_player.global_position.distance_to(seat), 0.0, 0.05, "Va en la caja")
	assert_signal_not_emitted(_ship, "gone")
	_fly(FreightShip.LEAVE_TIME)
	assert_signal_emitted(_ship, "gone")
	assert_gt(_ship.global_position.x - SPOT.x, 25.0, "Se fue de la pantalla")


## Online, si a esta compu le avisan tarde que ya están subiendo.
func test_boarding_before_landing_does_not_get_stuck() -> void:
	_fly(1.0)
	_ship.take_aboard()
	assert_eq(_ship.state, FreightShip.Flight.BOARDING)
	_fly(FreightShip.LEAVE_TIME + 2.0)
	assert_signal_emitted(_ship, "gone")


func test_parked_in_the_hub_is_empty_and_solid() -> void:
	var parked := FreightShip.new()
	add_child_autofree(parked)
	parked.park()
	assert_eq(parked.find_children("*", "YoleSajor", true, false).size(), 0, "Yole está en su puesto")
	assert_false((parked._solid.get_child(0) as CollisionShape3D).disabled, "Se choca")
