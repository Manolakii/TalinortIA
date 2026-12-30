class_name StageRoomsConfig
extends Resource
## Cómo se arma un stage: escenarios, plantillas de sala, qué puertas salen y con qué
## oleadas se pelea cada tipo de sala (GDD, Estructura de la partida y salas).

@export var stage_name: String = "Talinorthland"
## Nombre de cada escenario (X-1, X-2, X-3). El X-4 es el boss.
@export var scenario_names: Array[String] = []
@export var rooms_per_scenario: int = 3
## Luz de cada escenario (X-1, X-2, X-3) y la del boss.
@export var scenario_lights: Array[LightPreset] = []
@export var boss_light: LightPreset
## El X-4: una sola sala, la del boss.
@export var boss_scenario_name: String = "1-4 · Gronk Gigante"
## Plantillas de sala: escenas con rocas y lugares para vasijas, cofres y eventos.
@export var templates: Array[PackedScene] = []
## Salas hechas a mano de cada escenario (estilo Hades, elegidas por el grupo el 2026-12-03), para
## las salas de pelea (combate, élite y aguante). Los desafíos y el resto usan las de arriba.
@export var combat_rooms_1: Array[PackedScene] = []
@export var combat_rooms_2: Array[PackedScene] = []
@export var combat_rooms_3: Array[PackedScene] = []
## Variedad (2026-12-30): en una partida no se repite ninguna sala de pelea, y las últimas
## `room_memory` que se vieron en cada escenario salen menos en la siguiente. En el sorteo, esas
## entran con un boleto y las demás con `fresh_room_tickets` (1 = todas por igual).
@export var room_memory: int = 3
@export var fresh_room_tickets: int = 4


## Salas hechas a mano para este escenario (vacío si no hay).
func combat_rooms(scenario: int) -> Array[PackedScene]:
	match scenario:
		0: return combat_rooms_1
		1: return combat_rooms_2
		2: return combat_rooms_3
	return []


## Grupos de enemigos que pueden tocar en este escenario, según el tipo de sala.
func waves_for(type: int, scenario: int) -> Array[RoomWaves]:
	var index: int = clampi(scenario, 0, 2)
	match type:
		RoomKind.Type.ELITE:
			return [elite_waves_1, elite_waves_2, elite_waves_3][index]
		RoomKind.Type.SURVIVAL:
			return [survival_waves[mini(index, survival_waves.size() - 1)]]
	return [combat_waves_1, combat_waves_2, combat_waves_3][index]

@export_group("Puertas y premios")
## Qué hay detrás de una puerta (sorpresa), en el orden de RoomKind.Type: Combate, Élite,
## Tesoro, Mimics, Presos, Cabaña, Carreta, Laberinto, Estampida, Boss, Aguante.
## Pedido del grupo: se avanza solo por salas de combate (normal, élite o aguante); los eventos
## salen como desafíos de ida y vuelta.
@export var room_weights: Array[int] = [50, 0, 0, 0, 0, 0, 0, 0, 0, 0, 25, 0, 0, 0, 0]
## Las dos puertas de salida salen de a pares (variedad, 2026-12-30): cada par es
## (RoomKind.Reward, RoomKind.Reward) y tiene su peso en `door_pair_weights`. 1 = Objeto, 2 = Oro,
## 4 = Objeto sorpresa, 5 = Élite. El Desafío es su propia puerta (ver abajo).
## La primera sala de un escenario nunca es de élite: ahí se sortea entre los pares sin Élite.
@export var door_pairs: Array[Vector2i] = [Vector2i(1, 2), Vector2i(1, 4), Vector2i(1, 5),
		Vector2i(2, 4), Vector2i(2, 5), Vector2i(4, 5)]
@export var door_pair_weights: Array[int] = [20, 20, 20, 15, 15, 10]
## Objeto sorpresa: rareza mínima (0 común, 1 raro, 2 épico, 3 legendario).
@export var surprise_min_rarity: int = 1
## Premio de Oro: para cada jugador (2026-11-20, pedido del grupo: que elegir la sala de oro
## valga la pena; antes 10 a 18; 2026-12-30: de 30-42 a 45-60). Sube un poco en cada escenario.
@export var gold_reward: Vector2i = Vector2i(45, 60)
@export var gold_reward_scenario_growth: float = 0.15


