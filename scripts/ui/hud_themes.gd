class_name HudThemes
## Paneles del HUD con el arte de cada personaje (diseños del grupo: prueba del 2026-11-17 y piezas
## completas del 2026-12-03, importadas con tools/ui/importar_hud_grupo.gd).
## Cada tema tiene marco del panel, aro y retrato, barras (fondo y relleno de la vida y de la barra
## propia), hueco de habilidad (normal y listo), moneda y 4 íconos (golpe común, habilidad,
## esquiva, definitiva). Tali tiene dos: Normal y Furia (cambia solo).
## Los personajes sin tema (todavía sin arte) usan el panel de siempre.
##
## Todos los paneles van con el mismo formato, como los diseños del grupo (2026-12-03): retrato en
## el aro arriba a la izquierda, nombre y oro, barras de vida y propia, y abajo los 4 íconos del
## mismo tamaño a lo ancho; la definitiva lleva un brillo del color del personaje.

const DIR := "res://assets/ui/hud/%s/"
## Tamaño del panel con arte en pantalla (más o menos la proporción de los marcos dibujados).
## Más compacto desde el 2026-12-09 (pedido del grupo: nombre, oro y barras más juntos y más abajo).
const PANEL_SIZE := Vector2(400, 236)
## Cuánto se ve el marco del panel (1 = opaco): el juego se ve detrás; retrato, barras e íconos van opacos.
const BG_OPACITY := 0.72
## Formato común, en px del panel: centro y radio del retrato (si el marco no trae el hueco dibujado),
## alto de las barras, dónde empiezan los íconos, margen a los costados y separación entre íconos.
const PORTRAIT_CENTER := Vector2(68, 70)
const PORTRAIT_RADIUS := 42.0
const HEALTH_HEIGHT := 26.0
const SPECIAL_HEIGHT := 20.0
const SLOTS_TOP := 130.0
const SIDE_MARGIN := 26.0
const SLOT_GAP := 10.0
## Dónde empieza la columna de nombre y barras si el tema no dice otra cosa.
const COLUMN_TOP := 28.0
## Distancia del HUD al borde de abajo de la pantalla, y cuánto se mete lo que se abre arriba
## (selector de mejoras, tienda) sobre el borde transparente del marco (2026-12-09, pedido del grupo:
## todo bien compacto y más abajo).
const SCREEN_BOTTOM := 2.0
const PICKER_OVERLAP := 6.0

## "ring_inner": centro y radio del círculo de adentro del aro (px de ring.png), para que el retrato
## quede justo adentro. "hole": centro y radio del hueco del retrato si el marco lo trae dibujado
## (px de panel.png); el aro se pone encima para taparlo. "top": dónde empieza la columna de nombre
## y barras (18 si no está; más abajo si el marco tiene adornos arriba, como los hongos de Champaka).
## Los modos de arma del Croco llevan su dibujo (chip_0, chip_1...) y los hitos de las almas del Maestro,
## una llama ("flame"). Las piezas de estos dos salen de tools/ui/importar_hud_uwey_croco.py.
const THEMES: Dictionary = {
	"champaka": {"bg": Color(0.22, 0.17, 0.11), "border": Color(0.36, 0.5, 0.24),
			"glow": Color(0.35, 0.95, 0.75, 0.35), "title": Color(0.96, 0.9, 0.78),
			"special": Color(0.5, 0.33, 0.18), "trough": Color(0.12, 0.08, 0.05), "basic": "Golpe",
			"ring_inner": [152, 188, 105], "hole": [87, 94, 55], "top": 34.0},
	"pipo": {"bg": Color(0.15, 0.16, 0.17), "border": Color(0.46, 0.42, 0.37),
			"glow": Color(0.3, 0.9, 0.75, 0.25), "title": Color(0.92, 0.9, 0.85),
			"special": Color(0.3, 0.68, 0.58), "trough": Color(0.08, 0.1, 0.1), "basic": "Bláster",
			"ring_inner": [121, 108, 76]},
	"maestro": {"bg": Color(0.2, 0.16, 0.11), "border": Color(0.3, 0.2, 0.16),
			"glow": Color(0.4, 0.95, 0.85, 0.4), "title": Color(0.97, 0.92, 0.82),
			"special": Color(0.35, 0.75, 0.75), "trough": Color(0.07, 0.08, 0.1), "basic": "Bastón",
			"ring_inner": [151, 228, 117]},
	"croco": {"bg": Color(0.24, 0.14, 0.08), "border": Color(0.62, 0.5, 0.28),
			"glow": Color(0.35, 0.95, 0.5, 0.4), "title": Color(0.98, 0.92, 0.8),
			"special": Color(0.4, 0.7, 1.0), "trough": Color(0.08, 0.1, 0.12), "basic": "Tiro",
			"ring_inner": [147.5, 209.5, 101.8], "hole": [82.1, 93.8, 62.4]},
	"agucci": {"bg": Color(0.08, 0.08, 0.11), "border": Color(0.24, 0.29, 0.52),
			"glow": Color(0.9, 0.08, 0.12, 0.5), "title": Color(0.95, 0.9, 0.82),
			"special": Color(0.62, 0.08, 0.12), "trough": Color(0.1, 0.03, 0.05), "basic": "Katana",
			"ring_inner": [122, 113, 72]},
	"tali": {"bg": Color(0.12, 0.14, 0.17), "border": Color(0.5, 0.38, 0.24),
			"glow": Color(0.0, 0.0, 0.0, 0.0), "title": Color(0.95, 0.9, 0.8),
			"special": Color(0.78, 0.32, 0.12), "trough": Color(0.12, 0.06, 0.04), "basic": "Piedrazo",
			"ring_inner": [102, 102, 72], "hole": [77, 72, 49]},
	"tali_furia": {"bg": Color(0.11, 0.09, 0.09), "border": Color(0.5, 0.16, 0.1),
			"glow": Color(0.95, 0.22, 0.1, 0.5), "title": Color(0.98, 0.88, 0.78),
			"special": Color(0.9, 0.22, 0.12), "trough": Color(0.15, 0.04, 0.03), "basic": "Zarpazos",
			"ring_inner": [125, 124, 87]},
}

static var _textures: Dictionary = {}


## Qué tema le toca ahora a este jugador ("" si no tiene arte todavía).
static func state_for(player: PlayerCharacter) -> String:
	var id: String = String(player.data.id)
	if id == "tali" and player.kit is TaliKit and (player.kit as TaliKit).in_fury:
		return "tali_furia"
	return id if THEMES.has(id) and ResourceLoader.exists((DIR % id) + "portrait.png") else ""


static func portrait(state: String) -> Texture2D:
	return _texture(state, "portrait")


static func icon(state: String, index: int) -> Texture2D:
	return _texture(state, "icon_%d" % index)


## Pieza del tema (panel, ring, health_bg, slot, coin...), o null si no la tiene.
static func piece(state: String, name: String) -> Texture2D:
	return _texture(state, name)


static func _texture(state: String, file: String) -> Texture2D:
	var path: String = (DIR % state) + file + ".png"
	if not _textures.has(path):
		_textures[path] = load(path) if ResourceLoader.exists(path) else null
	return _textures[path]
