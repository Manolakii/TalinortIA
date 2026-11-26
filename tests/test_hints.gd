extends GutTest
## Consejos de la primera vez (Hints).


func before_each() -> void:
	GameSettings.hints = true
	Hints.reset()
	Hints.shown_log.clear()


func after_all() -> void:
	GameSettings.hints = true


func test_never_writes_the_file_under_tests() -> void:
	Hints.show("tabla")
	assert_false(Hints.save_enabled)


func test_every_hint_has_text() -> void:
	for id: String in ["tabla", "puertas", "desafio", "rarezas", "mejoras", "caido", "tienda",
			"cobrador", "agucci_tenebroso", "cristal", "definitiva"]:
		assert_ne(Hints.text(id), "", "Falta el texto de %s" % id)


func test_a_hint_shows_only_once() -> void:
	Hints.show("tienda")
	Hints.show("tienda")
	assert_eq(Hints.shown_log, ["tienda"] as Array[String])
	assert_true(Hints.was_seen("tienda"))


func test_hints_can_be_turned_off_and_reset() -> void:
	GameSettings.hints = false
	Hints.show("caido")
	assert_eq(Hints.shown_log.size(), 0, "Apagados en Opciones no sale ninguno")
	GameSettings.hints = true
	Hints.show("caido")
	Hints.reset()
	Hints.show("caido")
	assert_eq(Hints.shown_log, ["caido", "caido"] as Array[String], "Al reiniciarlos vuelven a salir")


func test_banner_shows_them_one_at_a_time() -> void:
	var banner := HintBanner.new()
	add_child_autofree(banner)
	banner.push("uno")
	banner.push("dos")
	banner._process(0.016)
	assert_eq(banner.current(), "uno")
	banner._process(HintBanner.SHOW_TIME + 0.1)
	banner._process(0.016)
	assert_eq(banner.current(), "dos", "El segundo sale cuando termina el primero")