@export_group("Desafíos (de ida y vuelta, como una grieta)")
## Chance de que, al terminar una sala, aparezca la puerta de Desafío además de las otras.
@export var challenge_door_chance: float = 0.45
## Qué desafío sale, en el orden de RoomKind.Type (solo cuentan los eventos).
@export var challenge_weights: Array[int] = [0, 0, 0, 20, 20, 0, 20, 20, 20, 0, 0, 20, 20, 20, 20]

@export_group("Sala de aguante")
## Tandas del aguante de cada escenario (se repiten en orden). Formato de RoomWaves.
@export var survival_waves: Array[RoomWaves] = []
## Cuánto hay que aguantar.
@export var survival_time: float = 40.0
## Cada cuánto llega una tanda (se acorta hasta 60% hacia el final).
@export var survival_spawn_interval: float = 2.2
## Máximo de enemigos vivos a la vez (con 1 jugador; +25% por cada jugador más).
@export var survival_max_alive: int = 12
## Vienen muchos: cada uno suelta oro con menos chance.
@export var survival_gold_factor: float = 0.3
## Opciones al elegir mejora: normal y "mejorada" (élite, desafío o evento bien hecho).
@export var upgrade_options: int = 2
@export var upgrade_options_bonus: int = 3
## Chance de que una sala tenga una roca agrietada con un pasaje al Tesoro escondido.
@export var hidden_treasure_chance: float = 0.15
## Golpes para romper la roca agrietada.
@export var cracked_rock_hits: int = 3

@export_group("Oleadas")
## Tropas de cada escenario (variedad, 2026-12-30): cada uno tiene sus propios enemigos. Antes los
## tres compartían los mismos grupos. En un escenario no se repite un grupo hasta que salieron todos.
@export var combat_waves_1: Array[RoomWaves] = []
@export var combat_waves_2: Array[RoomWaves] = []
@export var combat_waves_3: Array[RoomWaves] = []
@export var elite_waves_1: Array[RoomWaves] = []
@export var elite_waves_2: Array[RoomWaves] = []
@export var elite_waves_3: Array[RoomWaves] = []
@export var treasure_guard_waves: RoomWaves
@export var prisoner_waves: RoomWaves
## Enemigos comunes extra por escenario (0,15 = +15% en X-2 y +30% en X-3).
## Cobrador Agucci (pedido del grupo): en algunas salas de combate aparece un enemigo con una
## bolsa de oro que se escapa si no lo bajan a tiempo. Chance por sala, cuándo aparece, tiempo
## para bajarlo y oro de la bolsa (para cada jugador).
@export var thief_chance: float = 0.3
@export var thief_delay: float = 6.0
@export var thief_time: float = 20.0
@export var thief_gold: int = 20
@export var count_bonus_per_scenario: float = 0.15
## Dificultad por escenario (pedido del grupo: que se vaya complicando). Un valor por escenario
## (1-1, 1-2, 1-3; el boss usa el último). Vida y daño de los enemigos: +X. Escudo: chance de que
## un enemigo (no el boss) aparezca con un escudo de esa parte de su vida.
@export var scenario_health_bonus: PackedFloat32Array = PackedFloat32Array([0.0, 0.3, 0.6])
@export var scenario_damage_bonus: PackedFloat32Array = PackedFloat32Array([0.0, 0.15, 0.3])
@export var scenario_shield_chance: PackedFloat32Array = PackedFloat32Array([0.0, 0.2, 0.35])
@export var scenario_shield_ratio: float = 0.35
## Jugando solo (o con el dúo), los enemigos pegan esto más, encima de lo del escenario
## (pedido del grupo 2026-11-16: solo era muy fácil).
@export var scenario_solo_damage_bonus: PackedFloat32Array = PackedFloat32Array([0.0, 0.1, 0.2])

