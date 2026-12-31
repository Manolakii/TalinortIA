class_name AttackEffects
extends Node3D
## Efectos de los golpes de los jugadores (pedido del grupo, 2026-12-29): arco con núcleo claro,
## borde de color y estela; proyectiles con brillo; impacto con destello, chispas alargadas y marca
## en el piso; y un estallido al matar. Es solo dibujo: no toca daño, alcance ni tiempos.
##
## Cómo sumarlo a otro personaje:
##   1. Crear su EffectStyle en data/visual/effects/ y ponerlo en CharacterData.effect_style. Con eso
##      ya salen los impactos y las muertes (los pide HitEffects).
##   2. En su kit, usar strike() para los cortes, burst() para los golpes en área, beam() para los
##      rayos y dash_trail() para los dashes. Los tiros de un ProjectilePool se visten con
##      ProjectileGlow, y lo que vuela suelto con ThrownGlow.dress().
##   3. Marcar sus golpes fuertes con DamageInfo.mark_strong(): son los únicos con micro pausa y
##      sacudida (Combatant.receive_hit y CharacterKit.feel_hit).
##
## Contra la sopa de luces (los topes están en data/visual/effects/limits.tres): se mezcla en vez de
## sumar luz, no hay luces de verdad, hay un tope de destellos juntos y con más jugadores brilla
## menos. Los avisos enemigos se dibujan siempre encima de todo esto (Telegraph.DRAW_ORDER).

const LIMITS: EffectLimits = preload("res://data/visual/effects/limits.tres")
const ARC_SHADER: Shader = preload("res://assets/shaders/fx/strike_arc.gdshader")
const STAR_SHADER: Shader = preload("res://assets/shaders/fx/star_flash.gdshader")
const SPARK_SHADER: Shader = preload("res://assets/shaders/fx/long_spark.gdshader")
const MARK_SHADER: Shader = preload("res://assets/shaders/fx/ground_mark.gdshader")
const RING_SHADER: Shader = preload("res://assets/shaders/fx/shock_ring.gdshader")
const GROUP := &"attack_effects"

const ARCS := 18
const RINGS := 10
const BEAMS := 14
const STARS := 8
const MARKS := 12
const SPARKS := 10
const BIG_SPARKS := 6
const TRAILS := 10
const BOLTS := 6
const MARK_HEIGHT := 0.08
const SPARK_TIME := 0.24


## Una pieza del pool que está en pantalla.
class Piece:
	var node: MeshInstance3D
	var material: ShaderMaterial
	var age: float = 0.0
	var life: float = 0.0
	## Solo arcos: cuánto tarda en barrer.
	var sweep_time: float = 0.0
	## Solo destellos: tamaño y opacidad.
	var size: float = 1.0
	var opacity: float = 1.0


## Un rayo que se está apagando.
class Beam:
	var node: GlowBeam
	var age: float = 0.0
	var life: float = 0.0


## Un brillo que vuela hacia alguien.
class Flight:
	var glow: ThrownGlow
	var target: Node3D
	var goal: Vector3
	var speed: float


var _arcs: Array[Piece] = []
var _stars: Array[Piece] = []
var _marks: Array[Piece] = []
var _rings: Array[Piece] = []
var _beams: Array[Beam] = []
var _sparks: Array[CPUParticles3D] = []
var _big_sparks: Array[CPUParticles3D] = []
var _trails: Array[GlowTrail] = []
var _bolts: Array[ThrownGlow] = []
var _flights: Array[Flight] = []
var _next: Dictionary[StringName, int] = {}
## Hace cuánto salió cada destello y cada marca, para el tope de los que salen juntos.
var _recent_flashes := PackedFloat32Array()
var _recent_marks := PackedFloat32Array()
var _side: float = 1.0


