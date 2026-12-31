class_name PlayerModel
extends Node3D
## Modelo 3D de un personaje jugable (o de la torreta de Pipo), cuando tiene uno (primer modelo de prueba: Tali,
## 2026-11-26). Carga el .glb exportado desde Blender, lo escala a la altura del personaje,
## le pone el contorno de los personajes y maneja las animaciones:
##   - Idle / Walk / Run según la velocidad, con la animación al ritmo del paso (que los pies
##     no patinen).
##   - Acciones de una vez (Throw, Dodge, Call...): el kit las pide y tapan la caminata.
##   - Down: al caer se desploma y queda en el piso hasta que lo levantan.
## Si el personaje no tiene modelo, se sigue usando la cápsula.

const OUTLINE_SHADER: Shader = preload("res://assets/shaders/outline.gdshader")
const BLEND := 0.12
## Cuánto avanza el pie por segundo con la animación a velocidad 1 y el modelo a escala 1
## (medido en Blender). La animación se acelera o frena para acompañar la velocidad real.
const WALK_STRIDE_SPEED := 2.0
const RUN_STRIDE_SPEED := 4.3
## Desde esta velocidad (m/s) corre en vez de caminar.
const RUN_FROM := 3.2
## Huesos que la capa de arriba no toca (siguen con la caminata). leg/mast/root: la torreta.
const LOWER_BODY_BONES: Array[String] = ["hips", "thigh", "shin", "foot", "toe", "leg", "mast", "root"]

## Materiales copiados (para el destello al recibir daño).
var materials: Array[StandardMaterial3D] = []
var _anim: AnimationPlayer
var _current: String = ""
var _action_left: float = 0.0
var _down: bool = false
## Capa de arriba: otro AnimationPlayer sobre el mismo esqueleto que se procesa después del
## principal. Sus animaciones solo tienen los huesos de la parte de arriba, así que pisan esos
## y las piernas siguen con la caminata.
var _overlay: AnimationPlayer
var _overlay_left: float = 0.0
## Animación de quieto (los personajes de las salas usan otra, como el Pipo relajado de la cabaña).
var idle_animation: String = "Idle"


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
		for loop: String in ["Idle", "Walk", "Run"]:
			if _anim.has_animation(loop):
				_anim.get_animation(loop).loop_mode = Animation.LOOP_LINEAR
		_play("Idle", 1.0)
	return true


## Para las que se sostienen (apuntar): se repiten mientras dure la acción.
func loop_animation(animation: StringName) -> void:
	if has_animation(animation):
		_anim.get_animation(animation).loop_mode = Animation.LOOP_LINEAR


## Cambia la animación de quieto (en loop).
func set_idle(animation: String) -> void:
	if not has_animation(animation):
		return
	_anim.get_animation(animation).loop_mode = Animation.LOOP_LINEAR
	idle_animation = animation
	_play(animation, 1.0, true)


## Esconde una pieza del modelo por nombre (por ejemplo, el arma de Pipo).
func hide_part(part_name: String) -> void:
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if mesh.name.begins_with(part_name):
			mesh.visible = false


func has_animation(animation: StringName) -> bool:
	return _anim != null and _anim.has_animation(animation)


## Los nombres de todas sus animaciones.
func animations() -> Array[StringName]:
	var out: Array[StringName] = []
	if _anim != null:
		for one: String in _anim.get_animation_list():
			if one != "RESET":
				out.append(StringName(one))
	return out


## Lo deja quieto como un holograma: el material de cada malla pasa a ser `material`.
func freeze_as(material: Material, animation: StringName) -> void:
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if has_animation(animation):
		_anim.play(animation)
		_anim.seek(0.0, true)
		_anim.pause()


## Cuánto dura una animación (0 si no la tiene).
func length_of(animation: StringName) -> float:
	return _anim.get_animation(animation).length if has_animation(animation) else 0.0


## Acción de una vez (tirar, esquivar, el Llamado...). Dura `duration` segundos: si la
## animación es más larga, se acelera para entrar.
func play_action(animation: StringName, duration: float) -> void:
	if not has_animation(animation) or _down:
		return
	var length: float = _anim.get_animation(animation).length
	_action_left = maxf(duration, 0.05)
	_current = ""
	_stop_overlay()
	_play(animation, maxf(length / _action_left, 1.0), true)


## Corta la acción en curso (soltar la carga sin disparar).
func stop_action() -> void:
	_action_left = 0.0


