extends "res://tests/helpers/kit_test.gd"
## Salas nuevas (2026-12-09): puestos que se rompen, telarañas, árbol vigía gigante y sombras.

var _holder: Node3D


func before_each() -> void:
	RunState.start_run(9)
	make_player(&"croco")
	_holder = Node3D.new()
	add_child(_holder)


func after_each() -> void:
	if is_instance_valid(_holder):
		_holder.free()


func _hit() -> DamageInfo:
	var info := DamageInfo.new()
	info.attacker = _player
	info.attacker_team = DamageInfo.Team.PLAYERS
	info.amount = 10.0
	return info


func test_stall_breaks_after_some_hits_and_leaves_rich_vases() -> void:
	var stall := RoomStall.new()
	_holder.add_child(stall)
	for i: int in stall.hits_needed - 1:
		assert_true(stall.receive_hit(_hit()))
	assert_eq(stall.collision_layer, 512, "Todavía choca")
	stall.receive_hit(_hit())
	assert_eq(stall.collision_layer, 0, "Roto: ya no choca")
	await get_tree().process_frame
	var vases: Array = _holder.find_children("*", "Vase", true, false)
	assert_eq(vases.size(), stall.vases)
	for vase: Vase in vases:
		assert_true(vase.rich, "Las vasijas del puesto siempre traen oro")


func test_enemies_cannot_break_stalls() -> void:
	var stall := RoomStall.new()
	_holder.add_child(stall)
	var info := _hit()
	info.attacker_team = DamageInfo.Team.ENEMIES
	assert_false(stall.receive_hit(info))


func test_web_slows_and_tears() -> void:
	var web := RoomWeb.new()
	web.radius = 3.0
	_holder.add_child(web)
	_player.global_position = Vector3(1, 0, 1)
	web._physics_process(1.0)
	assert_true(_player.status.has(StatusEffects.SLOW), "La telaraña frena")
	for i: int in web.hits_needed:
		web.receive_hit(_hit())
	assert_false(web.contains(Vector3(1, 0, 1)), "Rota ya no frena")


func test_giant_eye_does_not_see_you_in_the_shade() -> void:
	var eye := RoomProp.new()
	eye.kind = &"giant_eye"
	_holder.add_child(eye)
	var shade := RoomProp.new()
	shade.kind = &"shade"
	shade.position = Vector3(6, 0, 0)
	_holder.add_child(shade)
	watch_signals(eye)
	_player.global_position = Vector3(6.5, 0, 0)
	for i: int in 120:
		eye._physics_process(1.0 / 30.0)
	assert_signal_not_emitted(eye, "alarm", "En la sombra no te ve")
	_player.global_position = Vector3(10, 0, 0)
	for i: int in 60:
		eye._physics_process(1.0 / 30.0)
	assert_signal_emit_count(eye, "alarm", 1, "Fuera de la sombra, alarma")
	assert_false(eye._done, "El gigante puede volver a dar la alarma")
