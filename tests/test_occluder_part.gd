extends GutTest
## Partes del escenario que se transparentan cuando tapan a alguien (OccluderPart).

const CAMERA := Vector3(0, 20, 14)
const STEP := 1.0 / 60.0


func _rock() -> OccluderPart:
	var part := OccluderPart.new()
	part.add_ellipsoid(Transform3D.IDENTITY, Vector3(1.5, 1.9, 1.1))
	return part


func _run(part: OccluderPart, covering: bool, seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		if covering:
			part.set_covering(true)
		part.update(STEP)


func test_covers_only_what_is_behind() -> void:
	var rock: OccluderPart = _rock()
	assert_true(rock.covers(CAMERA, [Vector3(0, 0.3, -1.5)]), "justo detrás")
	assert_false(rock.covers(CAMERA, [Vector3(0, 0.3, 2.5)]), "adelante")
	assert_false(rock.covers(CAMERA, [Vector3(4, 0.3, -1.5)]), "al costado")
	assert_false(rock.covers(CAMERA, []), "sin nadie")


func test_wall_section_covers_only_its_stretch() -> void:
	var left := OccluderPart.new()
	left.add_box(AABB(Vector3(-2.5, 0, -0.5), Vector3(2.5, 3, 1)))
	var right := OccluderPart.new()
	right.add_box(AABB(Vector3(2.5, 0, -0.5), Vector3(2.5, 3, 1)))
	var behind: PackedVector3Array = [Vector3(-1.2, 0.5, -1.4)]
	assert_true(left.covers(CAMERA, behind))
	assert_false(right.covers(CAMERA, behind))


func test_fade_takes_a_fifth_of_a_second() -> void:
	var rock: OccluderPart = _rock()
	_run(rock, true, 0.1)
	assert_almost_eq(rock.fade, 0.5, 0.05)
	_run(rock, true, 0.12)
	assert_eq(rock.fade, 1.0)
	_run(rock, false, OccluderPart.HOLD_TIME + OccluderPart.FADE_TIME + 0.05)
	assert_eq(rock.fade, 0.0)


func test_does_not_flicker_on_the_edge() -> void:
	var rock: OccluderPart = _rock()
	_run(rock, true, 0.3)
	for i: int in 120:
		# Tapa sí, tapa no, cada cinco cuadros.
		rock.set_covering((i / 5) % 2 == 0)
		rock.update(STEP)
		assert_eq(rock.fade, 1.0)
		if rock.fade < 1.0:
			return


func test_edge_is_wider_while_it_covers() -> void:
	var rock: OccluderPart = _rock()
	var edge := Vector3(1.6, 0.0, 0.0)
	assert_false(rock.covers(CAMERA, [edge]))
	rock.set_covering(true)
	assert_true(rock.covers(CAMERA, [edge]))


func test_swaps_material_and_goes_back() -> void:
	var rock: OccluderPart = _rock()
	var mesh := autofree(MeshInstance3D.new()) as MeshInstance3D
	var solid := StandardMaterial3D.new()
	var clear := StandardMaterial3D.new()
	mesh.material_override = solid
	rock.add_geometry(mesh, clear)
	_run(rock, true, 0.3)
	assert_eq(mesh.material_override, clear)
	assert_almost_eq(mesh.transparency, OccluderPart.FADED, 0.001)
	rock.reset()
	assert_eq(mesh.material_override, solid)
	assert_eq(mesh.transparency, 0.0)


func test_telegraph_points_are_inside_the_warning() -> void:
	var warning := Telegraph.new()
	add_child_autofree(warning)
	warning.rotation.y = 0.7
	warning.show_sector(4.0, 80.0, 1.0)
	for point: Vector3 in warning.sample_points():
		assert_true(warning.contains(point, 0.05))
	warning.show_rect(9.0, 1.4, 1.0)
	assert_gt(warning.sample_points().size(), 20)
	for point: Vector3 in warning.sample_points():
		assert_true(warning.contains(point, 0.05))


func test_off_screen_parts_are_skipped() -> void:
	var camera := Camera3D.new()
	add_child_autofree(camera)
	camera.fov = 32.0
	camera.look_at_from_position(CAMERA, Vector3.ZERO)
	var frustum: Array[Plane] = camera.get_frustum()
	assert_true(_rock().is_on_screen(frustum), "en el medio del cuadro")
	var far := OccluderPart.new()
	far.add_box(AABB(Vector3(-60, 0, -0.5), Vector3(2.5, 3, 1)))
	assert_false(far.is_on_screen(frustum), "muy a la izquierda")
