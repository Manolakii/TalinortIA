extends "res://tests/helpers/kit_test.gd"
## Efectos de golpe (2026-12-29): son solo dibujo, tienen topes, no usan el naranja de los avisos y la
## micro pausa y la sacudida quedan para los golpes fuertes.

var _effects: HitEffects
var _kit: MaestroKit
var _shakes: int = 0


func before_each() -> void:
	RunState.start_run(1)
	_effects = HitEffects.new()
	add_child_autofree(_effects)
	make_player(&"maestro")
	_kit = _player.kit as MaestroKit
	_player.aim_direction = Vector3.FORWARD
	_shakes = 0
	Events.camera_shake_requested.connect(_on_shake)


func after_each() -> void:
	Events.camera_shake_requested.disconnect(_on_shake)


func _on_shake(_amount: float) -> void:
	_shakes += 1


func _visible(pieces: Array) -> int:
	return pieces.filter(func(piece: Variant) -> bool: return piece.node.visible).size()


func test_common_hits_have_no_pause_nor_shake() -> void:
	var enemy := enemy_at(Vector3(0, 0, -1.5), 5000.0)
	_kit._staff_hit(0)
	assert_eq(enemy.hitstop_left, 0.0, "Sin micro pausa para el enemigo")
	assert_eq(_player.hitstop_left, 0.0, "Ni para el Maestro")
	assert_eq(_shakes, 0, "Ni sacudida")


func test_strong_hits_pause_and_shake() -> void:
	var enemy := enemy_at(Vector3(0, 0, -1.5), 5000.0)
	_kit._staff_hit(3)
	assert_almost_eq(enemy.hitstop_left, Balance.combat.hitstop_heavy, 0.001)
	assert_almost_eq(_player.hitstop_left, Balance.combat.hitstop_heavy, 0.001)
	assert_eq(_shakes, 1)


func test_missing_does_not_shake() -> void:
	_kit._staff_hit(3)
	assert_eq(_shakes, 0)
	assert_eq(_player.hitstop_left, 0.0)


func test_combo_keeps_the_same_rhythm() -> void:
	enemy_at(Vector3(0, 0, -1.5), 5000.0)
	hold(PlayerInput.Action.ATTACK)
	var hits: Array[int] = []
	var last: int = _kit._combo_index
	for frame: int in 120:
		_player._physics_process(DT)
		if _kit._combo_index != last:
			last = _kit._combo_index
			hits.append(frame)
	var expected: float = (_kit.kd.staff_step_durations[0] + Balance.combat.hitstop_light) / DT
	assert_almost_eq(float(hits[1] - hits[0]), expected, 2.0, "Lo que dura el golpe más la pausa que tenía antes")


func test_impacts_have_a_limit_when_many_are_hit() -> void:
	for i: int in 8:
		enemy_at(Vector3(sin(i * TAU / 8.0), 0, cos(i * TAU / 8.0)) * 1.5, 5000.0)
	_kit._staff_hit(4)
	var fx: AttackEffects = _effects.attack_effects
	assert_eq(_visible(fx._stars), AttackEffects.LIMITS.max_flashes, "Destellos")
	assert_eq(_visible(fx._marks), AttackEffects.LIMITS.max_marks, "Marcas en el piso")
	assert_eq(_visible(fx._arcs), 1)


func test_arc_uses_the_real_reach_of_the_attack() -> void:
	_kit._staff_hit(0)
	var arc: AttackEffects.Piece = _effects.attack_effects._arcs.filter(
			func(piece: AttackEffects.Piece) -> bool: return piece.node.visible)[0]
	assert_almost_eq(arc.node.scale.x, _kit.kd.staff_range, 0.001)
	assert_eq(arc.material.get_shader_parameter("angle_deg"), _kit.kd.staff_angle_deg)


func test_effects_turn_off_by_themselves_and_reuse_nodes() -> void:
	var enemy := enemy_at(Vector3(0, 0, -1.5), 50000.0)
	var fx: AttackEffects = _effects.attack_effects
	var nodes: int = fx.get_child_count()
	for i: int in 60:
		_kit._staff_hit(i % 5)
	AttackEffects.fly(_player, _player.effect_style(), Vector3.UP, enemy, Color.GREEN)
	assert_eq(fx.get_child_count(), nodes, "No crea nodos en plena pelea")
	for i: int in 90:
		fx._process(DT)
	assert_eq(_visible(fx._arcs) + _visible(fx._stars) + _visible(fx._marks), 0)
	assert_eq(fx._flights.size(), 0)


func test_no_player_colour_looks_like_a_warning() -> void:
	var limits: EffectLimits = AttackEffects.LIMITS
	var colors: Array = MaestroKit.KANJI_COLORS.duplicate()
	colors.append_array(Balance.player_slots.colors)
	colors.append_array([Color(1.0, 0.45, 0.02), Color(1.0, 0.3, 0.1), Color(1.0, 0.6, 0.1)])
	for color: Color in colors:
		var safe: Color = limits.safe_color(color)
		var hue: float = safe.h * 360.0
		if hue > 180.0:
			hue -= 360.0
		assert_false(safe.s >= 0.35 and hue > limits.warning_hue_from + 0.5 and hue < limits.warning_hue_to - 0.5,
				"%s queda en el naranja de los avisos" % color)
	assert_eq(limits.safe_color(Color(0.3, 0.6, 1.0)), Color(0.3, 0.6, 1.0), "El azul no se toca")


