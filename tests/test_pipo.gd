extends "res://tests/helpers/kit_test.gd"
## Kit del General Pipo.

var _kit: PipoKit


func before_each() -> void:
	RunState.start_run(1)
	make_player(&"pipo")
	_kit = _player.kit as PipoKit
	_kit.kd = _kit.kd.duplicate()
	_kit.kd.cone_crit_chance = 0.0  # sin azar en los números
	_player.aim_direction = Vector3.FORWARD


func _pump(frames: int, extra: Array = []) -> void:
	step(frames, [_kit._bolts] + extra)


func _enemy_hit(amount: float, from: Vector3) -> DamageInfo:
	var info := DamageInfo.new()
	info.amount = amount
	info.attacker_team = DamageInfo.Team.ENEMIES
	info.origin = from
	return info


func test_streak_grows_with_hits_and_resets_on_miss() -> void:
	var enemy := enemy_at(Vector3(0, 0, -6), 1000.0)
	_slot.input._held[PlayerInput.Action.ATTACK] = true
	_pump(30)
	assert_almost_eq(1000.0 - enemy.health.current, 24.0, 0.01, "Primer tiro: 24, sin racha")
	assert_eq(_kit.streak, 1)
	_pump(42)
	assert_almost_eq(1000.0 - enemy.health.current, 24.0 + 24.0 * 1.05, 0.01, "Segundo tiro: +5%")
	_slot.input._held[PlayerInput.Action.ATTACK] = false
	_kit._on_bolt_missed(Vector3.ZERO)
	assert_eq(_kit.streak, 0, "Un tiro que falla corta la racha")


func test_streak_has_a_cap() -> void:
	_kit.streak = 40
	assert_almost_eq(_kit.streak_bonus(), 0.5, 0.001, "Tope: +50% del daño base")
	RunState.add_upgrade(0, &"pipo_racha_alta")
	assert_almost_eq(_kit.streak_bonus(), 0.7, 0.001, "Racha de veterano Lv 1: +70%")
	RunState.add_upgrade(0, &"pipo_racha_alta")
	RunState.add_upgrade(0, &"pipo_racha_alta")
	assert_almost_eq(_kit.streak_bonus(), 1.2, 0.001, "Lv 3: +120%")


func test_missing_with_steady_pulse_halves_the_streak() -> void:
	RunState.add_upgrade(0, &"pipo_racha_firme")
	RunState.add_upgrade(0, &"pipo_racha_firme")
	_kit.streak = 8
	_kit._on_bolt_missed(Vector3.ZERO)
	assert_eq(_kit.streak, 4, "Lv 2: conserva la mitad")


func test_blind_spot_on_the_left() -> void:
	var start: float = _player.health.current
	_player.receive_hit(_enemy_hit(10.0, Vector3(-3, 0, 0)))
	assert_almost_eq(start - _player.health.current, 11.5, 0.01, "Desde la izquierda: +15%")
	_player.health._invulnerable_left = 0.0
	var mid: float = _player.health.current
	_player.receive_hit(_enemy_hit(10.0, Vector3(3, 0, 0)))
	assert_almost_eq(mid - _player.health.current, 10.0, 0.01, "Desde la derecha: normal")


func test_turret_deploys_and_caps_at_two() -> void:
	for i: int in 3:
		_kit.turret_cooldown.refill()
		_player.end_action()
		press(PlayerInput.Action.ABILITY)
		_pump(1)
		release(PlayerInput.Action.ABILITY)
		_pump(25)
	assert_eq(_kit.turrets.size(), 2, "Máximo 2 torretas: la más vieja se desarma")


func test_turret_shoots_what_pipo_is_hitting() -> void:
	var near := enemy_at(Vector3(0, 0, -3), 1000.0)
	var marked := enemy_at(Vector3(4, 0, -6), 1000.0)
	_kit.last_target = marked
	press(PlayerInput.Action.ABILITY)
	_pump(1)
	var turret: PipoTurret = _kit.turrets[0]
	for i: int in 40:
		turret._physics_process(DT)
	assert_eq(near.health.current, 1000.0, "No le tira al más cercano")
	assert_lt(marked.health.current, 1000.0, "Le tira al que viene acertando Pipo")


func test_yole_walking_turrets_follow_pipo() -> void:
	RunState.add_upgrade(0, &"pipo_torretas_patas")
	press(PlayerInput.Action.ABILITY)
	_pump(1)
	release(PlayerInput.Action.ABILITY)
	var turret: PipoTurret = _kit.turrets[0]
	_player.global_position = Vector3(10, 0, 0)
	for i: int in 120:
		turret._physics_process(DT)
	assert_lt(turret.global_position.distance_to(_player.global_position), 3.5, "Lo sigue")