func _ready() -> void:
	add_to_group(GROUP)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 2.0
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.0
	for i: int in ARCS:
		_arcs.append(_make_piece(plane, ARC_SHADER))
	for i: int in MARKS:
		_marks.append(_make_piece(plane, MARK_SHADER))
	for i: int in RINGS:
		_rings.append(_make_piece(plane, RING_SHADER))
	for i: int in BEAMS:
		var beam_piece := Beam.new()
		beam_piece.node = GlowBeam.new()
		add_child(beam_piece.node)
		_beams.append(beam_piece)
	for i: int in STARS:
		var star: Piece = _make_piece(quad, STAR_SHADER)
		star.node.custom_aabb = AABB(Vector3.ONE * -1.5, Vector3.ONE * 3.0)
		_stars.append(star)
	for i: int in SPARKS:
		_sparks.append(_make_sparks(7))
	for i: int in BIG_SPARKS:
		_big_sparks.append(_make_sparks(16))
	for i: int in TRAILS:
		var trail := GlowTrail.new()
		add_child(trail)
		_trails.append(trail)
	for i: int in BOLTS:
		var bolt := ThrownGlow.new()
		add_child(bolt)
		bolt.stop()
		_bolts.append(bolt)


## El de la sala donde está `node` (null si esa escena no tiene efectos, como en los tests).
static func of(node: Node) -> AttackEffects:
	if node == null or not node.is_inside_tree():
		return null
	return node.get_tree().get_first_node_in_group(GROUP) as AttackEffects


# --- Golpes ---

## Arco de un golpe, con el alcance y el ángulo reales del ataque. `strong`: más ancho y dura más.
## Cada golpe barre para el lado contrario del anterior.
static func strike(who: Node, style: EffectStyle, at: Vector3, direction: Vector3, reach: float,
		angle_deg: float, color: Color, strong: bool = false) -> void:
	var effects: AttackEffects = of(who)
	if effects == null or style == null:
		Fx.slash(who.get_parent(), at, direction, reach, angle_deg, color)
		return
	effects._strike(style, at, direction, reach, angle_deg, color, strong)


## Golpe en área (aplastones, explosiones, aplausos): onda que se abre hasta el radio real, con marca
## en el piso y destello si es fuerte.
static func burst(who: Node, style: EffectStyle, at: Vector3, radius: float, color: Color,
		strong: bool = false) -> void:
	var effects: AttackEffects = of(who)
	if effects == null or style == null:
		Fx.ring_burst(who.get_parent(), at, radius, color)
		return
	effects._burst(style, at, radius, color, strong)


## Rayo recto que se apaga afinándose. `width` es el ancho que se ve, en metros.
static func beam(who: Node, style: EffectStyle, from: Vector3, direction: Vector3, length: float,
		width: float, color: Color, strong: bool = false) -> void:
	var effects: AttackEffects = of(who)
	if effects == null or style == null:
		Fx.beam(who.get_parent(), from, direction, length, width, color)
		return
	var shot: Beam = effects._beams[effects._take(&"beam", BEAMS)]
	shot.node.paint(style, color, effects.brightness())
	shot.node.place_from(from, direction, length, width)
	shot.node.material.set_shader_parameter("fade", 0.0)
	shot.node.visible = true
	shot.age = 0.0
	shot.life = maxf(style.beam_time * (1.3 if strong else 1.0), 0.02)


## Estela de alguien que se lanza (dashes), durante `seconds`.
static func dash_trail(who: Node3D, style: EffectStyle, color: Color, width: float, seconds: float) -> void:
	var effects: AttackEffects = of(who)
	if effects == null or style == null:
		return
	var trail: GlowTrail = effects._trails[effects._take(&"trail", TRAILS)]
	var edge: Color = LIMITS.safe_color(color)
	trail.paint(style.core_color.lerp(edge, 0.12), edge, style.core_glow * effects.brightness(), 0.7)
	trail.follow(who, Vector3.UP * 0.9, width, style.trail_time * 1.8, seconds)


## Brillo que vuela hasta `target`. Solo dibujo: el golpe ya pegó.
static func fly(who: Node, style: EffectStyle, from: Vector3, target: Node3D, color: Color) -> void:
	var effects: AttackEffects = of(who)
	if effects == null or style == null:
		return
	var bolt: ThrownGlow = effects._bolts[effects._take(&"bolt", BOLTS)]
	for i: int in range(effects._flights.size() - 1, -1, -1):
		if effects._flights[i].glow == bolt:
			effects._flights.remove_at(i)
	bolt.global_position = from
	bolt.start(style, color, effects.brightness())
	var flight := Flight.new()
	flight.glow = bolt
	flight.target = target
	flight.goal = target.global_position + Vector3.UP
	flight.speed = style.bolt_speed
	effects._flights.append(flight)


