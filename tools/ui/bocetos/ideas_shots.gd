extends SceneTree
## Capturas de las pantallas reales con una piel de boceto (UiSkin.sketch_dir). No guarda nada
## del jugador (progreso en modo test, consejos apagados).
## Uso: godot --path . -s ideas_shots.gd -- <idea> <carpeta_ideas> <carpeta_salida>
const FakeInput = preload("fake_input.gd")

const FONTS := {
	"cantina": {"title": "Bungee-Regular.ttf", "number": "Bungee-Regular.ttf"},
	"planetas": {"title": "Rye-Regular.ttf"},
	"comic": {"title": "Bangers-Regular.ttf", "number": "Bangers-Regular.ttf", "body": "ComicNeue-Bold.ttf"},
	# Lámina de fuentes: piel actual, otras letras.
	"f_marcellus": {"title": "MarcellusSC-Regular.ttf", "body": "AlegreyaSans-Medium.ttf", "number": "AlegreyaSans-ExtraBold.ttf"},
	"f_rye": {"title": "Rye-Regular.ttf"},
	"f_lilita": {"title": "LilitaOne-Regular.ttf", "body": "Nunito.ttf", "number": "LilitaOne-Regular.ttf"},
	"f_metamorphous": {"title": "Metamorphous-Regular.ttf", "body": "AlegreyaSans-Medium.ttf", "number": "AlegreyaSans-ExtraBold.ttf"},
}
## Pieles que usan las piezas de una carpeta de bocetos (el resto, las del juego).
const SKIN_DIRS := ["cantina", "planetas", "comic", "mezcla", "mezcla2"]
const LINES := {"cantina": Color(0.3, 0.33, 0.38), "planetas": Color(0.5, 0.36, 0.2), "comic": Color(0.02, 0.02, 0.03)}

var out: String


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var idea: String = a[0]
	var ideas_dir: String = a[1]
	out = a[2]
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1920, 1080)
	await process_frame
	load("res://scripts/meta/meta_progress.gd").reset_for_tests()
	var hints = load("res://scripts/meta/hints.gd")
	hints._ensure()
	hints.save_enabled = false
	var skin: String = idea.get_slice("+", 0)
	var font_set: String = idea.get_slice("+", 1) if idea.contains("+") else skin
	if skin in SKIN_DIRS:
		UiSkin.sketch_dir = ideas_dir.path_join(skin)
	if FONTS.has(font_set):
		var fonts: Dictionary = {}
		for kind: String in FONTS[font_set]:
			fonts[kind] = ideas_dir.path_join("fonts").path_join(FONTS[font_set][kind])
		UiSkin.sketch_fonts = fonts
	UiSkin.card_line = LINES.get(skin, UiSkin.card_line)
	UiSkin.clear()
	root.theme = UiSkin.theme()
	root.get_node("GameSettings").show_debug_overlay = false

	# 1. Menú de inicio.
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	for i in 70: await process_frame
	_save("1_menu_inicio")
	# 2. Opciones.
	current_scene._on_options()
	for i in 8: await process_frame
	_save("2_opciones")

	# 3. Unión.
	change_scene_to_file("res://scenes/ui/join_screen.tscn")
	for i in 5: await process_frame
	var pm = root.get_node("PlayerManager")
	var bal = root.get_node("Balance")
	var ids = [&"tali", &"agucci", &"pipo", &"champaka"]
	for i in 4:
		pm.join(i == 0, -1 if i == 0 else 70 + i)
		pm.slots[i].character = bal.get_character(ids[i])
		pm.slots[i].input = FakeInput.new(i == 0, 70 + i)
	pm.set_ready(pm.slots[1], true)
	pm.set_ready(pm.slots[3], true)
	current_scene._refresh()
	for i in 8: await process_frame
	_save("3_union")

	# 4. Partida con los 4 paneles.
	pm.joining_open = false
	var rs = root.get_node("RunState")
	rs.start_run(14)
	rs.scenario = 1
	change_scene_to_file("res://scenes/run/stage_run.tscn")
	for i in 3: await process_frame
	var run = current_scene
	for i in 200: await physics_frame
	var players = get_nodes_in_group("players")
	players[0].health.current *= 0.6
	players[3].health.current *= 0.4
	players[0].kit.add_fury(70.0)
	for i in 30: await process_frame
	_save("4_partida")
	# 5. Elegir objeto.
	run._pick(1, "¡Objeto de lujo! Elegí entre 3", 3)
	for i in 15: await process_frame
	_save("5_elegir_objeto")
	for c in run.get_children():
		if c.get_script() != null and c.get_script().resource_path.ends_with("reward_picker.gd"):
			c.queue_free()
	for p in players: p.menu_locked = false
	# 6. Pausa.
	var pause = run.get_node("PauseMenu")
	pause._pause()
	for i in 3: await process_frame
	_save("6_pausa")
	pause._try_resume()

	# 7. Tienda de Yole en Birig Bamba (un jugador).
	pm.reset(); pm.join(true); pm.joining_open = false
	pm.slots[0].character = bal.get_character(&"agucci")
	rs.start_run(5); rs.gold[0] = 480
	change_scene_to_file("res://scenes/hub/birig_bamba.tscn")
	for i in 3: await process_frame
	for i in 30: await physics_frame
	var shop = load("res://scripts/ui/shop_panel.gd").new()
	current_scene.add_child(shop)
	shop.open(get_nodes_in_group("players")[0], 0, 1)
	for i in 10: await process_frame
	_save("7_tienda_yole")
	quit()


func _save(name: String) -> void:
	root.get_texture().get_image().save_jpg(out.path_join(name + ".jpg"), 0.9)
