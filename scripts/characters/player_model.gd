class_name PlayerModel
extends Node3D
## Modelo 3D de un personaje jugable, cuando tiene uno (primer modelo de prueba: Tali,
## 2026-11-26). Carga el .glb exportado desde Blender, lo escala a la altura del personaje,
## le pone el contorno de los personajes y maneja las animaciones: quieto y caminar.
## Si el personaje no tiene modelo, se sigue usando la cápsula.

const OUTLINE_SHADER: Shader = preload("res://assets/shaders/outline.gdshader")
const BLEND := 0.15
## La caminata del modelo está hecha para ~2 m/s; más rápido se acelera la animación.
const WALK_ANIM_SPEED := 2.0
const MAX_ANIM_SPEED := 2.6

## Materiales copiados (para el destello al recibir daño).
var materials: Array[StandardMaterial3D] = []
var _anim: AnimationPlayer
var _current: String = ""


## Devuelve false si no se pudo cargar (y entonces queda la cápsula).
func setup(path: String, height: float) -> bool:
	var scene: PackedScene = load(path) as PackedScene
	if scene == null:
		return false
	var model: Node3D = scene.instantiate()
	add_child(model)
	# Los modelos de glTF miran a +Z; el "adelante" del juego es -Z.
	rotation.y = PI
	var top: float = 0.0
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		_prepare(mesh)
		if mesh.mesh != null:
			top = maxf(top, mesh.mesh.get_aabb().end.y)
	if top > 0.01:
		scale = Vector3.ONE * (height / top)
	var players: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		_anim = players[0] as AnimationPlayer
		for loop: String in ["Idle", "Walk"]:
			if _anim.has_animation(loop):
				_anim.get_animation(loop).loop_mode = Animation.LOOP_LINEAR
		_play("Idle", 1.0)
	return true


## Cada frame: quieto o caminando según la velocidad. Caído: se queda quieto.
func update(speed: float, downed: bool) -> void:
	if _anim == null:
		return
	if downed or speed < 0.4:
		_play("Idle", 1.0)
	else:
		_play("Walk", clampf(speed / WALK_ANIM_SPEED, 0.8, MAX_ANIM_SPEED))


func _play(animation: String, speed: float) -> void:
	if not _anim.has_animation(animation):
		return
	_anim.speed_scale = speed
	if animation == _current:
		return
	_current = animation
	_anim.play(animation, BLEND)


## Copia los materiales y les pone el contorno, como los enemigos.
func _prepare(mesh: MeshInstance3D) -> void:
	if mesh.mesh == null:
		return
	for i: int in mesh.mesh.get_surface_count():
		var original := mesh.get_active_material(i) as StandardMaterial3D
		var copy: StandardMaterial3D = original.duplicate() if original != null else StandardMaterial3D.new()
		var outline := ShaderMaterial.new()
		outline.shader = OUTLINE_SHADER
		copy.next_pass = outline
		mesh.set_surface_override_material(i, copy)
		materials.append(copy)