func _strike(style: EffectStyle, at: Vector3, direction: Vector3, reach: float, angle_deg: float,
		color: Color, strong: bool) -> void:
	_side = -_side
	var arc: Piece = _arcs[_take(&"arc", ARCS)]
	var life: float = style.arc_time * (1.3 if strong else 1.0)
	_place(arc, at + Vector3.UP * style.arc_height, reach, life)
	arc.node.rotation = Vector3(0.0, atan2(-direction.x, -direction.z), 0.0)
	arc.node.rotate_object_local(Vector3.BACK, deg_to_rad(style.arc_tilt_deg) * _side)
	arc.sweep_time = style.arc_sweep_time * (1.5 if angle_deg > 300.0 else 1.0)
	_paint(arc, style, color)
	arc.material.set_shader_parameter("angle_deg", angle_deg)
	arc.material.set_shader_parameter("side", _side)
	arc.material.set_shader_parameter("width", minf(style.arc_width * (1.25 if strong else 1.0), 0.95))
	arc.material.set_shader_parameter("opacity", style.arc_opacity)
	arc.material.set_shader_parameter("core_width", 0.5 if color.get_luminance() < 0.2 else 1.0)
	# Un giro pasa por delante y por detrás de quien lo hace; un corte va por encima de los cuerpos.
	arc.material.set_shader_parameter("pull", 0.4 if angle_deg > 300.0 else 2.4)
	_update_arc(arc)


func _burst(style: EffectStyle, at: Vector3, radius: float, color: Color, strong: bool) -> void:
	var ring: Piece = _rings[_take(&"ring", RINGS)]
	_place(ring, Vector3(at.x, at.y + 0.25, at.z), radius, style.burst_time * (1.25 if strong else 1.0))
	_paint(ring, style, color)
	ring.material.set_shader_parameter("opacity", style.arc_opacity)
	ring.material.set_shader_parameter("seed", randf() * 50.0)
	ring.material.set_shader_parameter("fade", 0.0)
	if not strong:
		return
	if _fits(_recent_marks, LIMITS.max_marks):
		_mark(style, at, Vector3.RIGHT, color, radius * 0.75, style.mark_time * 1.6, 0.0)
	if _fits(_recent_flashes, LIMITS.max_flashes):
		_flash(style, at + Vector3.UP * 0.6, color, minf(radius, 3.0), style.death_flash_time)


# --- Impactos y muertes (los pide HitEffects) ---

func impact(style: EffectStyle, target: Node3D, away: Vector3, color: Color, strong: bool) -> void:
	var bigger: float = style.strong_scale if strong else 1.0
	var at: Vector3 = target.global_position + Vector3.UP
	_spray(_big_sparks if strong else _sparks, &"big_spark" if strong else &"spark", at,
			(away + Vector3.UP * 0.45).normalized(), 38.0, style, color, bigger)
	if _fits(_recent_flashes, LIMITS.max_flashes):
		_flash(style, at + away * 0.4, color, style.flash_size * bigger, style.flash_time * bigger,
				style.flash_opacity)
	if _fits(_recent_marks, LIMITS.max_marks):
		_mark(style, target.global_position, away, color, style.mark_size * bigger, style.mark_time * bigger, 1.0)


## Mucho más grande que un golpe: destello, chispas para todos lados, onda y marca. La nube de sombra
## violeta la sigue poniendo HitEffects.
func death(style: EffectStyle, target: Node3D, color: Color) -> void:
	var at: Vector3 = target.global_position
	_spray(_big_sparks, &"big_spark", at + Vector3.UP, Vector3.UP, 85.0, style, color, style.strong_scale * 1.15)
	_mark(style, at, Vector3.RIGHT, color, style.death_mark_size, style.mark_time * 1.8, 0.0)
	if not _fits(_recent_flashes, LIMITS.max_flashes):
		return
	_flash(style, at + Vector3.UP, color, style.death_flash_size, style.death_flash_time)
	_strike(style, at, Vector3.FORWARD, style.death_ring_radius, 360.0, color, false)


