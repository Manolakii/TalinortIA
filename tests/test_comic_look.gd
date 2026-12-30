extends GutTest
## Estilo cómic de la partida (2026-12-29; desde el 2026-12-30, en todo el Stage 1 y Birig Bamba): se
## prende y se apaga sin dejar rastros, y no toca las colisiones.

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


## Todos los tipos de sala, repartidos en los tres escenarios, y el boss.
func test_every_kind_of_room_has_it() -> void:
	await _start(COMIC_START.SEED)
	var look: ComicRoomLook = _run.comic_look
	for type: int in RoomKind.Type.values():
		RunState.scenario = type % 3
		look.set_on(false)
		_run.build_room(type)
		await wait_physics_frames(2)  # los eventos sacan rocas al empezar
		var collisions: Array[String] = _collisions()
		var game_look: Array = _look_of_room()
		look.set_on(true)
		await wait_physics_frames(2)
		var room_name: String = RoomKind.Type.keys()[type]
		assert_true(look.shown, room_name)
		assert_eq(look.scenery.palette, ComicRoomLook.STYLE.palette_for(type % 3, type == RoomKind.Type.BOSS), room_name)
		assert_false((_run.get_node("Walls/North/Mesh") as Node3D).visible, room_name)
		assert_eq(_collisions(), collisions, "%s: los choques no cambian" % room_name)
		look.set_on(false)
		assert_eq(_look_of_room(), game_look, "%s: vuelve a verse como antes" % room_name)


## Material y visibilidad de cada malla fija de la sala.
func _look_of_room() -> Array:
	var result: Array = []
	for mesh: MeshInstance3D in _run._room_root.find_children("*", "MeshInstance3D", true, false):
		var above: Node = mesh.get_parent()
		while above != _run._room_root and not above is Combatant:
			above = above.get_parent()
		if not above is Combatant and not mesh in _run.comic_look.scenery._guests:
			result.append([mesh.get_path(), mesh.visible, mesh.material_override])
	return result


## Las salas hechas a mano: agua, barro, vacío, puentes, casas.
func test_hand_made_rooms_keep_their_collisions() -> void:
	await _start(COMIC_START.SEED)
	var look: ComicRoomLook = _run.comic_look
	for file: String in ["1_arroyo", "2_puente", "2_torre", "3_barranco", "3_telaranas"]:
		var room: Node3D = load("res://scenes/rooms/hand/%s.tscn" % file).instantiate()
		_run._room_root.add_child(room)
		look.set_on(false)
		look.leave()
		var collisions: Array[String] = _collisions()
		look.enter(_run._room_root, null, null, ComicRoomLook.STYLE.palette_for(int(file.left(1)) - 1, false))
		look.set_on(true)
		await wait_physics_frames(2)
		assert_eq(_collisions(), collisions, file)
		for zone: Node in room.find_children("*", "RoomZone", true, false):
			for mesh: Node in zone.find_children("*", "GeometryInstance3D", true, false):
				if not mesh in look.scenery._guests:
					assert_false((mesh as Node3D).visible, "%s: %s ya tiene su dibujo cómico" % [file, mesh.name])
		look.set_on(false)
		look.leave()
		room.free()


func test_each_place_has_its_palette() -> void:
	var style: ComicStyle = ComicRoomLook.STYLE
	var seen: Array[ComicPalette] = [style.palette_for(0, false), style.palette_for(1, false), style.palette_for(2, false),
			style.palette_for(2, true)]
	for i: int in seen.size():
		assert_eq(seen.find(seen[i]), i, "Una distinta por lugar")


func test_birig_bamba() -> void:
	RunState.run_log.save_enabled = false
	RunState.start_run(COMIC_START.SEED)
	RunState.run_log.save_enabled = false
	ComicRoomLook.wanted = true
	_run = load("res://scenes/hub/birig_bamba.tscn").instantiate()
	add_child(_run)
	await wait_physics_frames(3)
	var look: ComicRoomLook = _run.comic_look
	assert_true(look.shown)
	assert_false(_run._game_floor.visible)
	assert_true(_run._ship.is_inside_tree(), "La nave se sigue pudiendo usar")
	look.set_on(false)
	assert_true(_run._game_floor.visible)


