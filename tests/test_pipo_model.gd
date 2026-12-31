extends "res://tests/helpers/kit_test.gd"
## El modelo del General Pipo, con su arma, y el de su torreta (2026-12-30).

const PIPO: CharacterData = preload("res://data/characters/pipo.tres")
const MOVES: Array[StringName] = [&"Idle", &"Walk", &"Run", &"Shoot", &"Dodge", &"Deploy", &"Order", &"Down", &"Relax"]


func _model() -> PlayerModel:
	var model := PlayerModel.new()
	add_child_autofree(model)
	assert_true(model.setup(PIPO.model_path, PIPO.model_height), "Carga su modelo")
	return model


func test_has_every_animation_and_texture() -> void:
	var model: PlayerModel = _model()
	for animation: StringName in MOVES:
		assert_true(model.has_animation(animation), "Falta %s" % animation)
	assert_not_null(model.materials[0].albedo_texture, "Con su textura pintada")


func test_weapon_lights_up_with_the_streak() -> void:
	var glow := PipoGunGlow.new()
	assert_true(glow.setup(_model()), "Encuentra las bobinas del arma")
	assert_eq(glow._bolts.size(), 2, "Los dos juegos de rayos")
	assert_not_null(glow._light, "La luz cuelga del arma")
	glow.update(0.0, 1.0)
	var dark: float = glow._energy[0].emission_energy_multiplier * glow._energy[0].emission.get_luminance()
	glow.update(1.0, 1.0)
	assert_gt(glow._energy[0].emission_energy_multiplier * glow._energy[0].emission.get_luminance(), dark, "Con la racha brilla más")


## En la cabaña Pipo está descansando, sin el arma en la mano.
func test_weapon_can_be_put_away() -> void:
	var model: PlayerModel = _model()
	model.hide_part("Pipo_Arma")
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.name.contains("Arma"):
			assert_false(mesh.is_visible_in_tree(), "%s queda guardada" % mesh.name)


## La mano tiene que acompañar al arma en todas las animaciones: el puño no se separa del mango.
func test_gun_never_leaves_the_hand() -> void:
	var model: PlayerModel = _model()
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var hand: int = skeleton.find_bone("hand.R")
	var grip: int = skeleton.find_bone("grip")
	assert_gt(mini(hand, grip), -1)
	for animation: StringName in MOVES:
		model._anim.play(animation)
		for step: int in 5:
			model._anim.seek(model._anim.current_animation_length * step / 4.0, true)
			var gap: float = skeleton.get_bone_global_pose(hand).origin.distance_to(skeleton.get_bone_global_pose(grip).origin)
			assert_lt(gap * model.find_children("*", "Skeleton3D", true, false)[0].global_basis.x.length(), 0.2, "%s: el arma sigue en la mano" % animation)


func test_turret_turns_its_head_and_tints_its_lens() -> void:
	var kit: PipoKitData = load("res://data/kits/pipo.tres")
	var turret := TurretModel.new()
	add_child_autofree(turret)
	assert_true(turret.setup_turret(kit.turret_model_path, kit.turret_model_height, Color.RED))
	for animation: StringName in [&"Idle", &"Shoot", &"Walk", &"Deploy", &"Down"]:
		assert_true(turret.has_animation(animation), "Falta %s" % animation)
	var lens: Array = turret.materials.filter(func(m: StandardMaterial3D) -> bool: return m.resource_name.begins_with("Torreta_Lente"))
	assert_eq(lens.size(), 1, "Tiene lente")
	assert_eq((lens[0] as StandardMaterial3D).emission, Color.RED, "Con el color que se le pide")
	# El caño apunta para donde se le dice, no solo gira la cabeza.
	for yaw: float in [0.0, 1.2, -2.0]:
		turret.aim(yaw)
		turret.skeleton.force_update_all_bone_transforms()
		var tip: Vector3 = _farthest_of(turret.skeleton, "barrel") - turret.global_position
		tip.y = 0.0
		assert_gt(tip.normalized().dot(Vector3(-sin(yaw), 0.0, -cos(yaw))), 0.9, "Con %.1f el caño apunta ahí" % yaw)
		assert_gt(tip.length(), 0.4, "Y sobresale")


## El punto más alejado del eje entre los que se mueven con ese hueso, con la pose actual.
func _farthest_of(skeleton: Skeleton3D, bone: String) -> Vector3:
	var best := Vector3.ZERO
	var index: int = skeleton.find_bone(bone)
	for mesh: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
		var bind: int = -1
		for i: int in mesh.skin.get_bind_count():
			if mesh.skin.get_bind_name(i) == bone or mesh.skin.get_bind_bone(i) == index:
				bind = i
		var move: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(index) * mesh.skin.get_bind_pose(bind)
		for surface: int in mesh.mesh.get_surface_count():
			var arrays: Array = mesh.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var per_point: int = arrays[Mesh.ARRAY_BONES].size() / points.size()
			for i: int in points.size():
				if arrays[Mesh.ARRAY_BONES][i * per_point] == bind and arrays[Mesh.ARRAY_WEIGHTS][i * per_point] > 0.9:
					var at: Vector3 = move * points[i]
					if Vector2(at.x, at.z).length() > Vector2(best.x, best.z).length():
						best = at
	return best
