class_name EnemyModel
extends Node3D
## Modelo 3D de un enemigo (pedido del grupo, 2026-11-16: ver el juego más "modelado" mientras
## llegan los modelos propios). Usa los personajes CC0 de KayKit: carga el .glb, esconde las
## armas que no van, lo escala a la altura del enemigo, lo tiñe más apagado (los enemigos van
## más apagados que los jugadores) y maneja las animaciones: quieto, caminar / correr, atacar
## (sincronizado con el aviso naranja), recibir un golpe y morir.

const OUTLINE_SHADER: Shader = preload("res://assets/shaders/outline.gdshader")
const BLEND := 0.15
## Con muchos enemigos juntos, cada uno se anima 30 veces por segundo, repartidos entre los cuadros. Con
## pocos, en todos los cuadros. El Gronk Gigante, siempre en todos.
const CROWD := 8
const CROWD_STEP := 1.0 / 30.0

## Cuántos hay en este momento.
static var _alive: int = 0

var materials: Array[StandardMaterial3D] = []
var _anim: AnimationPlayer
var _attack_anim: String = ""
var _busy: float = 0.0
var _dead: bool = false
var _current: String = ""
var _always_smooth: bool = false
## Tiempo que todavía no se animó.
var _pending: float = randf() * CROWD_STEP


func _enter_tree() -> void:
	_alive += 1


func _exit_tree() -> void:
	_alive -= 1


func _process(delta: float) -> void:
	if _anim == null:
		return
	_pending += delta
	# Medio cuadro de margen: a 60 fps tiene que tocarle uno sí y uno no.
	if _always_smooth or _alive <= CROWD or _pending + delta * 0.5 >= CROWD_STEP:
		_anim.advance(_pending)
		_pending = 0.0


## Arma el modelo según los datos del enemigo. Devuelve false si no se pudo cargar.
func setup(data: EnemyData) -> bool:
	var scene: PackedScene = load(data.model_path) as PackedScene
	if scene == null:
		return false
	var model: Node3D = scene.instantiate()
	add_child(model)
	# Los modelos de glTF miran a +Z; el "adelante" de los enemigos es -Z (reportado por el grupo:
	# caminaban en moonwalk y pegaban de espalda).
	rotation.y = PI
	materials = paint(model, data.model_tint, data.model_hide)
	var top: float = _model_height(model)
	if top > 0.01:
		scale = Vector3.ONE * (data.body_height * data.model_scale / top)
	var players: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		_anim = players[0] as AnimationPlayer
		_attack_anim = data.anim_attack
		_always_smooth = data.id == &"gronk_gigante"
		# La hace avanzar _process.
		_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		make_loops(_anim)
		_play("Idle")
	return true


## Cada frame: quieto o caminando según la velocidad (si no está atacando o recibiendo).
func update(speed: float, delta: float) -> void:
	if _anim == null or _dead:
		return
	_busy = maxf(_busy - delta, 0.0)
	if _busy > 0.0:
		return
	if speed > 3.0:
		_play("Running_A")
	elif speed > 0.4:
		_play("Walking_A")
	else:
		_play("Idle")


## El ataque dura lo que el aviso, así el golpe cae cuando termina.
func play_attack(windup: float) -> void:
	play_action(_attack_anim, windup)


## Otra animación que no es la de siempre (el Chamán tiene dos).
func play_action(animation: String, windup: float) -> void:
	if _anim == null or _dead or animation == "" or not _anim.has_animation(animation):
		return
	var length: float = _anim.get_animation(animation).length
	_play(animation, clampf(length * 0.55 / maxf(windup, 0.1), 0.6, 3.0), true)
	_busy = windup + 0.25


func play_hit() -> void:
	if _anim == null or _dead or _busy > 0.0:
		return
	_play("Hit_A", 1.4, true)
	_busy = 0.3


func play_death() -> void:
	if _anim == null:
		return
	_dead = true
	_play("Death_A", 1.2, true)


func _play(animation: String, speed: float = 1.0, restart: bool = false) -> void:
	if not _anim.has_animation(animation):
		return
	if animation == _current and not restart:
		return
	_current = animation
	_anim.play(animation, BLEND, speed)
	if restart:
		_anim.seek(0.0, true)


## Los modelos nuestros llegan de Blender sin repetición: quieto, caminar y correr se repiten.
static func make_loops(player: AnimationPlayer) -> void:
	for animation: String in ["Idle", "Walking_A", "Running_A"]:
		if player.has_animation(animation):
			player.get_animation(animation).loop_mode = Animation.LOOP_LINEAR


## Copia los materiales, los tiñe y les pone el contorno de los personajes. Devuelve las copias, una por
## superficie.
static func paint(root: Node3D, tint: Color, hidden := PackedStringArray()) -> Array[StandardMaterial3D]:
	var copies: Array[StandardMaterial3D] = []
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if hidden.has(String(mesh.name)):
			mesh.visible = false
			continue
		if mesh.mesh == null:
			continue
		for i: int in mesh.mesh.get_surface_count():
			var original := mesh.get_active_material(i) as StandardMaterial3D
			var copy: StandardMaterial3D = original.duplicate() if original != null else StandardMaterial3D.new()
			copy.albedo_color = copy.albedo_color * tint
			if original != null:
				copy.resource_name = original.resource_name
			var outline := ShaderMaterial.new()
			outline.shader = OUTLINE_SHADER
			copy.next_pass = outline
			mesh.set_surface_override_material(i, copy)
			copies.append(copy)
	return copies


## Un material del modelo por su nombre en Blender (null si no está).
func material_named(material_name: String) -> StandardMaterial3D:
	for material: StandardMaterial3D in materials:
		if material.resource_name == material_name:
			return material
	return null


## Alto del modelo (sin estar en el árbol): suma las transformaciones hasta la raíz.
func _model_height(root_node: Node3D) -> float:
	var top: float = 0.0
	for mesh: MeshInstance3D in root_node.find_children("*", "MeshInstance3D", true, false):
		if not mesh.visible or mesh.mesh == null:
			continue
		var xform: Transform3D = mesh.transform
		var parent: Node = mesh.get_parent()
		while parent != null and parent != root_node:
			if parent is Node3D:
				xform = (parent as Node3D).transform * xform
			parent = parent.get_parent()
		var box: AABB = xform * mesh.get_aabb()
		top = maxf(top, box.end.y)
	return top
