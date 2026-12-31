class_name Vase
extends StaticBody3D
## Vasija: se rompe de un golpe. A veces trae un honguito que cura (para cualquiera) y, a veces, oro (GDD: 2 a 6 en el Stage 1) solo para
## el jugador que la rompió (pedido del grupo: si no, todos se llenaban de oro).
## Tiene un Hurtbox de "objeto": se le puede pegar, pero el apuntado no la busca.

const CLAY := Color(0.62, 0.36, 0.22)

## Vasija "con oro" (las que caen de los puestos del Mercado abandonado): siempre trae oro.
var rich: bool = false

var _broken: bool = false
var _visual: Node3D
var _hurtbox: Hurtbox


func _ready() -> void:
	collision_layer = 512
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 0.32
	cylinder.height = 0.9
	shape.shape = cylinder
	shape.position.y = 0.45
	add_child(shape)
	_visual = Node3D.new()
	add_child(_visual)
	var clay := StandardMaterial3D.new()
	clay.albedo_color = CLAY
	clay.roughness = 0.85
	var body := MeshInstance3D.new()
	var belly := SphereMesh.new()
	belly.radius = 0.36
	belly.height = 0.62
	body.mesh = belly
	body.position.y = 0.34
	body.material_override = clay
	_visual.add_child(body)
	var neck := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 0.2
	tube.bottom_radius = 0.15
	tube.height = 0.26
	neck.mesh = tube
	neck.position.y = 0.72
	neck.material_override = clay
	_visual.add_child(neck)
	_hurtbox = Hurtbox.new()
	_hurtbox.team = DamageInfo.Team.ENEMIES
	_hurtbox.radius = 0.4
	_hurtbox.height = 1.0
	_hurtbox.is_prop = true
	add_child(_hurtbox)
	add_to_group(&"breakables")


## Lo que se le puede pedir desde otra compu (NetRoom).
const NET_METHODS: Array[StringName] = [&"break_open"]


func is_targetable() -> bool:
	return not _broken


func receive_hit(info: DamageInfo) -> bool:
	if _broken or info.attacker_team != DamageInfo.Team.PLAYERS:
		return false
	if Net.decides(info.attacker):
		smash(_breaker_of(info.attacker))
	return true


## Rompe la vasija. El oro (si tiene) es de `breaker`; sin dueño, del jugador más cercano.
func smash(breaker: PlayerCharacter = null) -> void:
	if _broken:
		return
	if breaker == null:
		breaker = _nearest_player()
	var mushroom_chance: float = Balance.economy.vase_mushroom_chance
	if breaker != null and RunState.has_special(breaker.slot.index, &"hongos_suerte"):
		mushroom_chance += 0.15  # Hongos de la suerte (reliquia)
	var mushroom: bool = RunState.rng.randf() < mushroom_chance
	Net.room.share(self, &"break_open", [breaker.slot.index if breaker != null else -1, mushroom])
	break_open(breaker.slot.index if breaker != null else -1, mushroom)


## Se rompe, con o sin honguito. `breaker_index`: de quién es el oro (-1 = nadie).
func break_open(breaker_index: int, with_mushroom: bool) -> void:
	if _broken:
		return
	_broken = true
	Sound.play("vase", -3.0)
	collision_layer = 0
	_hurtbox.queue_free()
	if breaker_index >= 0 and Net.is_mine(breaker_index):
		_give_gold(breaker_index)
	if with_mushroom:
		var mushroom := HealMushroom.new()
		mushroom.heal_amount = Balance.economy.mushroom_heal
		get_parent().add_child(mushroom)
		mushroom.global_position = RoomGround.nearest(self, global_position + Vector3(0.6, 0.0, 0.5), 0.4)
	_burst()


func _give_gold(index: int) -> void:
	var breaker: PlayerCharacter = null
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerCharacter
		if player != null and player.slot != null and player.slot.index == index:
			breaker = player
	var economy: EconomyConfig = Balance.economy
	if breaker != null and (rich or RunState.rng.randf() < economy.vase_drop_chance):
		var amount: int = Loot.amount_for(economy.vase_gold, RunState.stage)
		if RunState.has_special(breaker.slot.index, &"vasija_sin_fondo"):
			amount *= 2
		Loot.drop(get_parent(), global_position, breaker, amount)
	# Tótem cerámico (reliquia): cada vasija suma 1 de daño al golpe común (hasta 40).
	if breaker != null and RunState.has_special(breaker.slot.index, &"totem_ceramico") \
			and RunState.get_bonus(breaker.slot.index, &"totem_vasijas") < SpecialItemEffects.TOTEM_MAX:
		RunState.add_bonus(breaker.slot.index, &"totem_vasijas", 1)


func _burst() -> void:
	Fx.ring_burst(get_parent(), global_position, 0.9, CLAY.lightened(0.2), 0.2)
	# Pedazos que saltan.
	for i: int in 5:
		var shard := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.16, 0.05, 0.12)
		shard.mesh = box
		shard.material_override = Fx.flat_material(CLAY)
		add_child(shard)
		shard.position = Vector3(0, 0.4, 0)
		var angle: float = TAU * i / 5.0
		var out := Vector3(cos(angle), 0.0, sin(angle)) * 0.8
		var tween: Tween = shard.create_tween()
		tween.set_parallel(true)
		tween.tween_property(shard, "position", out + Vector3.UP * 0.05, 0.35).set_ease(Tween.EASE_OUT)
		tween.tween_property(shard, "rotation", Vector3(2.0, angle, 1.0), 0.35)
	_visual.queue_free()
	var cleanup: Tween = create_tween()
	cleanup.tween_interval(1.2)
	cleanup.tween_callback(queue_free)


## Quién la rompió: el jugador, o el dueño de la tortuga del Maestro.
func _breaker_of(attacker: Node) -> PlayerCharacter:
	if not is_instance_valid(attacker):
		return null
	if attacker is PlayerCharacter:
		return attacker
	if attacker is SpiritTurtle and is_instance_valid(attacker.kit):
		return (attacker.kit as CharacterKit).player
	return null


func _nearest_player() -> PlayerCharacter:
	var best: PlayerCharacter = null
	var best_distance: float = INF
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerCharacter
		if player == null or player.is_out():
			continue
		var d: float = player.global_position.distance_to(global_position)
		if d < best_distance:
			best_distance = d
			best = player
	return best
