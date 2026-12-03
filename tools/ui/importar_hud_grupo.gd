extends SceneTree
## Importa las piezas de HUD que dibujó el grupo (2026-12-03) a assets/ui/hud/<estado>/.
## Uso: godot --headless --path . -s tools/ui/importar_hud_grupo.gd -- <carpeta_con_las_imágenes>
## Las imágenes vienen numeradas como las pasó el grupo en el chat (31.png ... 103.png).
##
## Por estado: panel (marco), anillo, retrato, barras (fondo y relleno de vida y de la barra
## propia), hueco de habilidad (normal y listo), 4 íconos (golpe, habilidad, esquiva, definitiva)
## y moneda. El panel se achica para que el hueco del retrato mida ~116 px en pantalla.

const OUT := "res://assets/ui/hud/"

## número de imagen por pieza. "scale" = escala del panel.
const SETS := {
	"champaka": {"panel": 41, "scale": 0.58, "ring": 39, "portrait": 42, "health_bg": 35, "health_fill": 36,
			"special_bg": 33, "special_fill": 34, "slot": 45, "slot_ready": 45, "coin": 40,
			"icon_0": 44, "icon_1": 37, "icon_2": 38, "icon_3": 43},
	"tali": {"panel": 57, "scale": 0.66, "ring": 54, "portrait": 58, "health_bg": -49, "health_fill": -48,
			"special_bg": 47, "special_fill": 63, "slot": 59, "slot_ready": 60, "coin": 56,
			"icon_0": 52, "icon_1": 51, "icon_2": 53, "icon_3": 50},
	"tali_furia": {"panel": 72, "scale": 0.5, "ring": 70, "portrait": 73, "health_bg": 64, "health_fill": 65,
			"special_bg": 62, "special_fill": 63, "slot": 74, "slot_ready": 75, "coin": 71,
			"icon_0": 69, "icon_1": 66, "icon_2": 67, "icon_3": 68},
	"pipo": {"panel": 89, "scale": 0.6, "ring": 87, "portrait": 90, "health_bg": 81, "health_fill": 82,
			"special_bg": 79, "special_fill": 80, "slot": 77, "slot_ready": 78, "coin": 88,
			"icon_0": 83, "icon_1": 86, "icon_2": 85, "icon_3": 84},
	"agucci": {"panel": 100, "scale": 0.5, "ring": 99, "portrait": 103, "health_bg": 93, "health_fill": 94,
			"special_bg": 92, "special_fill": 91, "slot": 101, "slot_ready": 101, "coin": 102,
			"icon_0": 95, "icon_1": 97, "icon_2": 98, "icon_3": 96},
}


func _initialize() -> void:
	var src: String = OS.get_cmdline_user_args()[0]
	for state: String in SETS:
		var set: Dictionary = SETS[state]
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + state))
		for piece: String in set:
			if piece == "scale":
				continue
			var number: int = set[piece]
			var img: Image = _load(src, absi(number))
			if piece == "panel":
				img.resize(roundi(img.get_width() * set["scale"]), roundi(img.get_height() * set["scale"]),
						Image.INTERPOLATE_LANCZOS)
			elif number < 0 and piece == "health_bg":
				img = _fill_hole(img)
			elif number < 0 and piece == "health_fill":
				img = _crop_fill(img)
			elif piece.begins_with("icon") or piece == "portrait" or piece == "coin":
				_shrink(img, 256)
			img.save_png(ProjectSettings.globalize_path(OUT + state + "/" + piece + ".png"))
		print("listo ", state)
	quit()


func _load(dir: String, number: int) -> Image:
	var path: String = dir.path_join("%d.png" % number)
	if not FileAccess.file_exists(path):
		path = dir.path_join("%d.jpg" % number)
	var img := Image.load_from_file(path)
	img.convert(Image.FORMAT_RGBA8)
	return img


func _shrink(img: Image, side: int) -> void:
	var biggest: int = maxi(img.get_width(), img.get_height())
	if biggest > side:
		var s: float = float(side) / biggest
		img.resize(roundi(img.get_width() * s), roundi(img.get_height() * s), Image.INTERPOLATE_LANCZOS)


## Barra de Tali: el hueco transparente de adentro se pinta con el oscuro del resto de la barra.
func _fill_hole(img: Image) -> Image:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var dark: Color = img.get_pixel(roundi(w * 0.7), h / 2)
	for y: int in range(roundi(h * 0.2), roundi(h * 0.8)):
		for x: int in range(roundi(w * 0.02), roundi(w * 0.5)):
			if img.get_pixel(x, y).a < 0.5:
				img.set_pixel(x, y, dark)
	return img


## Relleno de Tali: la parte verde de la barra de muestra (de la izquierda).
func _crop_fill(img: Image) -> Image:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var region := Rect2i(roundi(w * 0.035), roundi(h * 0.24), roundi(w * 0.33), roundi(h * 0.52))
	return img.get_region(region)
