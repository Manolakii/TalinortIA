extends GutTest
## Yole Sajor, el NPC del mercado negro (modelo de prueba del 2026-12-06).

const SCENE := preload("res://scenes/hub/yole_sajor.tscn")


func _make() -> YoleSajor:
	var yole: YoleSajor = SCENE.instantiate()
	add_child_autofree(yole)
	return yole


func test_has_the_brief_animations() -> void:
	var yole: YoleSajor = _make()
	for animation: String in ["Idle", "Talk", "Offer", "Deal", "React"]:
		assert_true(yole._anim.has_animation(animation), "Tiene %s" % animation)
	assert_eq(yole.current_animation(), "Idle", "Arranca vigilando")


func test_yuyos_only_while_offering() -> void:
	var yole: YoleSajor = _make()
	assert_false(yole.is_showing_yuyos(), "Quieto no muestra los yuyos")
	yole.offer()
	assert_true(yole.is_showing_yuyos(), "Al ofrecer aparecen en la mano")
	yole.deal()
	assert_false(yole.is_showing_yuyos(), "Al cerrar el trato ya no")


func test_offer_holds_and_goes_back_to_the_loop() -> void:
	var yole: YoleSajor = _make()
	yole.talk()
	yole.offer()
	yole._on_animation_finished(&"Offer")
	assert_true(yole.is_showing_yuyos(), "Se queda con la mano estirada un rato")
	yole._process(yole.offer_hold + 0.1)
	assert_eq(yole.current_animation(), "Talk", "Después vuelve a lo que estaba haciendo")
	assert_false(yole.is_showing_yuyos(), "Y guarda los yuyos")


func test_one_shots_return_to_idle() -> void:
	var yole: YoleSajor = _make()
	yole.react()
	assert_eq(yole.current_animation(), "React")
	yole._on_animation_finished(&"React")
	assert_eq(yole.current_animation(), "Idle")


func test_size_is_six_tenths_of_tali() -> void:
	var yole: YoleSajor = _make()
	var top: float = 0.0
	for mesh: MeshInstance3D in yole.find_children("*", "MeshInstance3D", true, false):
		if mesh.name == "Yole_Cuerpo":
			top = mesh.mesh.get_aabb().end.y * yole.get_node("Model").scale.y
	# Tali se ve de 2 m; Yole, 0,6 de eso sin las orejas (~1,2 m), con las orejas un poco más.
	assert_between(top, 1.2, 1.32, "Yole mide 0,6 de Tali (más las orejas)")
