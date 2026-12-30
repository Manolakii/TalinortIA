class_name SkyExit
extends Node3D
## Cartel de salida (prototipo del Stage 2): el premio flotando, como en las puertas, arriba de la nave o del
## puente. En el prototipo los premios no se cobran.

signal chosen(way: int)

const USE_RADIUS := 2.4
const ICON_HEIGHT := 3.0

var way: int = 0
var _icon: Node3D
var _prompt: Label3D
var _time: float = 0.0


func setup(which: int, reward: int, title: String, prompt: String) -> void:
	way = which
	_icon = Node3D.new()
	_icon.position.y = ICON_HEIGHT
	add_child(_icon)
	var color: Color = ComicDoor.STYLE.reward_color(reward)
	var pieces: Array[Array] = ComicDoorMeshes.coins(color) if reward == RoomKind.Reward.GOLD else ComicDoorMeshes.gem(color)
	for piece: Array in pieces:
		var material := ShaderMaterial.new()
		material.shader = ComicDoor.PRIZE_SHADER
		material.set_shader_parameter("base_color", piece[1])
		material.set_shader_parameter("power", 1.0)
		var mesh := MeshInstance3D.new()
		mesh.mesh = piece[0]
		mesh.transform = piece[2]
		mesh.material_override = material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_icon.add_child(mesh)
	# Los tres en el mismo punto, separados en pantalla: así no se pisan con la cámara inclinada.
	_label(title, 44, Color.WHITE, 46.0)
	_label(RoomKind.reward_name(reward) + " (de adorno)", 28, RoomDoor.NOTE_COLOR, 0.0)
	_prompt = _label(prompt + " (E / X)", 40, RoomDoor.GOLD, -50.0)
	_prompt.visible = false


func _label(text: String, size: int, color: Color, up: float) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.01
	label.outline_size = 12
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position.y = 1.2
	label.offset.y = up
	add_child(label)
	return label


func _process(delta: float) -> void:
	_time += delta
	_icon.position.y = ICON_HEIGHT + sin(_time * 1.9) * 0.14
	_icon.rotation = Vector3(-0.35, sin(_time * 1.3) * 0.4, 0)


func _physics_process(_delta: float) -> void:
	var near: PlayerCharacter = _nearest_player()
	_prompt.visible = near != null
	if near != null and near.slot.input.just_pressed(PlayerInput.Action.INTERACT):
		chosen.emit(way)


func _nearest_player() -> PlayerCharacter:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerCharacter
		if player == null or player.is_remote() or player.health.is_dead or player.menu_locked:
			continue
		var offset: Vector3 = player.global_position - global_position
		if Vector2(offset.x, offset.z).length() <= USE_RADIUS:
			return player
	return null
