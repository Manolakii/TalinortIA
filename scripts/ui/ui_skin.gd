class_name UiSkin
## Piel de la interfaz (2026-11-29, docs/UI_ESTILO.md): bronce grabado y pizarra para los paneles
## (estilo B), pergamino para los carteles (estilo C). Las piezas salen de Blender
## (tools/ui/ui_piezas.py) y se estiran como 9-slice: las esquinas quedan iguales y los bordes
## se repiten.
##
## Fuentes (libres, OFL): Cinzel para títulos, Signika para textos y números.
## El tema global se pone en la ventana raíz al arrancar (GameSettings), así todos los menús lo
## heredan; lo que se dibuja a mano (HUD) usa estas mismas piezas.

const DIR := "res://assets/ui/skin/"
## Texto claro cálido (sobre pizarra) y tinta oscura (sobre pergamino).
const TEXT := Color(0.96, 0.91, 0.8)
const TEXT_DIM := Color(0.72, 0.67, 0.58)
const INK := Color(0.2, 0.12, 0.06)
const GOLD := Color(1.0, 0.8, 0.25)
const BRONZE_LIGHT := Color(0.95, 0.75, 0.45)
## Alto que ocupan los paneles del HUD abajo (más un respiro): lo que se abre arriba de ellos
## (elegir mejora, tienda, diálogos) se apoya acá.
## Sale del alto del panel con arte (HudThemes.PANEL_SIZE) y el margen de abajo, metiéndose apenas
## sobre el borde del marco: el selector de mejoras queda pegado arriba del HUD (sin hueco).
const HUD_CLEARANCE := HudThemes.PANEL_SIZE.y + HudThemes.SCREEN_BOTTOM - HudThemes.PICKER_OVERLAP

## Márgenes de cada pieza (izquierda, arriba, derecha, abajo) y los del contenido.
const PIECES: Dictionary = {
	"panel": {"margins": [40, 40, 40, 40], "content": [34, 30, 34, 28]},
	"panel_chico": {"margins": [30, 30, 30, 30], "content": [28, 26, 28, 24]},
	"slot": {"margins": [18, 18, 18, 18], "content": [0, 0, 0, 0]},
	"barra": {"margins": [16, 9, 16, 9], "content": [0, 0, 0, 0]},
	"cartel": {"margins": [62, 10, 62, 10], "content": [64, 6, 64, 8]},
	"placa": {"margins": [18, 14, 18, 14], "content": [22, 6, 22, 7]},
}

## Modo boceto (para probar pieles sin tocar el juego): carpeta de afuera con piezas del mismo
## nombre, fuentes por tipo ("title", "body", "number") y el filete de las tarjetas. En el juego
## queda vacío.
static var sketch_dir: String = ""
static var sketch_fonts: Dictionary = {}
static var card_line: Color = Color(0.42, 0.29, 0.15)

static var _fonts: Dictionary = {}
static var _textures: Dictionary = {}
static var _theme: Theme


## Suelta lo guardado (al cerrar el juego, para que no queden recursos colgados).
static func clear() -> void:
	_fonts.clear()
	_textures.clear()
	_theme = null


static func texture(piece: String) -> Texture2D:
	if not _textures.has(piece):
		var path: String = DIR + piece + ".png"
		if sketch_dir != "":
			var sketch: String = sketch_dir.path_join(piece + ".png")
			_textures[piece] = ImageTexture.create_from_image(Image.load_from_file(sketch)) 					if FileAccess.file_exists(sketch) else null
		else:
			_textures[piece] = load(path) if ResourceLoader.exists(path) else null
	return _textures[piece]


## Pieza propia de un personaje si existe ("panel.tali"), si no la común.
static func piece_for(base: String, character_id: String) -> String:
	var own: String = "%s.%s" % [base, character_id]
	return own if character_id != "" and texture(own) != null else base


## Caja estirable de una pieza. `tint` tiñe todo (por ejemplo, el metal de cada personaje).
static func box(piece: String, tint: Color = Color.WHITE) -> StyleBox:
	var tex: Texture2D = texture(piece)
	var info: Dictionary = PIECES[piece.get_slice(".", 0)]
	if tex == null:
		var flat := StyleBoxFlat.new()
		flat.bg_color = Color(0.06, 0.05, 0.05, 0.9)
		flat.border_color = Color(0.6, 0.42, 0.22)
		flat.set_border_width_all(3)
		return flat
	var style := StyleBoxTexture.new()
	style.texture = tex
	var m: Array = info["margins"]
	var c: Array = info["content"]
	style.texture_margin_left = m[0]
	style.texture_margin_top = m[1]
	style.texture_margin_right = m[2]
	style.texture_margin_bottom = m[3]
	style.content_margin_left = c[0]
	style.content_margin_top = c[1]
	style.content_margin_right = c[2]
	style.content_margin_bottom = c[3]
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	style.modulate_color = tint
	return style


