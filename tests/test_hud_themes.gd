extends GutTest
## Los seis personajes tienen su HUD completo (2026-12-31).

const PIECES: Array[String] = ["panel", "ring", "portrait", "health_bg", "health_fill", "special_bg",
		"special_fill", "slot", "slot_ready", "coin", "icon_0", "icon_1", "icon_2", "icon_3"]


func test_every_character_has_its_whole_hud() -> void:
	for id: String in ["tali", "croco", "agucci", "maestro", "pipo", "champaka"]:
		assert_true(HudThemes.THEMES.has(id), id)
		for piece: String in PIECES:
			assert_true(ResourceLoader.exists("res://assets/ui/hud/%s/%s.png" % [id, piece]), "%s: falta %s" % [id, piece])


func test_the_new_huds_have_their_own_pieces() -> void:
	for piece: String in ["croco/chip_0", "croco/chip_1", "croco/chip_2", "maestro/flame"]:
		assert_true(ResourceLoader.exists("res://assets/ui/hud/%s.png" % piece), piece)
