class_name SkyShip
extends Node3D
## La nave del viaje (prototipo del Stage 2), con formas simples. El origen es el centro de la cubierta. En
## el vuelo queda quieta: lo que se mueve es la ciudad.

const DECK := Vector2(8.0, 7.0)
## De dónde viene cuando llega a buscarlos, y para dónde se va.
const AWAY := Vector3(-34.0, 5.0, -16.0)
const DOCK_TIME := 1.3

var _gates: Dictionary[int, StaticBody3D] = {}  # -1 = norte, 1 = sur
var _config: SkyPrototypeConfig
var _rng := RandomNumberGenerator.new()
var _flames: StandardMaterial3D
var _body: Node3D
var _time: float = 0.0
var _move: Tween


func setup(config: SkyPrototypeConfig) -> void:
	_config = config
	_rng.seed = 5
	SkyBuild.moves_freely(self)
	# Lo que se bambolea es el dibujo; el piso y las barandas, no.
	_body = Node3D.new()
	add_child(_body)
	var half: Vector2 = DECK * 0.5
	var builder := ComicBaker.painted_builder()
	for i: int in 4:
		SkyBuild.box(builder, Vector3(DECK.x / 4.0, 0.1, DECK.y), Vector3((i - 1.5) * DECK.x / 4.0, -0.05, 0),
				config.ship_color if i % 2 == 0 else config.ship_color.darkened(0.08), _rng)
	SkyBuild.box(builder, Vector3(DECK.x + 0.5, 0.7, DECK.y - 0.1), Vector3(0, -0.46, 0), config.hull_color, _rng)
	SkyBuild.box(builder, Vector3(DECK.x * 0.6, 0.9, DECK.y * 0.8), Vector3(0, -1.25, 0), config.hull_color.darkened(0.15), _rng)
	for side: float in [-1.0, 1.0]:
		# Alas con los motores.
		SkyBuild.box(builder, Vector3(2.0, 0.3, 2.6), Vector3(side * (half.x + 1.1), -0.5, 1.0), config.ship_color, _rng)
		SkyBuild.box(builder, Vector3(1.1, 1.0, 3.4), Vector3(side * (half.x + 2.2), -0.5, 1.2), config.hull_color, _rng)
		SkyBuild.rail(self, builder, Vector2(side * half.x, -half.y), Vector2(side * half.x, half.y), config.trim_color, _rng)
	SkyBuild.mesh(_body, builder)
	_flames = Fx.flat_material(config.light_color, 1.6)
	for side: float in [-1.0, 1.0]:
		var flame := MeshInstance3D.new()
		var shape := BoxMesh.new()
		shape.size = Vector3(0.7, 0.6, 0.5)
		flame.mesh = shape
		flame.material_override = _flames
		flame.position = Vector3(side * (half.x + 2.2), -0.5, 3.1)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body.add_child(flame)
	close(-1)
	close(1)


func _process(delta: float) -> void:
	_time += delta
	# Siempre un pelo por debajo del piso: si sube, tapa los aros de los jugadores.
	_body.position.y = (sin(_time * 1.7) - 1.0) * 0.03
	_flames.emission_energy_multiplier = 1.6 + sin(_time * 23.0) * 0.4


## `side`: -1 = norte, 1 = sur.
func close(side: int) -> void:
	if _gates.has(side):
		return
	var builder := ComicBaker.painted_builder()
	var half: float = DECK.x * 0.5
	var body: StaticBody3D = SkyBuild.wall(self, Vector3(DECK.x, 2.0, 0.3), Vector3(0, 1.0, side * DECK.y * 0.5))
	SkyBuild.box(builder, Vector3(half * 2.0, 0.12, 0.16), Vector3(0, -0.18, 0), _config.trim_color, _rng)
	SkyBuild.box(builder, Vector3(half * 2.0, 0.12, 0.16), Vector3(0, -0.55, 0), _config.trim_color, _rng)
	SkyBuild.mesh(body, builder)
	_gates[side] = body


func open(side: int) -> void:
	if _gates.has(side):
		_gates[side].queue_free()
		_gates.erase(side)


## Lugar en la cubierta para el jugador `index`, en el mundo.
func spot(index: int) -> Vector3:
	return global_position + Vector3(-2.4 + 1.6 * index, 0.0, 0.6 if index % 2 == 0 else -0.6)


func world_deck() -> Rect2:
	return Rect2(Vector2(global_position.x, global_position.z) - DECK * 0.5, DECK)


## Llega volando hasta `at` (en las coordenadas de su padre).
func arrive(at: Vector3) -> Tween:
	visible = true
	_move = create_tween()
	_move.tween_property(self, "position", at, DOCK_TIME).from(at + AWAY).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return _move


func leave() -> void:
	if _move != null:
		_move.kill()
	var tween: Tween = create_tween()
	tween.tween_property(self, "position", position + AWAY * Vector3(1.0, -2.0, -1.0), 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)
