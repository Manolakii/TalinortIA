class_name SkyBridge
extends Node3D
## Puente de luz (prototipo del Stage 2): se arma tabla por tabla hacia el norte. El origen es donde arranca.

const WIDTH := 4.0
const PLANK := 1.1

var length: float = 22.0
var laid: int = 0
var _planks: MultiMeshInstance3D
var _barrier: StaticBody3D


func setup(config: SkyPrototypeConfig) -> void:
	SkyBuild.moves_freely(self)
	length = config.bridge_length
	var plank := BoxMesh.new()
	plank.size = Vector3(WIDTH, 0.12, PLANK * 0.86)
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = plank
	multimesh.instance_count = count()
	for i: int in count():
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, -0.06, -(i + 0.5) * length / count())))
	multimesh.visible_instance_count = 0
	_planks = MultiMeshInstance3D.new()
	_planks.multimesh = multimesh
	_planks.material_override = Fx.flat_material(config.light_color.darkened(0.12), 0.25)
	add_child(_planks)
	for side: float in [-1.0, 1.0]:
		SkyBuild.wall(self, Vector3(0.3, 2.0, length), Vector3(side * (WIDTH * 0.5 + 0.1), 1.0, -length * 0.5))
	_barrier = SkyBuild.wall(self, Vector3(WIDTH, 2.0, 0.3), Vector3(0, 1.0, 0))


func count() -> int:
	return roundi(length / PLANK)


## Cuánto está armado, de 0 a 1. true = apareció alguna tabla nueva.
func show_part(part: float) -> bool:
	var now: int = clampi(floori(part * count()), 0, count())
	if now == laid:
		return false
	laid = now
	_planks.multimesh.visible_instance_count = laid
	if _barrier != null:
		_barrier.position.z = -laid * length / count()
	return true


## Llegó del otro lado: se puede pasar.
func open_end() -> void:
	show_part(1.0)
	if _barrier != null:
		_barrier.queue_free()
		_barrier = null


func world_floor() -> Rect2:
	var done: float = laid * length / count()
	# Un poco metido en las plataformas, para que no quede una rendija.
	return Rect2(global_position.x - WIDTH * 0.5, global_position.z - done - 0.05, WIDTH, done + 0.1)


func fade_out() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_planks, "transparency", 1.0, 0.5)
	tween.tween_callback(queue_free)
