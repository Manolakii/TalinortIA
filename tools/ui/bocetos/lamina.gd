extends SceneTree
## Lámina 2x2 con las 4 opciones de una pantalla y su nombre.
const NAMES := ["A · Actual: bronce y pergamino", "B · Cantina de Birig Bamba: chapa y neón",
		"C · Un planeta por personaje: mezcla de culturas", "D · Cómic talinorteano: tinta y colores planos"]
const DIRS := ["0_actual", "1_cantina", "2_planetas", "3_comic"]
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var base: String = a[0]
	var out: String = a[1]
	root.size = Vector2i(1920, 1080)
	var bg := ColorRect.new(); bg.color = Color(0.08, 0.07, 0.07); bg.size = Vector2(1920, 1080); root.add_child(bg)
	for screen in a.slice(2):
		var holder := Control.new(); root.add_child(holder)
		for i in 4:
			var tex := TextureRect.new()
			tex.texture = ImageTexture.create_from_image(Image.load_from_file(base.path_join(DIRS[i]).path_join(screen + ".jpg")))
			tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex.position = Vector2(30 + (i % 2) * 960, 32 + (i / 2) * 540)
			tex.size = Vector2(900, 506)
			holder.add_child(tex)
			var l := Label.new(); l.text = NAMES[i]
			l.position = tex.position + Vector2(8, -28 if i < 2 else -30)
			l.position.y = 2 + (i / 2) * 540
			l.add_theme_font_size_override("font_size", 22)
			l.add_theme_color_override("font_color", Color(1, 0.88, 0.6))
			holder.add_child(l)
		for f in 6: await process_frame
		root.get_texture().get_image().save_jpg(out.path_join("comparar_" + screen + ".jpg"), 0.88)
		holder.queue_free()
		await process_frame
	quit()
