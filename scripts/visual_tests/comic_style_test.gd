extends Node3D
## Prueba de estilo cómic inspirada en Hades (2026-12-29, pedido del grupo). Es una escena aparte:
## no la usa el juego y no cambia ninguna sala.
##
## El mismo pedazo de sala se ve de dos maneras, y se cambia con TAB:
##   actual: el piso, el pasto, las rocas, los árboles y la pared del juego, tal cual.
##   cómic: las mismas piezas, en el mismo lugar y con el mismo choque, con otro dibujo.
## Con P arranca una pelea de 4 jugadores contra 8 enemigos: al P1 lo manejás vos y los demás van
## solos. Es para ver cómo se lee el caos: nadie muere y no se guarda nada en la partida.
## Sin la pelea se puede caminar pero no pegar. Cada tanto salta un crítico y un aviso de ataque, para ver
## cómo se leen los efectos sobre cada fondo.
## El estilo no está acá: son ComicScenery, ComicActors y data/visual/comic_style.tres, los mismos que
## usan las salas de la partida.

const PLAYER_SCENE: PackedScene = preload("res://scenes/characters/player_character.tscn")
const STYLE: ComicStyle = preload("res://data/visual/comic_style.tres")
## Hasta dónde hay pasto.
const GRASS_AREA := Rect2(-24, -15, 48, 30)

@export var start_comic: bool = true
@export var character_id: StringName = &"tali"
@export_group("Luz del aspecto actual")
@export var game_environment: Environment
@export var game_sun_color: Color = Color(1, 0.91, 0.78)
@export var game_sun_energy: float = 1.5

@onready var _environment: WorldEnvironment = $WorldEnvironment
@onready var _sun: DirectionalLight3D = $Sun
@onready var _ground: GroundWithGrass = $Ground
@onready var _wall: StaticBody3D = $Wall
@onready var _rocks: Node3D = $Rocks
@onready var _trees: Node3D = $Trees
@onready var _camera: SharedCamera = $SharedCamera
@onready var _hit_effects: HitEffects = $HitEffects
@onready var _occlusion: OcclusionHelper = $Occlusion
@onready var _label: Label = $Hint/Label

## Personajes de la pelea, en orden de P1 a P4, y a qué distancia pelea cada uno.
const FIGHTERS: Array[Array] = [[&"tali", 5.0], [&"agucci", 2.0], [&"pipo", 6.0], [&"champaka", 2.0]]
const FIGHT_ENEMIES: Array[StringName] = [&"talinorteano_cegado", &"soldado_agucci", &"talinorteano_cegado",
	&"soldado_agucci", &"talinorteano_cegado", &"hondero_cegado", &"tirador_agucci", &"chaman_sombra"]

## Queda guardado al recargar la escena.
static var fight: bool = false

var is_comic: bool = false
var player: PlayerCharacter
var players: Array[PlayerCharacter] = []
var enemies: Array[Enemy] = []
var _scenery := ComicScenery.new()
var _actors := ComicActors.new()
var _comic_environment: Environment


func _ready() -> void:
	_comic_environment = STYLE.environment.duplicate()
	GameSettings.apply_to_environment(game_environment)
	GameSettings.apply_to_environment(_comic_environment)
	add_child(_scenery)
	# Hay una sola pared, al norte: más allá el piso se oscurece.
	var walls: Array[StaticBody3D] = [_wall]
	var pieces: Array[Node] = [_rocks, _trees]
	_scenery.build(STYLE, _ground, walls, pieces, Rect2(-500, _wall.position.z, 1000, 1000), GRASS_AREA)
	_actors.style = STYLE
	add_child(_actors)
	_spawn_player()
	_spawn_enemies()
	set_comic(start_comic)
	var timer := Timer.new()
	timer.wait_time = 2.5
	timer.autostart = true
	timer.timeout.connect(play_effects)
	if not fight:
		add_child(timer)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_TAB:
		set_comic(not is_comic)
	elif key != null and key.pressed and not key.echo and key.physical_keycode == KEY_P:
		fight = not fight
		start_comic = is_comic
		PlayerManager.reset()
		get_tree().reload_current_scene()


