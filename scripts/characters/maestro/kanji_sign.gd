class_name KanjiSign
extends Node3D
## El kanji que gira arriba de la cabeza del Maestro, con los trazos que dibujó el grupo (2026-12-31).
## Acá están también los dibujos y los colores de cada kanji: los usan el mundo, los efectos y el HUD.
##
## Al cambiar pega un saltito; al elegirlo destella en su color y se apaga. Detrás hay un Sprite3D vacío
## ("Seal") para cuando estén los sellos de papel: con ellos se usan los trazos en tinta (`ink()`).

const SHADER: Shader = preload("res://assets/shaders/kanji_sign.gdshader")
const DIR := "res://assets/textures/kanji/%s_%s.png"
const FILES: Array[String] = ["ataque_rojo", "reflejo_verde", "remolino_azul", "alma_negro"]
## Rojo (ataque), verde (reflejo), azul (remolino) y negro (alma).
const COLORS: Array[Color] = [Color("e0453a"), Color("4fbf6a"), Color("3f8fe0"), Color("1a1a1a")]
const DARK_EDGE := Color(0.05, 0.05, 0.07)
## El negro lleva borde y brillo turquesa: solo no se vería en un piso oscuro.
const SOUL_EDGE := Color("5fc9b8")
const PUNCH_TIME := 0.1
const PUNCH := 0.3
const PICK_TIME := 0.3

## Lado del dibujo y altura sobre el piso, en metros (vienen de los datos del Maestro).
var size: float = 1.15
var height: float = 2.95
var kanji: int = -1
var _quad: MeshInstance3D
var _material: ShaderMaterial
var _punch: float = 0.0
var _picked: float = -1.0


static func texture(index: int) -> Texture2D:
	return load(DIR % [FILES[index], "blanco"])


## El trazo en tinta, para ir sobre papel.
static func ink(index: int) -> Texture2D:
	return load(DIR % [FILES[index], "tinta"])


## Color del brillo y de los destellos.
static func glow_color(index: int) -> Color:
	return SOUL_EDGE if index == COLORS.size() - 1 else COLORS[index]


static func edge_color(index: int) -> Color:
	return SOUL_EDGE if index == COLORS.size() - 1 else DARK_EDGE


func _init() -> void:
	var seal := Sprite3D.new()
	seal.name = "Seal"
	seal.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	seal.no_depth_test = true
	seal.render_priority = 99
	add_child(seal)
	_quad = MeshInstance3D.new()
	_quad.mesh = QuadMesh.new()
	_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.render_priority = 100
	_quad.material_override = _material
	add_child(_quad)
	visible = false


func show_kanji(index: int) -> void:
	if visible and _picked < 0.0 and index == kanji:
		return
	kanji = index
	_picked = -1.0
	_punch = 1.0
	visible = true
	_material.set_shader_parameter("sign_tex", texture(index))
	_material.set_shader_parameter("fill", COLORS[index])
	_material.set_shader_parameter("edge", edge_color(index))
	_material.set_shader_parameter("glow", glow_color(index))
	_material.set_shader_parameter("flash", 0.0)
	_material.set_shader_parameter("fade", 1.0)
	_place()


## Lo eligió: destello de su color y se apaga.
func pick() -> void:
	if visible:
		_picked = 0.0


func dismiss() -> void:
	visible = false
	_picked = -1.0


func is_shown() -> bool:
	return visible and _picked < 0.0


func _process(delta: float) -> void:
	if not visible:
		return
	_punch = move_toward(_punch, 0.0, delta / PUNCH_TIME)
	if _picked >= 0.0:
		_picked += delta / PICK_TIME
		if _picked >= 1.0:
			dismiss()
			return
		_material.set_shader_parameter("flash", 1.0 - _picked)
		_material.set_shader_parameter("fade", 1.0 - _picked * _picked)
	_place()


func _place() -> void:
	var grow: float = 1.0 + PUNCH * _punch + (0.45 * _picked if _picked > 0.0 else 0.0)
	_quad.position.y = height + maxf(_picked, 0.0) * 0.35
	_quad.scale = Vector3.ONE * size * 1.3 * grow
