class_name RoomKind
extends RefCounted
## Tipos de sala (GDD, Tipos de sala) y premios de las puertas.
## Pedido del grupo: se avanza de sala en sala por salas de COMBATE (normal, élite o aguante).
## Las puertas muestran el PREMIO (objeto, oro u objeto sorpresa) y adentro hay combate o aguante. La
## de Élite avisa la pelea, que es más difícil y paga más (variedad, 2026-12-30). Los eventos son
## DESAFÍOS: una puerta que aparece cada tanto, se entra, se juega y se vuelve a la misma sala
## (como una grieta). Tesoro y Cabaña de Pipo son salas extra escondidas.

enum Type { COMBAT, ELITE, TREASURE, MIMICS, PRISONERS, PIPO_CABIN, ESCORT, MAZE, STAMPEDE, BOSS, SURVIVAL,
		FAKER, BRAZIERS, DRUM, BET }
enum Reward { NONE, ITEM, GOLD, CHALLENGE, SURPRISE, ELITE }

const NAMES: Dictionary = {
	Type.COMBAT: "Combate",
	Type.ELITE: "Élite",
	Type.TREASURE: "Tesoro escondido",
	Type.MIMICS: "Evento: cofres sospechosos",
	Type.PRISONERS: "Evento: colonia de presos",
	Type.PIPO_CABIN: "Cabaña del General Pipo",
	Type.ESCORT: "Evento: escoltá la carreta",
	Type.MAZE: "Evento: laberinto de los Gronks",
	Type.STAMPEDE: "Evento: la estampida",
	Type.BOSS: "Boss: Gronk Gigante",
	Type.SURVIVAL: "Aguante",
	Type.FAKER: "Evento: el enemigo correcto",
	Type.BRAZIERS: "Evento: braseros de sombra",
	Type.DRUM: "Evento: ritmo del Bombo",
	Type.BET: "Evento: la apuesta del Croco",
}
## Los eventos: ahora son los desafíos de ida y vuelta (no se repite el mismo seguido).
const EVENTS: Array[int] = [Type.MIMICS, Type.PRISONERS, Type.ESCORT, Type.MAZE, Type.STAMPEDE,
		Type.FAKER, Type.BRAZIERS, Type.DRUM, Type.BET]
const REWARD_NAMES: Dictionary = {
	Reward.NONE: "",
	Reward.ITEM: "Objeto",
	Reward.GOLD: "Oro",
	Reward.CHALLENGE: "Desafío",
	Reward.SURPRISE: "Objeto sorpresa",
	Reward.ELITE: "Élite",
}


static func display_name(type: int) -> String:
	return NAMES.get(type, "Sala")


static func reward_name(reward: int) -> String:
	return REWARD_NAMES.get(reward, "")


static func has_combat(type: int) -> bool:
	return type in [Type.COMBAT, Type.ELITE, Type.PRISONERS, Type.SURVIVAL]


## Qué se lleva el que gana la sala, para el cartel de arriba.
static func prize_name(reward: int) -> String:
	return "Objeto de lujo" if reward == Reward.ELITE else reward_name(reward)


## Salas extra: no cuentan como sala del escenario.
static func is_bonus(type: int) -> bool:
	return type in [Type.TREASURE, Type.PIPO_CABIN]


## Objeto asegurado en las de élite. Pedido del grupo (2026-11-15): las salas dan objetos y
## las mejoras de personaje se ganan al cerrar cada escenario y en los desafíos.
static func gives_item(type: int) -> bool:
	return type == Type.ELITE
