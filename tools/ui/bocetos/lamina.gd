extends SceneTree
## Lámina para comparar opciones de una pantalla, con el nombre de cada una.
## Uso: godot -s lamina.gd -- <salidas> <destino> <prefijo> "carpeta|Nombre" ... -- pantalla ...
## Hasta 4 opciones: 2 columnas; 5 o 6: 3 columnas.
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var base: String = a[0]
	var out: String = a[1]
	var prefix: String = a[2]
	var split: int = a.find("--")
	var options: Array = Array(a.slice(3, split))
	var screens: Array = Array(a.slice(split + 1))
	var cols: int = 2 if options.size() <= 4 else 3
	var rows: int = ceili(options.size() / float(cols))
	var cell_w: float = 1920.0 / cols
	var img_w: float = cell_w - 24.0
	var img_h: float = img_w * 9.0 / 16.0
	var cell_h: float = img_h + 34.0
	root.size = Vector2i(1920, int(cell_h * rows) + 8)
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.07, 0.07)
	bg.size = Vector2(root.size)
	root.add_child(bg)
	for screen: String in screens:
		var holder := Control.new()
		root.add_child(holder)
		for i: int in options.size():
			var dir: String = String(options[i]).get_slice("|", 0)
			var title: String = String(options[i]).get_slice("|", 1)
			var x: float = (i % cols) * cell_w + 12.0
			var y: float = (i / cols) * cell_h
			var tex := TextureRect.new()
			tex.texture = ImageTexture.create_from_image(Image.load_from_file(base.path_join(dir).path_join(screen + ".jpg")))
			tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex.position = Vector2(x, y + 32.0)
			tex.size = Vector2(img_w, img_h)
			holder.add_child(tex)
			var l := Label.new()
			l.text = title
			l.position = Vector2(x, y + 2.0)
			l.add_theme_font_size_override("font_size", 22)
			l.add_theme_color_override("font_color", Color(1, 0.88, 0.6))
			holder.add_child(l)
		for f in 6:
			await process_frame
		root.get_texture().get_image().save_jpg(out.path_join(prefix + screen + ".jpg"), 0.88)
		holder.queue_free()
		await process_frame
	quit()