## El Gronk, el Gigante y el mímico tienen modelo: no quedan formas simples.
func test_beasts_have_models() -> void:
	await _start(COMIC_START.SEED)
	for file: String in ["gronk", "gronk_gigante", "mimic"]:
		var beast: Enemy = load("res://scenes/enemies/%s.tscn" % file).instantiate()
		_run._room_root.add_child(beast)
		await wait_physics_frames(2)
		var imported: Array = beast.visual.find_children("*", "MeshInstance3D", true, false).filter(
				func(m: MeshInstance3D) -> bool: return m.mesh is ArrayMesh and m.is_visible_in_tree())
		assert_gt(imported.size(), 0, file)
		beast.queue_free()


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
	assert_true(_run.comic_look.shown, "El desafío también")
	await _run.return_from_challenge()
	assert_eq(_run.template.scene_file_path, PIEDRAS)
	assert_true(_run.comic_look.shown, "Al volver sigue en cómic")


## Se colgaba (2026-12-30): si habían roto la roca del pasaje al Tesoro, al volver del desafío ya no estaba.
func test_losing_a_challenge_after_breaking_the_secret_rock() -> void:
	await _start(COMIC_START.SEED)
	_run.comic_look.set_on(true)
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()  # a un desafío se va con la sala limpia
	var rock := CrackedRock.new()
	_run._room_root.add_child(rock)
	var door := RoomDoor.new()
	_run._room_root.add_child(door)
	door.setup_reward(RoomKind.Reward.CHALLENGE, "")
	rock.smash()
	await wait_seconds(0.5)
	assert_false(is_instance_valid(rock._visual), "Rota del todo")
	await _run.enter_challenge(door)
	await _run._challenge_done(false, false)
	assert_false(_run.in_challenge)
	assert_false(_run._transitioning, "Se puede seguir jugando")
	assert_true(_run.comic_look.shown)


## Lo mismo con todo lo que se rompe, en todas las salas hechas a mano: se rompe, y se vuelve a entrar.
func test_coming_back_to_a_wrecked_room() -> void:
	await _start(COMIC_START.SEED)
	var look: ComicRoomLook = _run.comic_look
	var wrecked: Dictionary[String, int] = {}
	for file: String in DirAccess.get_files_at("res://scenes/rooms/hand"):
		var room: Node3D = load("res://scenes/rooms/hand/" + file).instantiate()
		_run._room_root.add_child(room)
		if room.find_children("*", "Hurtbox", true, false).is_empty():
			room.free()  # nada para romper
			continue
		var palette: ComicPalette = ComicRoomLook.STYLE.palette_for(int(file.left(1)) - 1, false)
		look.enter(_run._room_root, null, null, palette)
		look.set_on(true)
		var hit := DamageInfo.new()
		hit.amount = 50.0
		hit.attacker_team = DamageInfo.Team.PLAYERS
		for hurtbox: Node in room.find_children("*", "Hurtbox", true, false):
			var thing: Node = hurtbox.get_parent()
			if not thing is Combatant and thing.has_method("receive_hit"):
				var kind: String = thing.get_script().get_global_name()
				wrecked[kind] = wrecked.get(kind, 0) + 1
				for i: int in 12:
					if is_instance_valid(thing) and not thing.is_queued_for_deletion():
						thing.receive_hit(hit)
		# Una vez con todo a medio romper y otra con todo roto.
		for pause: float in [0.05, 0.5]:
			await wait_seconds(pause)
			look.enter(_run._room_root, null, null, palette)
			assert_true(look.shown, file)
			look.set_on(false)
			look.set_on(true)
		look.leave()
		room.free()
	gut.p("Roto: %s" % wrecked)
	assert_gt(wrecked.size(), 2, "Hubo de varias clases para romper")