## Brillo según cuántos juegan.
func brightness() -> float:
	return LIMITS.brightness(get_tree().get_nodes_in_group(&"players").size())


## ¿Entra uno más dentro del tope de los que salen juntos? Si entra, lo anota.
func _fits(recent: PackedFloat32Array, limit: int) -> bool:
	if recent.size() >= limit:
		return false
	recent.append(LIMITS.burst_window)
	return true


func _flash(style: EffectStyle, at: Vector3, color: Color, size: float, life: float,
		opacity: float = 1.0) -> void:
	var star: Piece = _stars[_take(&"star", STARS)]
	_place(star, at, size * 0.5, life)
	star.size = size * 0.5
	star.opacity = opacity
	_paint(star, style, color)
	star.material.set_shader_parameter("turn", randf_range(0.2, 1.3))
	_update_star(star)


func _mark(style: EffectStyle, at: Vector3, away: Vector3, color: Color, size: float, life: float,
		lean: float) -> void:
	var mark: Piece = _marks[_take(&"mark", MARKS)]
	_place(mark, Vector3(at.x, MARK_HEIGHT, at.z), size, life)
	mark.node.rotation = Vector3(0.0, atan2(-away.z, away.x), 0.0)
	_paint(mark, style, color)
	mark.material.set_shader_parameter("lean", lean)
	mark.material.set_shader_parameter("seed", randf() * 50.0)
	mark.material.set_shader_parameter("opacity", style.mark_opacity)
	mark.material.set_shader_parameter("fade", 0.0)


func _spray(pool: Array[CPUParticles3D], key: StringName, at: Vector3, direction: Vector3, spread: float,
		style: EffectStyle, color: Color, bigger: float) -> void:
	var sparks: CPUParticles3D = pool[_take(key, pool.size())]
	sparks.global_position = at
	sparks.direction = direction
	sparks.spread = spread
	sparks.initial_velocity_min = style.spark_speed * 0.45 * bigger
	sparks.initial_velocity_max = style.spark_speed * bigger
	sparks.scale_amount_min = style.spark_length * 0.6 * bigger
	sparks.scale_amount_max = style.spark_length * 1.2 * bigger
	_paint_material((sparks.mesh as QuadMesh).material, style, color)
	sparks.restart()


# --- Pools ---

func _process(delta: float) -> void:
	_forget(_recent_flashes, delta)
	_forget(_recent_marks, delta)
	for arc: Piece in _arcs:
		if _advance(arc, delta):
			_update_arc(arc)
	for star: Piece in _stars:
		if _advance(star, delta):
			_update_star(star)
	for mark: Piece in _marks:
		if _advance(mark, delta):
			mark.material.set_shader_parameter("fade", mark.age / mark.life)
	for ring: Piece in _rings:
		if _advance(ring, delta):
			ring.material.set_shader_parameter("fade", ring.age / ring.life)
	for shot: Beam in _beams:
		if shot.node.visible:
			shot.age += delta
			shot.node.visible = shot.age < shot.life
			shot.node.material.set_shader_parameter("fade", shot.age / shot.life)
	for i: int in range(_flights.size() - 1, -1, -1):
		if _move_flight(_flights[i], delta):
			_flights.remove_at(i)


## Devuelve true cuando llegó.
func _move_flight(flight: Flight, delta: float) -> bool:
	if is_instance_valid(flight.target) and flight.target.is_inside_tree():
		flight.goal = flight.target.global_position + Vector3.UP
	flight.glow.global_position = flight.glow.global_position.move_toward(flight.goal, flight.speed * delta)
	if not flight.glow.global_position.is_equal_approx(flight.goal):
		return false
	flight.glow.stop()
	return true


func _forget(recent: PackedFloat32Array, delta: float) -> void:
	for i: int in range(recent.size() - 1, -1, -1):
		recent[i] -= delta
		if recent[i] <= 0.0:
			recent.remove_at(i)


func _advance(piece: Piece, delta: float) -> bool:
	if not piece.node.visible:
		return false
	piece.age += delta
	if piece.age >= piece.life:
		piece.node.visible = false
		return false
	return true


