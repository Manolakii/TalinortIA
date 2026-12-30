class_name GronkBody
extends Node3D
## Un Gronk que solo se ve, sin pelear: la estampida y el del Llamado Salvaje de Tali (2026-12-30).
## Corre siempre; quien lo crea lo mueve. "Adelante" es -Z, como todo.

const SCENE: PackedScene = preload("res://assets/models/characters/gronk/gronk.glb")

## De quién es, para el estilo cómic (los de los jugadores van más vivos).
var team: DamageInfo.Team = DamageInfo.Team.ENEMIES
## Se guardan para que duren más que las mallas: si se van antes, Godot se queja al borrar al Gronk.
var _materials: Array[StandardMaterial3D] = []


static func create(size: float, whose: DamageInfo.Team) -> GronkBody:
	var gronk := GronkBody.new()
	gronk.team = whose
	var model: Node3D = SCENE.instantiate()
	gronk.add_child(model)
	model.scale = Vector3.ONE * size
	model.rotation.y = PI  # los glTF miran a +Z
	gronk._materials = EnemyModel.paint(model, Color.WHITE)
	var animation := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	EnemyModel.make_loops(animation)
	animation.play("Running_A")
	# Cada uno con su paso.
	animation.seek(randf() * 0.5, true)
	return gronk