## Animación de la parte de arriba (disparar caminando). Dura `duration` segundos: se estira para
## entrar justo o, con `loop`, se repite a su ritmo (el Riel del Croco).
func play_overlay(animation: StringName, duration: float, loop: bool = false) -> void:
	if not has_animation(animation) or _down or _action_left > 0.0:
		return
	if _overlay == null:
		_overlay = AnimationPlayer.new()
		_overlay.name = "Overlay"
		# Hermano del principal (mismo root_node ".."), agregado después: se procesa después.
		_anim.get_parent().add_child(_overlay)
		_overlay.add_animation_library(&"", AnimationLibrary.new())
	var library: AnimationLibrary = _overlay.get_animation_library(&"")
	if not library.has_animation(animation):
		library.add_animation(animation, _upper_body_copy(_anim.get_animation(animation)))
	_overlay_left = maxf(duration, 0.05)
	library.get_animation(animation).loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	_overlay.speed_scale = 1.0 if loop else library.get_animation(animation).length / _overlay_left
	_overlay.stop()
	_overlay.play(animation)
	_overlay.seek(0.0, true)


## Copia de la animación sin la cadera ni las piernas (el exportador de Blender guarda todos
## los huesos animados aunque la acción no los mueva).
func _upper_body_copy(source: Animation) -> Animation:
	var copy: Animation = source.duplicate(true)
	for i: int in range(copy.get_track_count() - 1, -1, -1):
		var bone: String = String(copy.track_get_path(i).get_concatenated_subnames())
		for lower: String in LOWER_BODY_BONES:
			if bone.begins_with(lower):
				copy.remove_track(i)
				break
	return copy


func stop_overlay() -> void:
	_stop_overlay()


func _stop_overlay() -> void:
	_overlay_left = 0.0
	if _overlay != null and _overlay.is_playing():
		_overlay.stop()


## Cada frame: quieto, caminando o corriendo según la velocidad. Caído: en el piso.
func update(speed: float, downed: bool, delta: float) -> void:
	if _anim == null:
		return
	if downed:
		if not _down:
			_down = true
			_action_left = 0.0
			_stop_overlay()
			_play("Down", 1.0, true)
		return
	_down = false
	if _overlay_left > 0.0:
		_overlay_left -= delta
		if _overlay_left <= 0.0:
			_stop_overlay()
	if _action_left > 0.0:
		_action_left -= delta
		return
	# Escala real en el mundo (incluye el agrandarse de la Furia): paso más largo, animación más lenta.
	var size: float = global_transform.basis.get_scale().x if is_inside_tree() else scale.x
	if speed < 0.4:
		_play(idle_animation, 1.0)
	elif speed < RUN_FROM or not has_animation(&"Run"):
		_play("Walk", speed / (WALK_STRIDE_SPEED * size))
	else:
		_play("Run", speed / (RUN_STRIDE_SPEED * size))


## Escondido (la Furia de Tali, la Posesión de Agucci) no se anima.
func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and _anim != null:
		_anim.active = visible


func _play(animation: String, speed: float, restart: bool = false) -> void:
	if not _anim.has_animation(animation):
		return
	_anim.speed_scale = speed
	if animation == _current and not restart:
		return
	_current = animation
	_anim.play(animation, BLEND)
	if restart:
		_anim.seek(0.0, true)


## Copia los materiales y les pone el contorno, como los enemigos.
## Prepara una malla que se agregó después (las armas de Agucci): contorno y materiales propios.
## Devuelve los materiales nuevos (para el destello al recibir daño).
func prepare_extra(mesh: MeshInstance3D) -> Array[StandardMaterial3D]:
	var before: int = materials.size()
	_prepare(mesh)
	return materials.slice(before)


func _prepare(mesh: MeshInstance3D) -> void:
	if mesh.mesh == null:
		return
	for i: int in mesh.mesh.get_surface_count():
		var original := mesh.get_active_material(i) as StandardMaterial3D
		var copy: StandardMaterial3D = original.duplicate() if original != null else StandardMaterial3D.new()
		# Colores pintados por vértice (los pliegues del Maestro: tools/modelos/maestro_colores.py).
		if mesh.mesh is ArrayMesh and (mesh.mesh as ArrayMesh).surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR:
			copy.vertex_color_use_as_albedo = true
		var outline := ShaderMaterial.new()
		outline.shader = OUTLINE_SHADER
		copy.next_pass = outline
		mesh.set_surface_override_material(i, copy)
		materials.append(copy)