func test_retreat_leaves_mine_that_explodes() -> void:
	press(PlayerInput.Action.DODGE)
	_pump(1)
	var mine: PipoMine = null
	for child: Node in get_children():
		if child is PipoMine:
			mine = child
	assert_not_null(mine, "El repliegue deja una mina")
	assert_gt(_player.global_position.z, 0.0, "Salta hacia atrás (al revés de donde apunta)")
	var enemy := enemy_at(mine.global_position + Vector3(0.5, 0, 0), 1000.0)
	for i: int in 40:
		if is_instance_valid(mine):
			mine._physics_process(DT)
	assert_almost_eq(1000.0 - enemy.health.current, 50.0, 0.01, "Mina: 50")


func test_bombard_impact() -> void:
	var enemy := enemy_at(Vector3(0, 0, -8), 1000.0)
	_kit._impact(Vector3(0, 0, -8))
	assert_almost_eq(1000.0 - enemy.health.current, 90.0, 0.01, "Cada impacto: 90")


func test_cabin_easter_egg_gives_crown_to_pipo() -> void:
	var cabin := PipoCabin.new()
	add_child_autofree(cabin)
	cabin._physics_process(DT)
	assert_false(cabin._pipo.visible, "Con Pipo en el equipo, el Pipo de la cabaña no está")
	watch_signals(cabin)
	cabin.open_secret_door()
	assert_not_null(cabin._leader, "Adentro está el Líder Supremo")
	cabin.give_crown()
	assert_true(RunState.has_special(0, &"corona_lider"), "Le da la corona al jugador Pipo")
	assert_signal_emitted(cabin, "resolved")


func test_upgrades_change_numbers() -> void:
	assert_eq(_kit.max_turrets(), 2)
	RunState.add_upgrade(0, &"pipo_torreta_extra")
	assert_eq(_kit.max_turrets(), 3)


func test_turret_uses_its_model_and_aims_the_barrel() -> void:
	var enemy := enemy_at(Vector3(5, 0, 0), 1000.0)
	press(PlayerInput.Action.ABILITY)
	_pump(1)
	var turret: PipoTurret = _kit.turrets[0]
	assert_not_null(turret._model, "La torreta carga su modelo de prueba")
	for animation: StringName in [&"Idle", &"Walk", &"Shoot", &"Deploy", &"Down"]:
		assert_true(turret._model.has_animation(animation), "Tiene %s" % animation)
	assert_eq(turret._model._current, "Deploy", "Se despliega al aparecer")
	for i: int in 60:
		turret._physics_process(DT)
	var skeleton: Skeleton3D = turret._model.skeleton
	var barrel: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("barrel"))
	var pointing: Vector3 = barrel.basis.y
	pointing.y = 0.0
	var to_enemy: Vector3 = enemy.global_position - turret.global_position
	to_enemy.y = 0.0
	assert_gt(pointing.normalized().dot(to_enemy.normalized()), 0.9, "El cañón apunta al enemigo")
	assert_true(turret._model._overlay.is_playing(), "Dispara con la capa de arriba")
	turret.dismantle()
	assert_eq(turret._model._current, "Down", "Se desarma con su animación")


func test_the_gun_charges_up_with_the_streak() -> void:
	_kit._tick(DT)
	var glow: PipoGunGlow = _kit.gun_glow
	assert_not_null(glow, "El arma del modelo tiene la carga")
	assert_false(glow._bolts.is_empty(), "Tiene rayos")
	for i: int in 60:
		_kit._tick(DT)
	assert_eq(glow._energy[0].emission_energy_multiplier, 0.0, "Sin racha, apagada")
	_kit.streak = 100
	var bolts_seen: bool = false
	for i: int in 90:
		_kit._tick(DT)
		for material: StandardMaterial3D in glow._bolts:
			bolts_seen = bolts_seen or material.albedo_color.a > 0.5
	assert_almost_eq(glow.level, 1.0, 0.01, "Con la racha llena, cargada del todo")
	assert_gt(glow._energy[0].emission_energy_multiplier, 2.0, "Las bobinas brillan")
	assert_true(bolts_seen, "Saltan rayos")


# --- Tablas del grupo (2026-12-03) ---

func test_bomb_turrets_explode_when_broken() -> void:
	var kit := _player.kit as PipoKit
	RunState.add_upgrade(0, &"pipo_repliegue_largo")
	var turret := PipoTurret.new()
	add_child_autofree(turret)
	turret.global_position = Vector3(0, 0, -3)
	turret.setup(kit)
	var enemy := enemy_at(Vector3(0, 0, -4), 1000.0)
	var kill := DamageInfo.new()
	kill.amount = 99999.0
	kill.attacker_team = DamageInfo.Team.ENEMIES
	turret.health.apply_damage(kill)
	assert_lt(enemy.health.current, 1000.0, "La torreta explota al romperse")
