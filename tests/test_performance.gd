extends "res://tests/helpers/kit_test.gd"
## Los arreglos de fps (2026-12-31) no se tienen que notar: el destello sale en el momento, los
## enemigos en montón se animan a la velocidad de siempre y la interfaz se entera de los cambios.


func _actors() -> ComicActors:
	var actors := ComicActors.new()
	actors.style = ComicRoomLook.STYLE
	add_child_autofree(actors)
	return actors


func _enemies(count: int) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for i: int in count:
		var enemy: Enemy = load("res://scenes/enemies/talinorteano_cegado.tscn").instantiate()
		enemy.position = Vector3(i * 2.0, 0, 0)
		add_child_autofree(enemy)
		enemy.set_physics_process(false)
		out.append(enemy)
	return out


func _skin_of(actors: ComicActors, enemy: Enemy) -> ComicActors.ActorSkin:
	return actors._skins[enemy._flash_materials[0]]


func test_hit_flash_shows_right_away_even_if_it_was_resting() -> void:
	RunState.start_run(1)
	var enemies: Array[Enemy] = _enemies(5)
	var actors: ComicActors = _actors()
	actors.set_active(true)
	await wait_process_frames(ComicActors.AWAKE_FRAMES + 10)
	for enemy: Enemy in enemies:
		assert_lt(_skin_of(actors, enemy).awake_until, Engine.get_process_frames(), "Quieto, descansa")
		enemy.flash()
	actors._process(0.0)
	for enemy: Enemy in enemies:
		assert_gt(_skin_of(actors, enemy).flash, 0.0, "El destello se ve en el mismo cuadro")
	await wait_seconds(Balance.combat.flash_duration + 0.2)
	for enemy: Enemy in enemies:
		assert_eq(_skin_of(actors, enemy).flash, 0.0, "Y se apaga")


func test_a_quiet_color_change_arrives_in_a_few_frames() -> void:
	RunState.start_run(1)
	var enemy: Enemy = _enemies(1)[0]
	var actors: ComicActors = _actors()
	actors.set_active(true)
	await wait_process_frames(ComicActors.AWAKE_FRAMES + 10)
	enemy._flash_materials[0].albedo_color = Color(0.1, 0.2, 0.3)
	await wait_process_frames(ComicActors.REST_TURNS + 1)
	assert_eq(_skin_of(actors, enemy).albedo, Color(0.1, 0.2, 0.3))


func test_a_crowd_moves_at_the_same_speed() -> void:
	RunState.start_run(1)
	var enemies: Array[Enemy] = _enemies(EnemyModel.CROWD + 6)
	for enemy: Enemy in enemies:
		enemy.model._play("Idle", 1.0, true)
		enemy.model._pending = 0.0
	var advanced: int = 0
	var last: float = 0.0
	var spent: float = 0.0
	for i: int in 30:
		for enemy: Enemy in enemies:
			enemy.model._process(1.0 / 60.0)
		spent += 1.0 / 60.0
		var now: float = enemies[0].model._anim.current_animation_position
		advanced += int(now != last)
		last = now
	assert_between(advanced, 14, 16, "Uno sí y uno no")
	for enemy: Enemy in enemies:
		assert_almost_eq(enemy.model._anim.current_animation_position, spent, 0.04)


func test_a_few_enemies_are_animated_every_frame() -> void:
	RunState.start_run(1)
	var model: EnemyModel = _enemies(2)[0].model
	for i: int in 3:
		model._process(0.01)
		assert_eq(model._pending, 0.0)


func test_hidden_transformation_rests_until_it_is_used() -> void:
	RunState.start_run(1)
	var tali: PlayerCharacter = make_player(&"tali")
	var normal: PlayerModel = tali.model
	var fury: PlayerModel = tali._models[&"furia"]
	assert_false(fury._anim.active)
	tali.set_model_variant(&"furia")
	assert_true(fury._anim.active, "La bestia se mueve")
	assert_false(normal._anim.active)
	tali.set_model_variant(&"")
	assert_true(normal._anim.active)
	assert_false(fury._anim.active)


func test_health_bar_wakes_up_with_each_hit() -> void:
	RunState.start_run(1)
	var enemy: Enemy = _enemies(1)[0]
	var bar := HealthBar3D.new()
	enemy.add_child(bar)
	bar.setup(enemy)
	assert_false(bar.is_processing())
	bar.reveal()
	assert_true(bar.visible and bar.is_processing())
	bar._process(HealthBar3D.VISIBLE_TIME + 0.1)
	assert_false(bar.visible or bar.is_processing(), "Pasado el rato se esconde y descansa")
	bar.reveal()
	assert_true(bar.visible and bar.is_processing())


func test_hud_is_redrawn_only_when_something_changed() -> void:
	RunState.start_run(1)
	var tali: PlayerCharacter = make_player(&"tali")
	var hud: CanvasLayer = load("res://scenes/ui/hud.tscn").instantiate()
	add_child_autofree(hud)
	await wait_process_frames(5)
	var health: Control = hud._panels[0].health
	watch_signals(health)
	await wait_process_frames(10)
	assert_signal_emit_count(health, "draw", 0, "Nada cambió")
	tali.health.current -= 30.0
	await wait_process_frames(3)
	assert_signal_emit_count(health, "draw", 1, "Bajó la vida")
	assert_string_starts_with(health.label, str(roundi(tali.health.current)))
