class_name LootSymbols
extends RefCounted
## Un dibujito por lo que hace cada cosa (espada = daño, corazón = vida...), para reconocerla de un vistazo
## mientras no haya un ícono propio de cada objeto (pedido del grupo, 2026-12-31). Qué símbolo lleva cada
## una está en data/visual/loot_symbols.json, y los dibujos (blancos, para teñir) en assets/ui/symbols/.

const FILE := "res://data/visual/loot_symbols.json"
const DIR := "res://assets/ui/symbols/%s.svg"
## Un color por tipo de efecto. Sin violeta (sombra) ni el naranja de los avisos.
const COLORS: Dictionary = {
	"damage": Color(1.0, 0.5, 0.42), "strike": Color(1.0, 0.62, 0.66), "crit": Color(1.0, 0.93, 0.55),
	"speed": Color(0.55, 0.85, 1.0), "life": Color(0.45, 0.95, 0.78), "defense": Color(0.72, 0.8, 0.92),
	"cooldown": Color(0.6, 0.72, 1.0), "ultimate": Color(0.6, 0.72, 1.0),
	"gold": Color(1.0, 0.8, 0.25), "luck": Color(1.0, 0.8, 0.25),
}

static var _map: Dictionary = {}
static var _textures: Dictionary = {}


static func key_for(id: StringName, stat: StringName, effect: StringName = &"") -> String:
	if _map.is_empty():
		_map = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	for pair: Array in [["ids", id], ["effects", effect], ["stats", stat]]:
		if _map[pair[0]].has(String(pair[1])):
			return _map[pair[0]][String(pair[1])]
	return "luck"


static func texture(key: String) -> Texture2D:
	if not _textures.has(key):
		_textures[key] = load(DIR % key)
	return _textures[key]
