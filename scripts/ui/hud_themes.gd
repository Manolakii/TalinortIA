class_name HudThemes
## Paneles del HUD con el arte de cada personaje (diseños del grupo: prueba del 2026-11-17 y piezas
## completas del 2026-12-03, importadas con tools/ui/importar_hud_grupo.gd).
## Cada tema tiene marco del panel, aro y retrato, barras (fondo y relleno de la vida y de la barra
## propia), hueco de habilidad (normal y listo), moneda y 4 íconos (golpe común, habilidad,
## esquiva, definitiva). Tali tiene dos: Normal y Furia (cambia solo).
## Los personajes sin tema (todavía sin arte) usan el panel de siempre.

const DIR := "res://assets/ui/hud/%s/"
## Tamaño del panel con arte en pantalla.
const PANEL_SIZE := Vector2(462, 225)
## Cuánto se ve el marco del panel (1 = opaco): el juego se ve detrás; retrato, barras e íconos van opacos.
const BG_OPACITY := 0.72

## "margins": bordes del marco que no se estiran (izquierda, arriba, derecha, abajo, en px de la
## imagen ya achicada). "hole": centro y radio del hueco del retrato si viene dibujado en el marco
## (si no, el aro va arriba a la izquierda). "top": dónde empieza la columna de nombre y barras (18 si
## no está; más abajo si el marco tiene adornos arriba, como los hongos de Champaka).
const THEMES: Dictionary = {
	"champaka": {"bg": Color(0.22, 0.17, 0.11), "border": Color(0.36, 0.5, 0.24),
			"glow": Color(0.35, 0.95, 0.75, 0.35), "title": Color(0.96, 0.9, 0.78),
			"special": Color(0.5, 0.33, 0.18), "trough": Color(0.12, 0.08, 0.05), "basic": "Golpe",
			"margins": [148, 155, 38, 35], "hole": [87, 92, 58], "top": 34.0},
	"pipo": {"bg": Color(0.15, 0.16, 0.17), "border": Color(0.46, 0.42, 0.37),
			"glow": Color(0.3, 0.9, 0.75, 0.25), "title": Color(0.92, 0.9, 0.85),
			"special": Color(0.3, 0.68, 0.58), "trough": Color(0.08, 0.1, 0.1), "basic": "Bláster",
			"margins": [27, 27, 27, 27]},
	"agucci": {"bg": Color(0.08, 0.08, 0.11), "border": Color(0.24, 0.29, 0.52),
			"glow": Color(0.9, 0.08, 0.12, 0.5), "title": Color(0.95, 0.9, 0.82),
			"special": Color(0.62, 0.08, 0.12), "trough": Color(0.1, 0.03, 0.05), "basic": "Katana",
			"margins": [24, 24, 24, 24]},
	"tali": {"bg": Color(0.12, 0.14, 0.17), "border": Color(0.5, 0.38, 0.24),
			"glow": Color(0.0, 0.0, 0.0, 0.0), "title": Color(0.95, 0.9, 0.8),
			"special": Color(0.78, 0.32, 0.12), "trough": Color(0.12, 0.06, 0.04), "basic": "Piedrazo",
			"margins": [139, 135, 30, 33], "hole": [76, 77, 59]},
	"tali_furia": {"bg": Color(0.11, 0.09, 0.09), "border": Color(0.5, 0.16, 0.1),
			"glow": Color(0.95, 0.22, 0.1, 0.5), "title": Color(0.98, 0.88, 0.78),
			"special": Color(0.9, 0.22, 0.12), "trough": Color(0.15, 0.04, 0.03), "basic": "Zarpazos",
			"margins": [24, 24, 24, 24]},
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
