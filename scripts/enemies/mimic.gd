class_name Mimic
extends TalinorteanoCegado
## Mimic (evento "Cofres sospechosos"): un cofre con dientes. Pedido del grupo: como castigo por
## elegir mal, sale ENORME y es un problema. Muerde rápido y con mucho alcance (con el aviso
## naranja de siempre) y, si te alejás, escupe un abanico de monedas truchas y dientes.

const BASE: PackedScene = preload("res://assets/models/props/mimico_base.glb")
const LID: PackedScene = preload("res://assets/models/props/mimico_tapa.glb")
## Tamaño del cofre (el original medía 1 m de ancho).
const SIZE := 2.0
## Aviso del escupitajo (lo multiplica la dificultad, como todos los avisos).
const SPIT_WINDUP := 0.7

var _lid: Node3D
var _spit_cooldown: float = 2.0
var _spit_time: float = -1.0
var _spit_direction: Vector3 = Vector3.FORWARD


func _ready() -> void:
	enemy_id = &"mimic"
	drops_gold = false  # el premio lo da el evento
	super._ready()


func _think(delta: float) -> void:
	if _spit_time >= 0.0:
		if status.has(StatusEffects.STUN) or status.has(StatusEffects.FEAR):
			_cancel_spit()
		else:
			stop(delta)
			_spit_time += delta
			if _spit_time >= SPIT_WINDUP * Scaling.current_windup():
				act(&"_spit")
			return
	_spit_cooldown -= delta
	super._think(delta)


## Si el objetivo se alejó, en vez de perseguirlo le escupe.
func _chase(delta: float) -> void:
	var target: Node3D = nearest_target()
	if target != null and _spit_cooldown <= 0.0:
		var distance: float = flat_distance_to(target.global_position)
		if distance > data.attack_range + 1.5 and distance <= data.projectile_range:
			facing = flat_direction_to(target.global_position)
			act(&"_start_spit")
			return
	super._chase(delta)


func _net_actions() -> Array[StringName]:
	return super._net_actions() + ([&"_start_spit", &"_spit"] as Array[StringName])


func _start_spit() -> void:
	_spit_time = 0.0
	_spit_cooldown = attack_interval_time()
	_spit_direction = facing
	telegraph.rotation.y = atan2(-facing.x, -facing.z)
	telegraph.show_sector(data.projectile_range * 0.6, data.spread_deg + 12.0, SPIT_WINDUP * Scaling.current_windup())
	# Abre la boca grande antes de escupir.
	var tween: Tween = create_tween()
	tween.tween_property(_lid, "rotation:x", -1.1, 0.25)


func _spit() -> void:
	_spit_time = -1.0
	telegraph.hide_telegraph()
	var pool: ProjectilePool = enemy_projectiles()
	for i: int in data.projectile_count:
		var t: float = float(i) / maxf(data.projectile_count - 1, 1) - 0.5
		var direction: Vector3 = _spit_direction.rotated(Vector3.UP, deg_to_rad(t * data.spread_deg))
		var info: DamageInfo = make_attack(0.6)
		info.is_melee = false
		info.knockback = 3.0
		pool.fire(global_position + Vector3.UP * 1.2 + direction * 1.4, direction,
				data.projectile_speed, data.projectile_range, 0.3, info, attack_team())
	var tween: Tween = create_tween()
	tween.tween_property(_lid, "rotation:x", -0.5, 0.3)
	Sound.play("shot", -4.0)


func _cancel_spit() -> void:
	if _spit_time >= 0.0:
		_spit_time = -1.0
		telegraph.hide_telegraph()
		_lid.rotation.x = -0.5


func _on_interrupted() -> void:
	_cancel_spit()
	super._on_interrupted()


func _build_body() -> void:
	visual = Node3D.new()
	visual.name = "Visual"
	add_child(visual)
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.1, 0.9, 0.8) * SIZE
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.45 * SIZE
	add_child(collision)
	# El mismo cofre de siempre, con dientes, lengua y ojos. Los modelos miran a +Z y el frente es -Z.
	var chest := Node3D.new()
	chest.rotation.y = PI
	chest.scale = Vector3.ONE * SIZE
	visual.add_child(chest)
	chest.add_child(BASE.instantiate())
	_lid = Node3D.new()
	_lid.position = Chest.HINGE
	chest.add_child(_lid)
	_lid.add_child(LID.instantiate())
	for material: StandardMaterial3D in EnemyModel.paint(chest, Color.WHITE):
		if _body_material == null:
			_body_material = material
		elif not material.emission_enabled:
			register_flash_material(material)
	# La boca abierta, con hambre.
	_lid.rotation.x = -0.5


func _build_extras() -> void:
	pass


## Mordisco: cierra la tapa de golpe.
func _swing_stick() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_lid, "rotation:x", 0.0, 0.05)
	tween.tween_property(_lid, "rotation:x", -0.5, 0.3)
	Events.camera_shake_requested.emit(Balance.combat.shake_light)
