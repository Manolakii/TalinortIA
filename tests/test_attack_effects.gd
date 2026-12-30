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


func test_other_characters_keep_the_common_effects() -> void:
	for id: StringName in [&"tali", &"croco", &"agucci", &"pipo", &"champaka"]:
		assert_null(Balance.get_character(id).effect_style, str(id))
