class_name KanjiWhirlpool
extends Node3D
## Kanji Azul del Maestro Uwey: un remolino en el piso que dura 4 s. Frena a los enemigos de
## adentro, los atrae despacio al centro (sin sacarles el control: el grupo pidió una atracción
## moderada) y les hace daño por segundo.

const COLOR := Color(0.35, 0.65, 1.0)
const TICK := 0.5
const SHADER: Shader = preload("res://assets/shaders/fx/whirlpool.gdshader")

var kit: MaestroKit
var _dps: float = 18.0
var _time_left: float = 4.0
var _tick: float = 0.0
var _visual: Node3D


func setup(owner_kit: MaestroKit, dps: float) -> void:
	kit = owner_kit
	_dps = dps
	_time_left = kit.kd.blue_duration
	_build()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(kit) or not is_instance_valid(kit.player):
		queue_free()
		return
	_time_left -= delta
	if _time_left <= 0.0:
		var tween: Tween = create_tween()
		tween.tween_property(_visual, "scale", Vector3(0.01, 1.0, 0.01), 0.25)
		tween.tween_callback(queue_free)
		set_physics_process(false)
		return
	var radius: float = kit.kd.blue_radius
	for hurtbox: Hurtbox in CombatQuery.in_circle(get_tree(), DamageInfo.Team.ENEMIES, global_position, radius):
		var enemy := hurtbox.receiver as Combatant
		if enemy == null:
			continue
		enemy.status.apply(StatusEffects.SLOW, 0.3)
		var to_center := Vector3(global_position.x - enemy.global_position.x, 0.0,
				global_position.z - enemy.global_position.z)
		if not Net.is_client and to_center.length() > 0.4 and not (enemy is GronkGigante):
			enemy.global_position += to_center.normalized() * minf(kit.kd.blue_pull_speed * delta, to_center.length())
	_tick -= delta
	if _tick <= 0.0:
		_tick = TICK
		var info: DamageInfo = kit.make_tick(_dps * TICK)
		info.tags.append(&"kanji")
		info.is_melee = false
		info.origin = global_position
		info.source = &"kanji:azul"
		Combat.deliver(info, CombatQuery.in_circle(get_tree(), DamageInfo.Team.ENEMIES, global_position, radius))


func _build() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * kit.kd.blue_radius * 2.0
	water.mesh = plane
	water.position.y = 0.12
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("edge_color", COLOR)
	water.material_override = material
	_visual.add_child(water)
	_visual.scale = Vector3(0.1, 1.0, 0.1)
	var tween: Tween = create_tween()
	tween.tween_property(_visual, "scale", Vector3.ONE, 0.25).set_ease(Tween.EASE_OUT)
