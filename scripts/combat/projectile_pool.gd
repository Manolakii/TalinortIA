class_name ProjectilePool
extends Node3D
## Pool de proyectiles simples (piedras, balas): se reutilizan en vez de crear nodos.
## Cada proyectil va en línea recta y le pega al primer objetivo que toca.

class Shot:
	var node: MeshInstance3D
	var active: bool = false
	var velocity: Vector3
	var traveled: float
	var max_range: float
	var radius: float
	var info: DamageInfo
	var target_team: DamageInfo.Team
	var on_hit: Callable
	var on_expire: Callable
	## Brillo y cola (null = sin efectos).
	var glow: ProjectileGlow
	var comet: GlowBeam

var _shots: Array[Shot] = []
var _mesh: Mesh
var _material: Material
## Cómo se ven los tiros de este pool (null = la malla sola, como los de los enemigos).
var glow: ProjectileGlow


## `mesh` y `material` definen cómo se ve cada proyectil de este pool.
func setup(mesh: Mesh, material: Material, size: int = 16) -> void:
	_mesh = mesh
	_material = material
	for i: int in size:
		_add_shot()


## Dispara. `info` es la plantilla del golpe (ya con el crítico tirado).
## `on_hit(target: Node3D, info: DamageInfo)` se llama si conecta.
func fire(from: Vector3, direction: Vector3, speed: float, max_range: float, radius: float,
		info: DamageInfo, target_team: DamageInfo.Team, on_hit: Callable = Callable(),
		on_expire: Callable = Callable(), look: ProjectileGlow = null) -> void:
	if target_team == DamageInfo.Team.ENEMIES:
		Sound.play("shot", -12.0)
	var shot: Shot = _free_shot()
	shot.active = true
	shot.velocity = direction.normalized() * speed
	shot.traveled = 0.0
	shot.max_range = max_range
	shot.radius = radius
	shot.info = info
	shot.target_team = target_team
	shot.on_hit = on_hit
	shot.on_expire = on_expire
	shot.node.global_position = from
	shot.node.visible = true
	_dress(shot, look if look != null else glow)


func _physics_process(delta: float) -> void:
	for shot: Shot in _shots:
		if not shot.active:
			_fade_comet(shot)
			continue
		var step: Vector3 = shot.velocity * delta
		var from: Vector3 = shot.node.global_position
		var to: Vector3 = from + step
		shot.node.global_position = to
		shot.traveled += step.length()
		if shot.glow == null or shot.glow.tumble:
			shot.node.rotate_x(delta * 14.0)
		else:
			shot.node.rotate_object_local(shot.glow.mesh_basis.inverse() * Vector3.BACK, delta * shot.glow.spin * TAU)
		if shot.glow != null:
			shot.comet.place(to, shot.velocity, minf(shot.traveled, shot.glow.tail), shot.glow.width)
		var hits: Array[Hurtbox] = CombatQuery.in_line(get_tree(), shot.target_team, from, to,
				shot.radius * 2.0)
		if not hits.is_empty():
			var target: Hurtbox = _closest(hits, from)
			var info: DamageInfo = shot.info.clone()
			info.origin = from - shot.velocity.normalized()
			if target.take_hit(info) and shot.on_hit.is_valid():
				shot.on_hit.call(target.receiver, info)
			_release(shot)
		elif shot.traveled >= shot.max_range:
			_release(shot)
			if shot.on_expire.is_valid():
				shot.on_expire.call(to)


func _closest(hits: Array[Hurtbox], from: Vector3) -> Hurtbox:
	var best: Hurtbox = hits[0]
	for hurtbox: Hurtbox in hits:
		if hurtbox.global_position.distance_to(from) < best.global_position.distance_to(from):
			best = hurtbox
	return best


## Borra todos los tiros que están en el aire.
func clear() -> void:
	for shot: Shot in _shots:
		if shot.active:
			_release(shot)


func _release(shot: Shot) -> void:
	shot.active = false
	shot.node.visible = false


# --- Efectos ---

func _dress(shot: Shot, look: ProjectileGlow) -> void:
	shot.glow = look
	shot.node.mesh = look.mesh if look != null and look.mesh != null else _mesh
	shot.node.material_override = look.mesh_material if look != null and look.mesh != null else _material
	if look == null:
		if shot.comet != null:
			shot.comet.visible = false
		return
	if shot.comet == null:
		shot.comet = GlowBeam.new(look.material)
		add_child(shot.comet)
	look.refresh(self)
	shot.comet.material_override = look.material
	if not look.tumble:
		shot.node.basis = Basis.looking_at(shot.velocity) * look.mesh_basis
	shot.comet.place(shot.node.global_position, shot.velocity, look.width * 0.6, look.width)
	shot.comet.visible = true
	shot.node.reset_physics_interpolation()
	shot.comet.reset_physics_interpolation()


## Cuando el tiro termina, la cola alcanza a la punta en vez de cortarse de golpe.
func _fade_comet(shot: Shot) -> void:
	if shot.comet == null or not shot.comet.visible:
		return
	var left: float = shot.comet.global_basis.x.length() * 0.45
	if left < 0.15:
		shot.comet.visible = false
		return
	shot.comet.place(shot.comet.global_position, shot.velocity, left, shot.glow.width)


func _free_shot() -> Shot:
	for shot: Shot in _shots:
		if not shot.active:
			return shot
	return _add_shot()


func _add_shot() -> Shot:
	var shot := Shot.new()
	shot.node = MeshInstance3D.new()
	shot.node.mesh = _mesh
	shot.node.material_override = _material
	shot.node.visible = false
	add_child(shot.node)
	_shots.append(shot)
	return shot
