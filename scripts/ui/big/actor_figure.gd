class_name ActorFigure
extends Node3D
## Un personaje parado en un menú: su modelo con las armas en la mano, y las animaciones que se le pidan.
## Lo usan ActorStage (la guía) y la selección de personaje. Quien lo tiene lo mueve con advance().

## Cuánto espera quieto antes de repetir la habilidad.
const REST := 0.9

var model: PlayerModel
var _weapons: AgucciWeapons
var _croco_weapon: CrocoWeapon
var _moves: Array = []
var _move: int = 0
var _move_left: float = 0.0
var _once: bool = false


## `form`: la variante del modelo ("furia", "posesion") o "" para el de siempre.
func setup(data: CharacterData, form: StringName, color: Color, height: float = 2.0) -> void:
	var path: String = data.model_variants.get(form, data.model_path)
	if path == "":
		# Sin modelo, la misma cápsula que en el juego.
		add_child(_capsule(data, color))
		return
	model = PlayerModel.new()
	add_child(model)
	model.setup(path, height)
	if data.id == &"agucci":
		_weapons = AgucciWeapons.new()
		add_child(_weapons)
		_weapons.attach(model)
		if form == &"posesion":
			_weapons.add_shadow_fx(model)
	elif data.id == &"croco":
		_croco_weapon = CrocoWeapon.new()
		add_child(_croco_weapon)
		_croco_weapon.attach(model)


## Repite estas animaciones en orden, con una pausa entre vuelta y vuelta. Con `once`, las hace una vez.
func perform(moves: Array, once: bool = false) -> void:
	_moves = moves
	_move = 0
	_move_left = 0.12
	_once = once


func advance(delta: float) -> void:
	if model == null:
		return
	model.update(0.0, false, delta)
	if _moves.is_empty():
		return
	_move_left -= delta
	if _move_left > 0.0:
		return
	if _move >= _moves.size():
		_move = 0
		_move_left = REST
		if _once:
			_moves = []
		return
	var animation: StringName = StringName(_moves[_move])
	_move += 1
	var time: float = model.length_of(animation)
	model.play_action(animation, time)
	_move_left = time
	hold_weapon_for(animation)


## Saca el arma que va con esa animación.
func hold_weapon_for(animation: StringName) -> void:
	if _weapons != null:
		if String(animation).begins_with("Cut"):
			_weapons.draw_katana()
		elif animation == &"Shoot":
			_weapons.draw_smg()
	elif _croco_weapon != null:
		_croco_weapon.set_form(CrocoWeapon.FORM_OF.get(animation, CrocoWeapon.Form.PISTOL))
		_croco_weapon.charge = 1.0 if animation == &"Rail" else (0.6 if animation == &"Aim" else 0.0)
		if animation in [&"Shotgun", &"Pistol", &"Rifle", &"Snipe"]:
			_croco_weapon.fire(1.6 if animation != &"Rifle" else 0.8)


func _capsule(data: CharacterData, color: Color) -> Node3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = data.placeholder_radius
	mesh.height = data.placeholder_height
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position.y = data.placeholder_height * 0.5
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	var outline := ShaderMaterial.new()
	outline.shader = ComicActors.GAME_OUTLINE
	material.next_pass = outline
	node.material_override = material
	return node
