class_name TurretModel
extends PlayerModel
## Modelo de la torreta de chatarra de Pipo. Lo usan la torreta de la habilidad (PipoTurret) y la
## que regala Pipo en su cabaña (AllyTurret), así las dos se ven igual.
##   - El lente (y la lucecita del cañón) toman el color que se le pase.
##   - La cabeza gira con el hueso "turn" (no tiene animación: la apunta el código).
##   - Se despliega al aparecer; Shoot va en la capa de arriba; Down al romperse.

## De dónde sale el tiro respecto de la base: alto, adelante y a su derecha (el cañón rotativo).
const MUZZLE_HEIGHT := 1.1
const MUZZLE_FORWARD := 0.75
const MUZZLE_RIGHT := 0.18

var skeleton: Skeleton3D
var _turn_bone: int = -1
var _turn_rest: Basis
var _turn_axis: Vector3 = Vector3.UP


func setup_turret(path: String, height: float, lens_color: Color) -> bool:
	if path == "" or not setup(path, height):
		return false
	for material: StandardMaterial3D in materials:
		if material.resource_name.begins_with("Torreta_Lente"):
			material.albedo_color = lens_color
			material.emission_enabled = true
			material.emission = lens_color
	var skeletons: Array[Node] = find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		skeleton = skeletons[0] as Skeleton3D
		_turn_bone = skeleton.find_bone("turn")
		if _turn_bone >= 0:
			_turn_rest = skeleton.get_bone_rest(_turn_bone).basis
			_turn_axis = (skeleton.get_bone_global_rest(_turn_bone).basis.inverse() * Vector3.UP).normalized()
	play_action(&"Deploy", 0.5)
	return true


## Gira la cabeza (yaw igual que un Node3D: 0 = mira a -Z).
func aim(yaw: float) -> void:
	if skeleton == null or _turn_bone < 0:
		return
	skeleton.set_bone_pose_rotation(_turn_bone, (_turn_rest * Basis(_turn_axis, yaw)).get_rotation_quaternion())


## Boca del cañón en el mundo para una torreta parada en `base` mirando con `yaw`.
static func muzzle(base: Vector3, yaw: float) -> Vector3:
	var forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
	return base + Vector3.UP * MUZZLE_HEIGHT + forward * MUZZLE_FORWARD + forward.cross(Vector3.UP) * MUZZLE_RIGHT
