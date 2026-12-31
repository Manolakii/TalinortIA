class_name ShadowFire
extends ShadowZone
## El piso prendido con fuego de sombra: la zona de siempre, con llamas. Se apaga sola.

const OUT_TIME := 0.5

var _flames: ShadowFlames
var _light: OmniLight3D


func _ready() -> void:
	super._ready()
	damage_name = &"fuego de sombra"
	# El golpe del frasco ya pegó: el fuego empieza a quemar medio segundo después, así se puede salir.
	_tick = TICK
	_flames = ShadowFlames.make(radius * 0.86, maxi(roundi(radius * radius * 5.0), 6), 1.7)
	_flames.position.y = 0.05
	add_child(_flames)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.62, 0.35, 1.0)
	_light.light_energy = 1.5
	_light.omni_range = radius + 2.5
	_light.position.y = 1.0
	add_child(_light)


func _physics_process(delta: float) -> void:
	if _flames != null and _age + delta >= lifetime - OUT_TIME:
		_flames.put_out(OUT_TIME)
		_flames = null
		create_tween().tween_property(_light, "light_energy", 0.0, OUT_TIME)
	super._physics_process(delta)