## El árbol que se cae (reportado por el grupo, 2026-12-30: tapaba al jugador). La copa se transparenta
## parada y también mientras cae, y el tronco caído tiene su dibujo.
func test_falling_tree_never_hides_anyone() -> void:
	await _start(COMIC_START.SEED)
	var look: ComicRoomLook = _run.comic_look
	var event := RoomEventFeature.new()
	event.kind = &"tree"
	event.height = 12.0
	event.position = Vector3(12, 0, 0)
	event.fall_dir = Vector3.LEFT
	_run._room_root.add_child(event)
	_run._enter_comic_look()
	look.set_on(true)
	var tree: Node3D = event.standing_piece()
	var crowns: Array = look.scenery.parts.filter(func(p: OccluderPart) -> bool: return p._host == tree)
	assert_eq(crowns.size(), 1, "La copa es una pieza que se transparenta")
	var crown: OccluderPart = crowns[0]
	for mesh: Node in tree.get_children():
		if mesh is MeshInstance3D and (mesh as MeshInstance3D).mesh is PrimitiveMesh:
			assert_false((mesh as MeshInstance3D).visible, "El dibujo viejo no se ve")
	var up_there: Vector3 = tree.global_transform * Vector3(0, 9.5, 0)
	var camera := up_there + Vector3(0, 10, 8)
	var behind := PackedVector3Array([up_there + (up_there - camera) * 0.8])
	assert_true(crown.covers(camera, behind), "Tapa al que está atrás")
	# Acostado: tapa en otro lado.
	tree.basis = Basis(Vector3.UP.cross(Vector3.LEFT), deg_to_rad(80.0))
	assert_false(crown.covers(camera, behind), "Ya no está ahí")
	var down_there: Vector3 = tree.global_transform * Vector3(0, 9.5, 0)
	camera = down_there + Vector3(0, 10, 8)
	assert_true(crown.covers(camera, PackedVector3Array([down_there + Vector3(0, -2.5, -2)])), "La sigue al caer")
	var before: int = look.scenery.parts.size()
	event._land()
	await wait_physics_frames(3)
	assert_true(crown.is_gone(), "El árbol parado ya no existe")
	assert_false(crown.covers(camera, behind))
	assert_gt(look.scenery.parts.size(), before, "El tronco caído también se transparenta")
	var trunk: RoomWall = null
	for wall: Node in _run._room_root.find_children("*", "RoomWall", true, false):
		if (wall as RoomWall).style == &"log":
			trunk = wall
	assert_not_null(trunk, "Queda un tronco, no una carreta")
	var drawn: MeshInstance3D = trunk.find_children("*", "MeshInstance3D", true, false)[0]
	assert_false(drawn.visible)
	look.set_on(false)
	assert_true(drawn.visible, "Con F5 se ve el del juego")
	_run._enter_comic_look()
	look.set_on(true)
	assert_true(look.shown, "Se puede volver a entrar con el árbol caído")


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


# --- Puertas ---

func _doors() -> Array[RoomDoor]:
	var result: Array[RoomDoor] = []
	for child: Node in _run._room_root.get_children():
		if child is RoomDoor and not child.is_queued_for_deletion():
			result.append(child)
	return result


