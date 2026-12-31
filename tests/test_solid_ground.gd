extends GutTest
## Nada aparece sobre el vacío ni el agua honda (reportado por el grupo, 2026-12-31), y el joystick anda en
## los menús.

const StageRun := preload("res://scripts/run/stage_run.gd")


## Todas las salas hechas a mano, enteras y con el puente roto: vasijas, tenebroso, refuerzos y cofres.
func test_everything_lands_on_solid_ground_in_every_room() -> void:
	var config: StageRoomsConfig = Balance.stage_rooms(0)
	var checked: int = 0
	var moved: int = 0
	for scenario: int in 3:
		for scene: PackedScene in config.combat_rooms(scenario):
			for broken: bool in [false, true]:
				for seed_value: int in (3 if broken else 1):
					var room: RoomTemplate = scene.instantiate()
					var rng := RandomNumberGenerator.new()
					rng.seed = seed_value * 77 + 5
					RoomVariants.apply(room, {"broken_bridge": broken, "weather": &"rain"}, config, rng)
					add_child(room)
					var spots: Array[Vector3] = [StageRun.SHADE_SPOT, room.chest_spot(), room.riddle_spot(),
							Vector3(3.5, 0, 8.0)]
					spots.append_array(room.vase_spots())
					spots.append_array(room.arrival_spots())
					for spot: Vector3 in spots:
						var solid: Vector3 = RoomGround.nearest(room, spot, 0.5)
						moved += int(solid != spot)
						checked += 1
						if RoomGround.over_hazard(get_tree(), solid, 0.5):
							fail_test("%s: %s quedó en el aire" % [scene.resource_path.get_file(), spot])
					remove_child(room)
					room.free()
	gut.p("%d lugares revisados, %d corridos a tierra firme" % [checked, moved])
	assert_gt(moved, 0, "Había lugares en el aire")


func test_solid_places_do_not_move() -> void:
	var room := Node3D.new()
	add_child_autofree(room)
	assert_eq(RoomGround.nearest(room, Vector3(3, 0, 2)), Vector3(3, 0, 2))


func test_things_keep_apart() -> void:
	var room := Node3D.new()
	add_child_autofree(room)
	var spot: Vector3 = RoomGround.nearest(room, Vector3.ZERO, 0.5, 0.0, [Vector3.ZERO] as Array[Vector3], 2.0)
	assert_gte(spot.length(), 2.0)


func test_joystick_accepts_and_goes_back_in_menus() -> void:
	for pair: Array in [[&"ui_accept", JOY_BUTTON_A], [&"ui_cancel", JOY_BUTTON_B]]:
		for device: int in 4:
			var event := InputEventJoypadButton.new()
			event.device = device
			event.button_index = pair[1]
			event.pressed = true
			assert_true(event.is_action_pressed(pair[0]), "%s con el joystick %d" % [pair[0], device])