func test_warnings_are_drawn_over_the_effects() -> void:
	var warning := Telegraph.new()
	add_child_autofree(warning)
	for arc: AttackEffects.Piece in _effects.attack_effects._arcs:
		assert_lt(arc.material.render_priority, warning._material.render_priority)


func test_more_players_means_less_brightness() -> void:
	var limits: EffectLimits = AttackEffects.LIMITS
	for players: int in range(2, 5):
		assert_lt(limits.brightness(players), limits.brightness(players - 1))


func test_thrown_glow_spins_the_projectile_and_leaves_a_trail() -> void:
	var projectile := Node3D.new()
	var blade := Node3D.new()
	projectile.add_child(blade)
	add_child_autofree(projectile)
	var glow: ThrownGlow = ThrownGlow.dress(projectile, blade, _player.effect_style(), Color.RED)
	glow._process(DT)
	assert_ne(blade.rotation.y, 0.0, "Gira")
	assert_true(glow.trail.is_busy(), "Deja estela")


# --- Los demás personajes ---

func _use(id: StringName) -> CharacterKit:
	_player.free()
	make_player(id)
	_player.aim_direction = Vector3.FORWARD
	return _player.kit


func test_every_character_has_its_style() -> void:
	for id: StringName in [&"maestro", &"tali", &"croco", &"agucci", &"pipo", &"champaka"]:
		assert_not_null(Balance.get_character(id).effect_style, str(id))


func test_tali_only_the_third_claw_is_strong() -> void:
	var kit := _use(&"tali") as TaliKit
	var enemy := enemy_at(Vector3(0, 0, -1.5), 5000.0)
	kit._claw_hit(0)
	assert_eq(_shakes, 0)
	assert_eq(enemy.hitstop_left + _player.hitstop_left, 0.0)
	kit._claw_hit(2)
	assert_eq(_shakes, 1)
	assert_almost_eq(_player.hitstop_left, Balance.combat.hitstop_heavy, 0.001)


func test_croco_does_not_shake_on_every_shot() -> void:
	var kit := _use(&"croco") as CrocoKit
	for mode: CrocoKit.Mode in [CrocoKit.Mode.SHOTGUN, CrocoKit.Mode.PISTOL, CrocoKit.Mode.RIFLE]:
		kit.mode = mode
		kit._fire()
	assert_eq(_shakes, 0, "Disparar no sacude")
	enemy_at(Vector3(0, 0, -3), 5000.0)
	kit._charge = kit._full_charge()
	kit._fire_contract()
	assert_eq(_shakes, 1, "El Contrato sí")


func test_agucci_kick_is_strong_and_cuts_are_not() -> void:
	var kit := _use(&"agucci") as AgucciKit
	var enemy := enemy_at(Vector3(0, 0, -1.5), 5000.0)
	enemy.facing = Vector3.BACK  # de frente: sin crítico por la espalda
	kit._cut(0)
	assert_eq(_shakes, 0)
	assert_eq(_player.hitstop_left, 0.0)
	kit._kick()
	assert_eq(_shakes, 1)


func test_champaka_clap_is_strong_and_swipe_is_not() -> void:
	var kit := _use(&"champaka") as ChampakaKit
	enemy_at(Vector3(0, 0, -1.5), 5000.0)
	kit._swipe()
	assert_eq(_shakes, 0)
	kit._clap()
	assert_eq(_shakes, 1)
	assert_gt(_visible(_effects.attack_effects._rings), 0, "Onda del Aplauso")


func test_common_melee_hits_keep_the_rhythm_in_every_kit() -> void:
	for id: StringName in [&"tali", &"agucci", &"champaka"]:
		var kit: CharacterKit = _use(id)
		_player.start_action(0.3)
		var before: float = _player._action_time
		kit.feel_hit(false, 0.045)
		kit.feel_hit(false, 0.045)
		var frames: float = 3.0 / Engine.physics_ticks_per_second
		assert_almost_eq(kit._rhythm_pause, frames, 0.001, "%s: los cuadros que se congelaba, una sola vez" % id)
		assert_almost_eq(_player._action_time - before, frames, 0.001)


func test_shots_have_a_tail_and_enemy_shots_do_not() -> void:
	var kit := _use(&"pipo") as PipoKit
	kit._fire()
	var shot: ProjectilePool.Shot = kit._bolts._shots[0]
	assert_true(shot.comet.visible)
	for i: int in 10:
		kit._bolts._physics_process(DT)
	assert_almost_eq(shot.comet.global_basis.x.length(), _player.data.effect_style.shot_tail, 0.01)
	for i: int in 120:
		kit._bolts._physics_process(DT)
	assert_false(shot.comet.visible, "Se apaga sola")
	var enemy := enemy_at(Vector3(20, 0, 20))
	assert_null(enemy.enemy_projectiles().glow)


func test_burst_and_beam_use_the_real_size_and_do_not_create_nodes() -> void:
	var fx: AttackEffects = _effects.attack_effects
	var nodes: int = fx.get_child_count()
	for i: int in 40:
		AttackEffects.burst(_player, _player.effect_style(), Vector3.ZERO, 3.0, Color.RED, true)
		AttackEffects.beam(_player, _player.effect_style(), Vector3.UP, Vector3.DOWN, 14.0, 1.0, Color.RED, true)
	assert_eq(fx.get_child_count(), nodes)
	assert_almost_eq(fx._rings[0].node.scale.x, 3.0, 0.001)
	assert_almost_eq(fx._beams[0].node.global_basis.x.length(), 14.0, 0.001, "También para abajo")
	for i: int in 90:
		fx._process(DT)
	assert_eq(_visible(fx._rings) + _visible(fx._beams), 0)
