extends SceneTree
## Muestra de fuentes: una fila por fuente con recortes a tamaño real de tres pantallas.
## Uso: godot -s muestra_fuentes.gd -- <carpeta_fuentes> <salida.jpg> "carpeta|Nombre" ...
const CROPS := [
	["1_menu_inicio", Rect2i(80, 250, 560, 400)],
	["5_elegir_objeto", Rect2i(130, 390, 330, 340)],
	["7_tienda_yole", Rect2i(615, 245, 370, 470)],
]
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var base: String = a[0]
	var out: String = a[1]
	var options: Array = Array(a.slice(2))
	var row_h := 500
	var sheet := Image.create(1300, row_h * options.size(), false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.08, 0.07, 0.07))
	for i: int in options.size():
		var dir: String = String(options[i]).get_slice("|", 0)
		var x := 10
		for crop: Array in CROPS:
			var img := Image.load_from_file(base.path_join(dir).path_join(crop[0] + ".jpg"))
			img.convert(Image.FORMAT_RGB8)
			var r: Rect2i = crop[1]
			sheet.blit_rect(img, r, Vector2i(x, i * row_h + 40))
			x += r.size.x + 10
	sheet.save_png(out + ".tmp.png")
	# Los nombres de cada fila, dibujados con una Label.
	var vp := SubViewport.new()
	vp.size = Vector2i(1300, row_h * options.size())
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var tex := TextureRect.new()
	tex.texture = ImageTexture.create_from_image(sheet)
	vp.add_child(tex)
	for i: int in options.size():
		var l := Label.new()
		l.text = String(options[i]).get_slice("|", 1)
		l.position = Vector2(12, i * row_h + 4)
		l.add_theme_font_size_override("font_size", 26)
		l.add_theme_color_override("font_color", Color(1, 0.88, 0.6))
		vp.add_child(l)
	for f in 6:
		await process_frame
	vp.get_texture().get_image().save_jpg(out, 0.9)
	DirAccess.remove_absolute(out + ".tmp.png")
	quit()