func set_comic(value: bool) -> void:
	is_comic = value
	_scenery.set_shown(value)
	_actors.set_active(value)
	var no_parts: Array[OccluderPart] = []
	_occlusion.set_parts(_scenery.parts if value else no_parts)
	# Con el aspecto actual, acá no se transparenta nada: es solo para comparar el dibujo.
	_occlusion.set_process(value)
	_environment.environment = _comic_environment if value else game_environment
	_sun.light_color = STYLE.sun_color if value else game_sun_color
	_sun.light_energy = STYLE.sun_energy if value else game_sun_energy
	_sun.shadow_blur = STYLE.shadow_blur if value else 1.6
	_label.text = "Estilo: %s   ·   TAB: cambiar estilo   ·   P: %s" % ["cómic" if value else "actual",
			"terminar la pelea" if fight else "pelea de 4 jugadores"]


## Crítico en un enemigo y aviso de ataque del otro. Es solo el dibujo: no hay daño.
func play_effects() -> void:
	var info := DamageInfo.new()
	info.is_crit = true
	info.final_amount = 45.0
	info.origin = player.global_position
	_hit_effects._on_hit_landed(info, enemies[0])
	enemies[1].telegraph.rotation.y = enemies[1].visual.rotation.y
	enemies[1].telegraph.show_sector(2.6, 100.0, 1.0)


# --- Personajes ---

func _spawn_player() -> void:
	if PlayerManager.player_count() == 0:
		PlayerManager.joining_open = true
		PlayerManager.join(true).character = Balance.get_character(character_id)
		if fight:
			for i: int in range(1, FIGHTERS.size()):
				PlayerManager.join(false, 90 + i)
			for slot: PlayerSlot in PlayerManager.active_slots():
				slot.character = Balance.get_character(FIGHTERS[slot.index][0])
		PlayerManager.joining_open = false
	for slot: PlayerSlot in PlayerManager.active_slots():
		var one: PlayerCharacter = PLAYER_SCENE.instantiate()
		one.setup(slot)
		one.position = ($PlayerSpot as Node3D).position
		if fight:
			one.position += Vector3([-1.6, 1.6, -2.6, 2.8][slot.index], 0, [-0.8, -1.0, 1.4, 1.2][slot.index])
			one.velocity_limiter = _camera.limit_velocity.bind(one)
		one.peaceful = not fight
		add_child(one)
		one.reset_physics_interpolation()
		players.append(one)
		if fight and slot.index > 0:
			make_bot(slot.index)
	player = players[0]
	_camera.set_targets(Array(players, TYPE_OBJECT, &"Node3D", null))


## Pasa un jugador a manejarse solo.
func make_bot(index: int) -> void:
	var bot := FightBotInput.new(90 + index, FIGHTERS[index][1])
	bot.player = players[index]
	PlayerManager.slots[index].input = bot


func _spawn_enemies() -> void:
	if fight:
		for i: int in FIGHT_ENEMIES.size():
			var angle: float = TAU * (i + 0.5) / FIGHT_ENEMIES.size()
			_spawn_enemy(FIGHT_ENEMIES[i], player.position + Vector3(cos(angle) * 7.5, 0, sin(angle) * 4.2 + 0.4), false)
		return
	for spot: Node in $EnemySpots.get_children():
		_spawn_enemy(spot.name, (spot as Node3D).position, true)


func _spawn_enemy(id: StringName, at: Vector3, quiet: bool) -> void:
	var enemy: Enemy = (load("res://scenes/enemies/%s.tscn" % id) as PackedScene).instantiate()
	enemy.position = at
	enemy.drops_gold = false
	# Quietos en su puesto, mirando al jugador, salvo en la pelea.
	enemy.waiting = quiet
	enemy.alert_radius = 0.0
	enemy.facing = (player.position - at).normalized()
	add_child(enemy)
	enemies.append(enemy)


## En la pelea nadie muere: al bajar de la mitad vuelven a tener toda la vida.
func _physics_process(_delta: float) -> void:
	if not fight:
		return
	var everyone: Array[Combatant] = []
	everyone.append_array(players)
	everyone.append_array(enemies)
	for one: Combatant in everyone:
		if is_instance_valid(one) and not one.health.is_dead and one.health.current < one.health.max_health * 0.5:
			one.health.current = one.health.max_health
			one.health.changed.emit(one.health.current, one.health.max_health)