func test_exit_doors_wait_closed_and_light_up() -> void:
	await _start(COMIC_START.SEED)
	_run.comic_look.set_on(true)
	var doors: Array[RoomDoor] = _doors()
	assert_eq(doors.size(), 2)
	# Los mismos premios que daba antes el sorteo del final, en el mismo lugar.
	var rewards: Array[int] = _run.roll_doors(RunState.room_rng(&"doors"))
	assert_eq([doors[0].reward, doors[1].reward], rewards)
	assert_eq([doors[0].position, doors[1].position], [Vector3(-7, 0, -12.5), Vector3(7, 0, -12.5)])
	for door: RoomDoor in doors:
		assert_false(door.is_open)
		assert_true(door._comic.visible, "Cerrada, pero se ve")
		assert_eq(door._comic.power, 0.0, "Apagada")
		assert_false(door._labels.visible, "Sin cartel durante la pelea")

	_run._show_doors()
	await wait_physics_frames(2)
	assert_false(doors[0]._ready_to_use, "Todavía se está prendiendo")
	await wait_seconds(RoomDoor.OPEN_TIME + 0.2)
	for door: RoomDoor in doors:
		assert_true(door.is_open and door._ready_to_use)
		assert_eq(door._comic.power, 1.0)
		assert_eq(door.position.y, 0.0)


func test_closed_door_cannot_be_used() -> void:
	await _start(COMIC_START.SEED)
	_run.comic_look.set_on(true)
	var door: RoomDoor = _doors()[0]
	_run.players[0].global_position = door.global_position + Vector3(0, 0, 1)
	await wait_physics_frames(3)
	assert_false(door._prompt.is_visible_in_tree())
	assert_false(door._prompt.visible)


## Con el aspecto actual es todo como siempre: nada a la vista hasta limpiar la sala.
func test_doors_in_the_current_look() -> void:
	await _start(COMIC_START.SEED)
	var door: RoomDoor = _doors()[0]
	assert_false(door._game_visual.visible)
	assert_false(door._comic.visible)
	_run._show_doors()
	assert_true(door._game_visual.visible)
	_run.comic_look.set_on(true)
	assert_true(door._comic.visible)
	assert_false(door._game_visual.visible)
	_run.comic_look.set_on(false)
	assert_false(door._comic.visible)
	assert_true(door._game_visual.visible)


func test_doors_have_no_collision() -> void:
	await _start(COMIC_START.SEED)
	_run.comic_look.set_on(true)
	assert_true(_doors()[0].find_children("*", "CollisionObject3D", true, false).is_empty())


func test_hidden_door_arrives_lit() -> void:
	await _start(COMIC_START.SEED)
	_run.comic_look.set_on(true)
	var parts: int = _run.get_node("Occlusion")._parts.size()
	var door: RoomDoor = _run._add_room_door(RoomKind.Type.TREASURE, Vector3.ZERO)
	assert_true(door._comic.visible)
	assert_gt(_run.get_node("Occlusion")._parts.size(), parts, "También se transparenta si tapa a alguien")
	await wait_seconds(RoomDoor.OPEN_TIME + 0.2)
	assert_eq(door._comic.power, 1.0)
	assert_almost_eq(door._comic.position.y, 0.0, 0.001)


func test_each_prize_has_its_color() -> void:
	var style: DoorStyle = ComicDoor.STYLE
	var seen: Array[Color] = []
	for reward: int in [RoomKind.Reward.ITEM, RoomKind.Reward.GOLD, RoomKind.Reward.CHALLENGE,
			RoomKind.Reward.SURPRISE, RoomKind.Reward.ELITE]:
		assert_false(seen.has(style.reward_color(reward)))
		seen.append(style.reward_color(reward))


## La última sala del stage tiene una sola puerta: la del boss.
func test_last_room_shows_only_the_boss_door() -> void:
	await _start(COMIC_START.SEED)
	RunState.scenario = _run.config.scenario_names.size() - 1
	RunState.room_index = _run.config.rooms_per_scenario - 1
	_run.build_room(RoomKind.Type.COMBAT)
	await wait_physics_frames(2)
	assert_eq(_doors().size(), 1)
	_run._show_boss_door()
	assert_eq(_doors().size(), 1, "Se abre esa, no aparece otra")
	assert_eq(_doors()[0].room_type, RoomKind.Type.BOSS)
	assert_true(_doors()[0].is_open)