## Marco de bronce para un panel. Con `accent` (por ejemplo, el color del jugador), el metal
## toma un poco de ese tono, así se sabe de quién es.
static func frame(accent: Color = Color(0, 0, 0, 0), piece: String = "panel_chico") -> StyleBox:
	var tint: Color = Color.WHITE
	if accent.a > 0.0:
		tint = Color.WHITE.lerp(accent.lightened(0.35), 0.4)
	return box(piece, tint)


## Tarjeta de una lista (objetos de la tienda, mejoras para elegir...): pizarra con filete de
## bronce; la elegida, más clara y con el borde del color del jugador.
static func card(selected: bool, accent: Color = BRONZE_LIGHT, base: Color = Color(0.075, 0.06, 0.05)) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(base.lightened(0.1), 0.97) if selected else Color(base, 0.94)
	style.border_color = accent if selected else card_line
	style.set_border_width_all(3 if selected else 1)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(8)
	if selected:
		style.shadow_color = Color(accent, 0.35)
		style.shadow_size = 6
	return style


## Fuentes: "title" (Cinzel), "body" (Signika) y "number" (Signika gruesa).
static func font(kind: String) -> Font:
	if _fonts.has(kind):
		return _fonts[kind]
	if sketch_fonts.has(kind):
		var sketch := FontFile.new()
		sketch.load_dynamic_font(sketch_fonts[kind])
		_fonts[kind] = sketch
		return sketch
	var file: String = "res://assets/fonts/Cinzel.ttf" if kind == "title" else "res://assets/fonts/Signika.ttf"
	var base: FontFile = load(file) if ResourceLoader.exists(file) else null
	if base == null:
		return ThemeDB.fallback_font
	var variation := FontVariation.new()
	variation.base_font = base
	var weight: int = {"title": 700, "body": 500, "number": 700}.get(kind, 500)
	variation.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	_fonts[kind] = variation
	return variation


## Label con la fuente y el contorno de la piel.
static func label(text: String, size: int, kind: String = "body", color: Color = TEXT, outline: int = 5) -> Label:
	var l := Label.new()
	l.text = text
	style_label(l, size, kind, color, outline)
	return l


static func style_label(l: Label, size: int, kind: String = "body", color: Color = TEXT, outline: int = 5) -> void:
	l.add_theme_font_override("font", font(kind))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color(0.04, 0.025, 0.01, 0.92))
		l.add_theme_constant_override("outline_size", outline)


## Tema de todo el juego: fuente, paneles de bronce y botones de pizarra.
static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = font("body")
	t.default_font_size = 18
	t.set_stylebox("panel", "PanelContainer", box("panel_chico"))
	t.set_stylebox("panel", "Panel", box("panel_chico"))
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_outline_color", "Label", Color(0.04, 0.025, 0.01, 0.85))
	# Botones: placa de pizarra; al pasar por encima, más clara; apretado, más oscura.
	t.set_stylebox("normal", "Button", box("placa"))
	t.set_stylebox("hover", "Button", box("placa", Color(1.25, 1.15, 1.0)))
	t.set_stylebox("pressed", "Button", box("placa", Color(0.75, 0.7, 0.65)))
	t.set_stylebox("focus", "Button", box("placa", Color(1.35, 1.2, 0.95)))
	t.set_stylebox("disabled", "Button", box("placa", Color(0.6, 0.6, 0.6, 0.7)))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color(1, 0.95, 0.82))
	t.set_color("font_focus_color", "Button", Color(1, 0.92, 0.7))
	t.set_color("font_pressed_color", "Button", BRONZE_LIGHT)
	t.set_color("font_disabled_color", "Button", TEXT_DIM)
	t.set_color("font_outline_color", "Button", Color(0.04, 0.025, 0.01, 0.85))
	t.set_constant("outline_size", "Button", 4)
	_theme = t
	return t