@export_group("Salas")
@export var vases_min: int = 2
@export var vases_max: int = 5
## Tesoro: chance de que el cofre tenga un guardia.
@export var treasure_guard_chance: float = 0.4
## Colonia de presos: cuántas jaulas, oro por preso y cuánto hay que mantener para abrir.
@export var prisoner_count: int = 4
@export var prisoner_gold: int = 4
@export var cage_open_time: float = 1.5
## Tiempo para liberarlos antes de que se los lleven.
@export var prisoner_time_limit: float = 45.0
## Distancia mínima entre jaulas (pedido del grupo: bien separadas, en distintos lugares).
@export var cage_spacing: float = 14.0
## Pedido del grupo: liberados todos, hay que defenderse de una súper oleada durante este tiempo
## y recién ahí se gana. Arranca con `prisoner_defense_burst` de golpe y después siguen
## llegando tandas de `prisoner_waves` cada `prisoner_defense_interval` s.
@export var prisoner_defense_time: float = 20.0
@export var prisoner_defense_burst: String = "soldado_agucci:5, tirador_agucci:3, chaman_sombra:1"
@export var prisoner_defense_interval: float = 2.5
@export var prisoner_defense_max_alive: int = 16
## Escoltá la carreta: vida, velocidad (m/s; ~45 s de viaje si la empujan siempre), y cada
## cuánto llegan enemigos (de a cuántos, en Normal y 1 jugador) con un máximo vivos a la vez.
@export var cart_health: float = 1000.0
@export var cart_speed: float = 0.65
## Camino de la carreta (zigzag por la sala; se espeja al azar). Pedido del grupo: más largo.
@export var cart_path: PackedVector3Array = PackedVector3Array([Vector3(0, 0, 6.5), Vector3(-10, 0, 6.5),
		Vector3(-10, 0, -3), Vector3(8, 0, -3), Vector3(8, 0, -10)])
@export var cart_spawn_interval: float = 7.0
@export var cart_spawn_group: int = 2
@export var cart_max_enemies: int = 7
## Chance de que un enemigo vaya por la carreta (si no, va por los jugadores). Se re-decide cada 4 a 8 s.
@export var cart_focus_chance: float = 0.3
## Laberinto de los Gronks: cuántos duermen, y a qué distancia los despierta el ruido (pegar o
## esquivar) o pasar pegado.
@export var maze_gronks: int = 5
@export var maze_noise_radius: float = 6.0
@export var maze_touch_radius: float = 2.2
## Laberinto: si se despiertan más Gronks que esto, se comen el cofre y se pierde el evento.
@export var maze_max_woken: int = 2
## Trampas del laberinto: guillotinas en pasillos, pinchos en celdas, y su daño (en Normal).
@export var maze_guillotines: int = 6
@export var maze_spikes: int = 4
@export var maze_trap_damage: float = 25.0
## La estampida: cuánto dura, cada cuánto pasa una manada (al principio y al final),
## velocidad, ancho del carril y daño (en Normal). Pedido del grupo (2026-11-15): sin aviso
## naranja (aparecen directo corriendo), más Gronks por manada, más manadas dobles y carriles
## que cubren toda la sala (antes las esquinas eran un refugio).
@export var stampede_duration: float = 40.0
@export var stampede_interval_start: float = 2.4
@export var stampede_interval_end: float = 1.0
@export var stampede_speed: float = 22.0
@export var stampede_width: float = 3.2
@export var stampede_damage: float = 30.0
## Gronks por manada, chance de que salga otra manada a la vez, y chance de que el carril
## pase justo por donde está un jugador.
@export var stampede_herd_size: int = 5
@export var stampede_double_chance: float = 0.45
@export var stampede_aim_chance: float = 0.45
## Cuánto antes de entrar a la sala arranca la manada (se escucha y tiembla antes de verla).
@export var stampede_lead: float = 8.0

