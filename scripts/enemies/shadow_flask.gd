class_name ShadowFlask
extends LobbedStone
## Frasco de fuego de sombra del Chamán (pedido del grupo, 2026-12-31: "una molotov de fuego violeta").
## Vuela como la piedra del Hondero, con el aviso naranja donde cae; pega al romperse y deja el piso
## prendido unos segundos (ShadowFire).

const GLASS := Color(0.5, 0.28, 0.85)
const RAG := Color(0.75, 0.68, 0.55)

var fire_dps: float = 9.0
var fire_time: float = 3.5
var _spin: Vector3


func launch(from: Vector3, to: Vector3, flight_time: float, radius: float, info: DamageInfo) -> void:
	super.launch(from, to, flight_time, radius, info)
	_spin = Vector3(randf_range(7.0, 10.0), 0.0, randf_range(-5.0, 5.0))
	var bottle := CylinderMesh.new()
	bottle.top_radius = 0.09
	bottle.bottom_radius = 0.19
	bottle.height = 0.42
	bottle.radial_segments = 8
	_stone.mesh = bottle
	_stone.material_override = Fx.flat_material(GLASS, 1.6)
	var neck := MeshInstance3D.new()
	var rag := CylinderMesh.new()
	rag.top_radius = 0.07
	rag.bottom_radius = 0.05
	rag.height = 0.2
	rag.radial_segments = 6
	neck.mesh = rag
	neck.position.y = 0.3
	neck.material_override = Fx.flat_material(RAG)
	_stone.add_child(neck)
	# La mecha, prendida: va con el frasco pero no gira.
	var flames := ShadowFlames.make(0.05, 2, 0.75)
	flames.top_level = true
	_stone.add_child(flames)
	flames.name = "Wick"
	flames.global_position = from
	Sound.play("swing", -6.0)


func _physics_process(delta: float) -> void:
	if not _landed:
		_stone.rotation += _spin * delta
		(_stone.get_node("Wick") as Node3D).global_position = _stone.global_position + Vector3.UP * 0.12
	super._physics_process(delta)


func _land() -> void:
	var at: Vector3 = _to
	var parent: Node = get_parent()
	var source := _info.attacker as Enemy if is_instance_valid(_info.attacker) else null
	super._land()
	if parent == null:
		return
	var fire := ShadowFire.new()
	fire.radius = _radius
	fire.dps = fire_dps
	fire.lifetime = fire_time
	fire.source = source
	if source != null:
		fire.damage_multiplier = source.damage_multiplier
	parent.add_child(fire)
	fire.global_position = at
	Fx.ring_burst(parent, at, _radius * 1.15, ShadowZone.SHADOW_COLOR.lightened(0.25), 0.3)
	Sound.play("vase", -6.0)
	Sound.play("shadow_fire", -4.0)
