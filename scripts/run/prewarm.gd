class_name Prewarm
extends RefCounted
## Precarga de enemigos (pulido, 2026-11-26). El primer enemigo de cada tipo tardaba de 40 a
## 100 ms en aparecer (cargaba su modelo en plena pelea) y se sentía como un tirón; el benchmark
## (tools/benchmark.gd) lo marcaba justo al aparecer cada tipo nuevo. Al entrar al stage se
## cargan todos los modelos y escenas de enemigos y se crea uno de prueba, lejos y por un cuadro.

const ENEMY_DATA := "res://data/enemies"
const ENEMY_SCENES := "res://scenes/enemies/%s.tscn"

## Lo cargado queda acá para que no se descargue entre sala y sala.
static var _kept: Array[Resource] = []


static func is_done() -> bool:
	return not _kept.is_empty()


## Carga todo (una sola vez por sesión) y crea un enemigo de prueba en `parent`.
static func enemies(parent: Node) -> void:
	if is_done():
		return
	var first: PackedScene = null
	for file: String in DirAccess.get_files_at(ENEMY_DATA):
		# En el juego exportado los .tres aparecen como .tres.remap.
		var id: String = file.trim_suffix(".remap").trim_suffix(".tres")
		var data: EnemyData = Balance.get_enemy(StringName(id))
		if data != null and data.model_path != "" and ResourceLoader.exists(data.model_path):
			_kept.append(load(data.model_path))
		var scene_path: String = ENEMY_SCENES % id
		if ResourceLoader.exists(scene_path):
			var scene: PackedScene = load(scene_path)
			_kept.append(scene)
			if first == null and data != null and data.model_path != "":
				first = scene
	if first == null or parent == null:
		return
	# Uno de prueba, bien lejos y sin pelear, para que se armen las cosas compartidas.
	var dummy: Node3D = first.instantiate()
	dummy.position = Vector3(0, -200, 0)
	dummy.process_mode = Node.PROCESS_MODE_DISABLED
	parent.add_child(dummy)
	dummy.remove_from_group(&"enemies")
	dummy.queue_free()
