class_name PipoGunGlow
extends RefCounted
## El arma de Pipo se energiza con la Racha de Cuartel (pedido del grupo, 2026-11-27):
##   - Las bobinas de Tesla, las cuentas de la boca y las ranuras del tambor se prenden de a poco.
##   - Desde un cuarto de la racha aparecen rayos que titilan (dos juegos que se alternan al azar).
## Usa los materiales del modelo por nombre (Pipo_Energia, Pipo_RayosA, Pipo_RayosB).

const ENERGY_OFF := Color(0.20, 0.24, 0.30)
const ENERGY_ON := Color(0.45, 0.78, 1.0)
const BOLT_COLOR := Color(0.75, 0.9, 1.0)
## Desde qué parte de la racha aparecen los rayos.
const BOLTS_FROM := 0.25

## Luz azul en el arma: crece con la carga y destella con los rayos.
## Azul bien azul: sobre el pasto no tiene que parecer verde agua (reservado para curar).
const LIGHT_COLOR := Color(0.3, 0.45, 1.0)
const LIGHT_ENERGY := 1.1
const LIGHT_RANGE := 2.4

var _energy: Array[StandardMaterial3D] = []
var _light: OmniLight3D
var _bolts: Array[StandardMaterial3D] = []
var _flicker_left: float = 0.0
var _time: float = 0.0
var _flash: bool = false
## Cuánto está cargada (0 a 1), suavizado para que no salte de golpe.
var level: float = 0.0


func setup(model: PlayerModel) -> bool:
	for material: StandardMaterial3D in model.materials:
		var material_name: String = material.resource_name
		if material_name.begins_with("Pipo_Energia"):
			material.emission_enabled = true
			_energy.append(material)
		elif material_name.begins_with("Pipo_Rayos"):
			material.next_pass = null  # sin contorno: son rayitos
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.emission_enabled = true
			_bolts.append(material)
	var skeletons: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty() and (skeletons[0] as Skeleton3D).find_bone("gun") >= 0:
		var attachment := BoneAttachment3D.new()
		attachment.bone_name = "gun"
		skeletons[0].add_child(attachment)
		_light = OmniLight3D.new()
		_light.light_color = LIGHT_COLOR
		_light.omni_range = LIGHT_RANGE
		_light.shadow_enabled = false
		_light.light_energy = 0.0
		attachment.add_child(_light)
	update(0.0, 1.0)
	return not _energy.is_empty()


## charge: racha actual / tope (0 a 1).
func update(charge: float, delta: float) -> void:
	_time += delta
	level = move_toward(level, clampf(charge, 0.0, 1.0), delta * 2.5)
	var pulse: float = 1.0 + sin(_time * 9.0) * 0.25 * level
	for material: StandardMaterial3D in _energy:
		material.albedo_color = ENERGY_OFF.lerp(ENERGY_ON, level)
		material.emission = ENERGY_ON
		material.emission_energy_multiplier = pow(level, 1.2) * 7.0 * pulse
	if _light != null:
		_light.light_energy = level * LIGHT_ENERGY * pulse + (0.8 if _flash else 0.0)
	_flicker_left -= delta
	if _flicker_left > 0.0:
		return
	_flicker_left = randf_range(0.04, 0.09)
	var bolt_power: float = clampf((level - BOLTS_FROM) / (1.0 - BOLTS_FROM), 0.0, 1.0)
	_flash = false
	for material: StandardMaterial3D in _bolts:
		# Con más racha, más seguido se ven los rayos.
		var on: bool = bolt_power > 0.0 and randf() < 0.25 + 0.65 * bolt_power
		material.albedo_color = Color(BOLT_COLOR, 1.0 if on else 0.0)
		material.emission = BOLT_COLOR
		material.emission_energy_multiplier = (4.0 + 6.0 * bolt_power) if on else 0.0
		_flash = _flash or on