@export_group("Desafíos nuevos (2026-12-09)")
## El enemigo correcto: el grupo de cegados (formato "enemigo:cantidad, ..."); uno de los
## Talinorteanos está consciente y finge. Cada cuánto deja una pista ("psst...").
@export var faker_group: String = "talinorteano_cegado:5, hondero_cegado:1"
@export var faker_clue_interval: Vector2 = Vector2(3.0, 5.0)
## Braseros de sombra: errores permitidos, cegados que dan vueltas desde el principio y cuántos
## salen de las sombras con cada error.
@export var brazier_mistakes: int = 3
@export var brazier_guards: int = 3
@export var brazier_punish: int = 2
## Ritmo del Bombo: largo de cada ronda, cuánto se muestra cada golpe, cuánto hay para pisar
## cada baldosa y cuántos errores se aguantan.
@export var drum_rounds: Array[int] = [3, 4, 5]
@export var drum_beat_time: float = 0.75
@export var drum_answer_time: float = 4.0
@export var drum_mistakes: int = 3
## La apuesta del Croco (excepción: este desafío sí da oro, pedido del grupo): cuánto apuesta
## cada jugador (o lo que tenga), cuánto paga si acierta, cuántos cambios y lo que dura cada uno
## (el primero y el último: se va acelerando).
@export var bet_amount: int = 30
@export var bet_payout: float = 2.0
@export var bet_swaps: int = 7
@export var bet_swap_time: Vector2 = Vector2(0.7, 0.3)
## Aviso del carril antes de que entre la manada (2026-12-03, pedido del grupo: sin aviso era muy
## difícil de esquivar y la cámara no llega a mostrarla).
@export var stampede_warning: float = 1.2
## En qué escenario puede aparecer el acertijo de Pipo (2 = X-3, el Bosque Tuerto).
@export var riddle_scenario: int = 2

@export_group("Variantes de sala")
## Variantes de las salas de pelea hechas a mano (2026-12-09, pedido del grupo: que la misma sala
## se sienta distinta). Cada una se sortea aparte; el clima es uno solo (noche o lluvia).
## Las salas de la primera parada (la primera sala de la partida) salen siempre normales.
@export_range(0.0, 1.0) var variant_mirror_chance: float = 0.5
@export_range(0.0, 1.0) var variant_night_chance: float = 0.15
@export_range(0.0, 1.0) var variant_rain_chance: float = 0.15
@export_range(0.0, 1.0) var variant_troop_chance: float = 0.35
## Solo en salas con dos puentes o más sobre el agua o el barranco.
@export_range(0.0, 1.0) var variant_broken_bridge_chance: float = 0.5
## "Pasa algo en el medio": se cae un árbol o cruza una manada de Gronks.
@export_range(0.0, 1.0) var variant_event_chance: float = 0.2
## Cuánto después del primer enemigo despierto pasa lo del medio.
@export var variant_event_delay: float = 12.0
## La manada que cruza pisa también a los enemigos: cuánto les saca.
@export var variant_herd_enemy_damage: float = 90.0
## Noche: luz del escenario, alcance de las antorchas y de la luz de cada jugador (los enemigos
## fuera de esas luces no se ven).
@export var night_light: LightPreset
@export var night_torch_radius: float = 7.5
@export var night_player_radius: float = 6.5
## Lluvia: luz del escenario y cuántos metros crecen hacia cada lado el barro, los vados y los
## charcos (se suma, no se multiplica: así el barro grande no tapa toda la sala).
@export var rain_light: LightPreset
@export var rain_zone_growth: float = 1.5

@export_group("Torreta de Pipo")
## GDD: torreta de Pipo, 10 por tiro y 2 tiros por segundo.
@export var turret_damage: float = 10.0
@export var turret_shots_per_second: float = 2.0
@export var turret_range: float = 12.0


## El rango del premio de Oro en este escenario (0, 1, 2).
func gold_reward_for(scenario: int) -> Vector2i:
	var factor: float = 1.0 + gold_reward_scenario_growth * maxi(scenario, 0)
	return Vector2i(roundi(gold_reward.x * factor), roundi(gold_reward.y * factor))
