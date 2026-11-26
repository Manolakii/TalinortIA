class_name Hints
extends RefCounted
## Consejos de la primera vez (pulido, 2026-11-26): la primera vez que pasa algo (la tienda, una
## puerta de Desafío, alguien que cae...) sale un cartelito que lo explica, y no vuelve a salir.
## Lo ya visto se guarda en la compu (user://consejos.cfg); los textos, en data/texts/consejos.json.
## Se apagan, o se vuelven a ver desde el principio, en Opciones.
## Corriendo los tests (GUT) nunca se toca el archivo.

const PATH := "user://consejos.cfg"
const TEXTS := "res://data/texts/consejos.json"

static var _loaded: bool = false
static var _seen: Array = []
static var _texts: Dictionary = {}
static var save_enabled: bool = true
## Para los tests: los consejos que se pidieron mostrar.
static var shown_log: Array[String] = []


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	for arg: String in OS.get_cmdline_args():
		if arg.contains("gut_cmdln"):
			save_enabled = false
	var file := FileAccess.open(TEXTS, FileAccess.READ)
	if file != null:
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if parsed is Dictionary:
			_texts = parsed
			_texts.erase("_nota")
	if not save_enabled:
		return
	var config := ConfigFile.new()
	if config.load(PATH) == OK:
		_seen = config.get_value("consejos", "vistos", [])


static func text(id: String) -> String:
	_ensure()
	return _texts.get(id, "")


static func was_seen(id: String) -> bool:
	_ensure()
	return _seen.has(id)


## Muestra el consejo `id` si nunca se vio (y si están prendidos en Opciones).
static func show(id: String) -> void:
	_ensure()
	if not GameSettings.hints or _seen.has(id) or not _texts.has(id):
		return
	_seen.append(id)
	_save()
	shown_log.append(id)
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		HintBanner.get_or_create(tree.root).push(_texts[id])


## Vuelven a salir todos desde el principio.
static func reset() -> void:
	_ensure()
	_seen.clear()
	_save()


static func _save() -> void:
	if not save_enabled:
		return
	var config := ConfigFile.new()
	config.set_value("consejos", "vistos", _seen)
	config.save(PATH)
