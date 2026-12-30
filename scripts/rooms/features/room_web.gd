class_name RoomWeb
extends Node3D
## Telaraña del Bosque Tuerto (Telarañas, 2026-12-09): frena a todos los que la pisan, como el
## barro, pero se rompe con unos golpes.

const TICK := 0.25
const SILK := Color(0.86, 0.86, 0.82)

@export var radius: float = 3.0
@export var hits_needed: int = 3

var _hits: int = 0
var _broken: bool = false
var _tick: float = 0.0
var _hurtbox: Hurtbox
var _visual: Node3D


## Lo que se le puede pedir desde otra compu (NetRoom).
const NET_METHODS: Array[StringName] = [&"take_blow"]


func _ready() -> void:
	add_to_group(&"room_webs")
	_hurtbox = Hurtbox.new()
	_hurtbox.team = DamageInfo.Team.ENEMIES
	_hurtbox.radius = radius
	_hurtbox.height = 1.2
	_hurtbox.is_prop = true
	add_child(_hurtbox)
	_visual = Node3D.new()
	add_child(_visual)
	_build()


func _build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(global_position)
	var silk := StandardMaterial3D.new()
	silk.albedo_color = Color(SILK, 0.75)
	silk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	silk.roughness = 0.4
	silk.emission_enabled = true
	silk.emission = SILK
	silk.emission_energy_multiplier = 0.15
	# Mancha blanquecina abajo para que se lea la zona.
	var under := StandardMaterial3D.new()
	under.albedo_color = Color(0.8, 0.8, 0.78, 0.18)
	under.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	Deco.cylinder(_visual, radius, radius, 0.01, Vector3(0, 0.02, 0), under, Vector3.ZERO, 24)
	# Hilos que salen del centro y vueltas en espiral (polígonos), un poco desparejos.
	var spokes: int = 10
	var angles: Array[float] = []
	for i: int in spokes:
		var a: float = TAU * i / spokes + rng.randf_range(-0.15, 0.15)
		angles.append(a)
		var tip := Vector3(cos(a), 0, sin(a)) * radius
		Deco.segment(_visual, Vector3(0, 0.06, 0), tip + Vector3.UP * 0.06, 0.025, 0.02, silk)
	var rings: int = int(radius / 0.55)
	for r: int in range(1, rings + 1):
		var dist: float = radius * r / (rings + 0.3)
		for i: int in spokes:
			if rng.randf() < 0.08:
				continue
			var a: float = angles[i]
			var b: float = angles[(i + 1) % spokes]
			var p := Vector3(cos(a), 0, sin(a)) * dist * rng.randf_range(0.95, 1.05) + Vector3.UP * 0.07
			var q := Vector3(cos(b), 0, sin(b)) * dist * rng.randf_range(0.95, 1.05) + Vector3.UP * 0.07
			Deco.segment(_visual, p, q, 0.018, 0.018, silk)
	# Un par de bichos envueltos (capullos) al costado.
	for i: int in 2:
		var a: float = rng.randf() * TAU
		Deco.blob(_visual, 0.22, 1.4, Vector3(cos(a), 0, sin(a)) * radius * 0.6 + Vector3.UP * 0.2,
				Deco.material(SILK.darkened(0.1), 0.8, 0.15, 2.0))


func contains(point: Vector3) -> bool:
	if _broken:
		return false
	var d := Vector2(point.x - global_position.x, point.z - global_position.z)
	return d.length() <= radius


func _physics_process(delta: float) -> void:
	if _broken:
		return
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = TICK
	for group: StringName in [&"players", &"enemies"]:
		for node: Node in get_tree().get_nodes_in_group(group):
			var body := node as Combatant
			if body != null and contains(body.global_position):
				body.status.apply(StatusEffects.SLOW, TICK + 0.2)


func is_targetable() -> bool:
	return not _broken


func receive_hit(info: DamageInfo) -> bool:
	if _broken or info.attacker_team != DamageInfo.Team.PLAYERS:
		return false
	if Net.room.hit_counts(self, info, &"take_blow"):
		take_blow()
	return true


func take_blow() -> void:
	if _broken:
		return
	_hits += 1
	Fx.ring_burst(get_parent(), global_position + Vector3.UP * 0.1, radius * 0.6, SILK, 0.2)
	_visual.scale = Vector3.ONE * (1.0 - 0.08 * _hits)
	if _hits >= hits_needed:
		tear()


## Se rompe: los hilos se encogen y desaparecen.
func tear() -> void:
	if _broken:
		return
	_broken = true
	_hurtbox.queue_free()
	Sound.play("swing", -4.0)
	Events.floating_text_requested.emit(global_position + Vector3.UP * 1.5, "¡Rota!", SILK)
	var fade: Tween = create_tween()
	fade.tween_property(_visual, "scale", Vector3(0.2, 0.2, 0.2), 0.3)
	fade.tween_callback(_visual.queue_free)
