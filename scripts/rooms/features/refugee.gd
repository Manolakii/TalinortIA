class_name Refugee
extends Combatant
## Refugiado del Bosque Tuerto (Refugio de Pipo, 2026-12-03; LORE: Pipo escondió refugiados en el
## bosque). No pelea: se queda agachado y los Agucci lo atacan. Si sobreviven todos, premio extra.

const COLOR := Color(0.5, 0.77, 0.91)

## Lo que se le puede pedir desde otra compu (NetRoom).
const NET_METHODS: Array[StringName] = [&"net_vitals"]

var _visual: Node3D
var _label: Label3D


func setup(max_health: float) -> void:
	collision_layer = 0
	collision_mask = 0
	_visual = Node3D.new()
	add_child(_visual)
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.32
	capsule.height = 1.2
	body.mesh = capsule
	body.position.y = 0.6
	var material := Fx.flat_material(COLOR)
	body.material_override = material
	_visual.add_child(body)
	setup_combatant(DamageInfo.Team.PLAYERS, max_health, 0.35, 1.2, _visual)
	register_flash_material(material)
	add_to_group(&"enemy_targets")
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 40
	_label.outline_size = 10
	_label.position.y = 1.8
	_label.modulate = COLOR
	add_child(_label)
	health.changed.connect(func(current: float, maximum: float) -> void:
		_label.text = "%d" % ceili(current) if current < maximum else "")
	health.damaged.connect(func(_info: DamageInfo) -> void: Net.room.order(self, &"net_vitals", [health.current]))
	health.died.connect(func(_info: DamageInfo) -> void:
		remove_from_group(&"enemy_targets")
		Events.floating_text_requested.emit(global_position + Vector3.UP * 2.0, "¡Un refugiado cayó!", Color(1.0, 0.6, 0.6))
		var tween: Tween = create_tween()
		tween.tween_property(_visual, "scale", Vector3(1, 0.1, 1), 0.3))


## Online: la vida que dice el anfitrión.
func net_vitals(current: float) -> void:
	if not Net.is_client or health.is_dead:
		return
	if current <= 0.0:
		var info := DamageInfo.new()
		info.amount = 999999.0
		health.apply_damage(info)
	elif not is_equal_approx(current, health.current):
		if current < health.current:
			flash()
		health.current = current
		health.changed.emit(current, health.max_health)


func can_be_targeted_by_enemies() -> bool:
	return is_targetable()


## Los Agucci van primero por ellos.
func target_priority() -> float:
	return 0.7