func _update_arc(arc: Piece) -> void:
	# Arranca ya empezado: el arco tiene que verse en el mismo cuadro del golpe.
	var sweep: float = minf(0.45 + 0.55 * arc.age / arc.sweep_time, 1.0)
	arc.material.set_shader_parameter("sweep", sweep * 1.02)
	arc.material.set_shader_parameter("fade", clampf((arc.age - arc.sweep_time) / (arc.life - arc.sweep_time), 0.0, 1.0))


func _update_star(star: Piece) -> void:
	var t: float = star.age / star.life
	# Se apaga achicándose: si solo se transparentara, el blanco pasaría por gris.
	star.node.scale = Vector3.ONE * star.size * (lerpf(0.75, 1.0, minf(t * 4.0, 1.0)) if t < 0.4
			else lerpf(1.0, 0.25, (t - 0.4) / 0.6))
	star.material.set_shader_parameter("opacity", star.opacity * (1.0 - smoothstep(0.7, 1.0, t)))


func _take(key: StringName, size: int) -> int:
	var index: int = _next.get(key, 0)
	_next[key] = (index + 1) % size
	return index


func _place(piece: Piece, at: Vector3, size: float, life: float) -> void:
	piece.node.visible = true
	piece.node.global_position = at
	piece.node.scale = Vector3.ONE * size
	piece.age = 0.0
	piece.life = maxf(life, 0.02)


func _paint(piece: Piece, style: EffectStyle, color: Color) -> void:
	_paint_material(piece.material, style, color)


func _paint_material(material: ShaderMaterial, style: EffectStyle, color: Color) -> void:
	var edge: Color = LIMITS.safe_color(color)
	material.set_shader_parameter("edge_color", edge)
	material.set_shader_parameter("core_color", style.core_color.lerp(edge, 0.12))
	material.set_shader_parameter("core_glow", style.core_glow * brightness())


func _make_piece(mesh: Mesh, shader: Shader) -> Piece:
	var piece := Piece.new()
	piece.material = ShaderMaterial.new()
	piece.material.shader = shader
	piece.node = MeshInstance3D.new()
	piece.node.mesh = mesh
	piece.node.material_override = piece.material
	piece.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.node.visible = false
	add_child(piece.node)
	return piece


func _make_sparks(amount: int) -> CPUParticles3D:
	var sparks := CPUParticles3D.new()
	sparks.emitting = false
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.amount = amount
	sparks.lifetime = SPARK_TIME
	sparks.local_coords = false
	sparks.particle_flag_align_y = true
	sparks.gravity = Vector3(0, -10, 0)
	sparks.damping_min = 14.0
	sparks.damping_max = 22.0
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.25))
	sparks.scale_amount_curve = shrink
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.5, Color(1, 1, 1, 0.95))
	sparks.color_ramp = fade
	var material := ShaderMaterial.new()
	material.shader = SPARK_SHADER
	var quad := QuadMesh.new()
	quad.material = material
	sparks.mesh = quad
	add_child(sparks)
	return sparks


## Dibuja una vez cada cosa escondida bajo el piso, para que se compile al entrar a la sala.
func prewarm(at: Vector3) -> void:
	var style := EffectStyle.new()
	_strike(style, at, Vector3.FORWARD, 1.0, 90.0, Color.WHITE, false)
	_burst(style, at, 1.0, Color.WHITE, false)
	beam(self, style, at, Vector3.RIGHT, 1.0, 0.2, Color.WHITE)
	_flash(style, at, Color.WHITE, 1.0, 0.2)
	_spray(_sparks, &"spark", at, Vector3.UP, 30.0, style, Color.WHITE, 1.0)
	_mark(style, at, Vector3.RIGHT, Color.WHITE, 1.0, 0.2, 1.0)
	_marks[posmod(_next[&"mark"] - 1, MARKS)].node.global_position = at
	_trails[0].draw_sample(at)
	_bolts[0].global_position = at
	_bolts[0].start(style, Color.WHITE)
	get_tree().create_timer(0.1).timeout.connect(_bolts[0].stop)
