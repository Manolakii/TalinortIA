extends GutTest
## Estilo cómic en una sala de la partida (2026-12-29): solo en Piedras paradas, se prende y se apaga
## sin dejar rastros, y no toca las colisiones.

const PIEDRAS := "res://scenes/rooms/hand/1_piedras.tscn"
const COMIC_START := preload("res://scripts/visual_tests/comic_room_start.gd")

var _run: Node


func before_each() -> void:
	MetaProgress.reset_for_tests()
	Hints.save_enabled = false
	ComicRoomLook.wanted = false
	PlayerManager.reset()
	PlayerManager.join(true)
	PlayerManager.joining_open = false
	PlayerManager.slots[0].character = Balance.get_character(&"tali")


func after_each() -> void:
	if is_instance_valid(_run):
		_run.queue_free()
		await wait_physics_frames(2)
	ComicRoomLook.wanted = false
	GameSettings.auto_revive_players = true
	RunState.end_run()
	PlayerManager.reset()


func _start(new_seed: int) -> void:
	RunState.run_log.save_enabled = false
	RunState.start_run(new_seed)
	RunState.run_log.save_enabled = false
	_run = load("res://scenes/run/stage_run.tscn").instantiate()
	add_child(_run)
	await wait_physics_frames(3)


## Todo lo que choca: capa, forma y lugar.
func _collisions() -> Array[String]:
	var result: Array[String] = []
	for root: Node in [_run._room_root, _run.get_node("Walls"), _run.get_node("Ground")]:
		for node: Node in root.find_children("*", "CollisionShape3D", true, false):
			var shape := node as CollisionShape3D
			var body := shape.get_parent() as CollisionObject3D
			if body == null or body is CharacterBody3D or body is Area3D:
				continue
			result.append("%d %s %s" % [body.collision_layer, shape.global_transform, shape.shape.get_rid()])
	return result


func test_shortcut_seed_starts_in_the_comic_room() -> void:
	await _start(COMIC_START.SEED)
	assert_eq(_run.template.scene_file_path, PIEDRAS)
	assert_not_null(_run.comic_look.scenery, "La sala tiene el estilo listo")
	assert_false(_run.comic_look.shown, "Arranca con el aspecto actual")


func test_other_rooms_do_not_have_it() -> void:
	await _start(COMIC_START.SEED)
	_run.comic_look.set_on(true)
	_run._last_room_path = PIEDRAS
	_run.build_room(RoomKind.Type.COMBAT)
	await wait_physics_frames(2)
	assert_ne(_run.template.scene_file_path, PIEDRAS)
	assert_null(_run.comic_look.scenery)
	assert_false(_run.comic_look.shown)
	assert_true((_run.get_node("Ground") as Node3D).visible, "Se ve el piso de siempre")
	assert_true((_run.get_node("Walls/North/Mesh") as Node3D).visible, "Y las paredes")
	assert_true(_run.get_node("Occlusion")._parts.is_empty(), "Los tapados, como siempre")


func test_toggle_leaves_everything_as_it_was() -> void:
	await _start(COMIC_START.SEED)
	var look: ComicRoomLook = _run.comic_look
	var sun: DirectionalLight3D = _run.get_node("Sun")
	var world: WorldEnvironment = _run.get_node("WorldEnvironment")
	var before: Array = [sun.light_color, sun.light_energy, sun.shadow_blur, world.environment, _run.get_meta(&"sun_color")]
	var mesh := _run.players[0].visual.find_children("*", "MeshInstance3D", true, false).filter(
			func(m: MeshInstance3D) -> bool: return m.mesh != null and m.get_surface_override_material_count() > 0 \
			and m.get_surface_override_material(0) is StandardMaterial3D)[0] as MeshInstance3D
	var material: Material = mesh.get_surface_override_material(0)
	var rock_mesh := _run.template.get_node("Rocks").get_child(0).get_child(0) as MeshInstance3D
	var collisions: Array[String] = _collisions()

	look.set_on(true)
	await wait_physics_frames(3)
	assert_ne(world.environment, before[3], "Otra luz")
	assert_true(mesh.get_surface_override_material(0) is ShaderMaterial, "Tali en cómic")
	assert_false(rock_mesh.visible, "La roca del juego no se ve")
	assert_gt(_run.get_node("Occlusion")._parts.size(), 7, "Rocas, árboles y tramos de pared")
	assert_eq(_collisions(), collisions, "Los choques no cambian")

	look.set_on(false)
	assert_eq([sun.light_color, sun.light_energy, sun.shadow_blur, world.environment, _run.get_meta(&"sun_color")], before)
	assert_eq(mesh.get_surface_override_material(0), material)
	assert_true(rock_mesh.visible)
	assert_false(look.scenery.visible)
	assert_true(_run.get_node("Occlusion")._parts.is_empty())


func test_enemies_that_arrive_later_get_the_style() -> void:
	await _start(COMIC_START.SEED)
	_run.comic_look.set_on(true)
	var enemy: Enemy = load("res://scenes/enemies/hondero_cegado.tscn").instantiate()
	_run._room_root.add_child(enemy)
	await wait_physics_frames(3)
	var mesh := enemy.model.find_children("*", "MeshInstance3D", true, false).filter(
			func(m: MeshInstance3D) -> bool: return m.visible and m.mesh != null)[0] as MeshInstance3D
	assert_true(mesh.get_surface_override_material(0) is ShaderMaterial)
	_run.comic_look.set_on(false)
	assert_true(mesh.get_surface_override_material(0) is StandardMaterial3D)


func test_coming_back_from_a_challenge_keeps_the_style() -> void:
	await _start(COMIC_START.SEED)
	_run.comic_look.set_on(true)
	var door := RoomDoor.new()
	_run._room_root.add_child(door)
	door.setup_reward(RoomKind.Reward.CHALLENGE, "")
	await _run.enter_challenge(door)
	assert_false(_run.comic_look.shown, "El desafío se ve como siempre")
	await _run.return_from_challenge()
	assert_eq(_run.template.scene_file_path, PIEDRAS)
	assert_true(_run.comic_look.shown, "Al volver sigue en cómic")


## Las piedras tienen que quedar igual de altas y no más anchas que las del juego.
func test_rock_keeps_its_size() -> void:
	var size := Vector3(1.6, 3.4, 1.6)
	for i: int in 7:
		var rng := RandomNumberGenerator.new()
		rng.seed = 40 + i
		var mesh: ArrayMesh = ComicMeshes.rock(Vector3(size.x, size.y * ComicScenery.ROCK_HEIGHT, size.z), rng)
		assert_almost_eq(mesh.get_aabb().end.y, size.y * 0.7, size.y * 0.1, "alto")


func test_splits_a_model_with_several_trees() -> void:
	var tool := SurfaceTool.new()
	for x: float in [-2.0, 0.0, 2.0]:
		# Copa y tronco sueltos, uno arriba del otro.
		for part: Array in [[Vector3(1, 2, 1), 2.0], [Vector3(0.3, 0.5, 0.3), 0.4]]:
			var box := BoxMesh.new()
			box.size = part[0]
			tool.append_from(box, 0, Transform3D(Basis.IDENTITY, Vector3(x, part[1], 0)))
	var trees: Array[AABB] = ComicScenery.split_trees(tool.commit().get_faces())
	assert_eq(trees.size(), 3)
	for tree: AABB in trees:
		assert_almost_eq(tree.end.y, 3.0, 0.01)
		assert_almost_eq(tree.position.y, 0.15, 0.01)
