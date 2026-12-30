class_name DoorStyle
extends Resource
## Aspecto de las puertas del estilo cómic (2026-12-29): un color por premio y los números del portal y
## del ícono. Los usa ComicDoor.

@export_group("Color de cada premio")
@export var gold: Color = Color(1.0, 0.72, 0.14)
## Plateado frío, como las cartas de "OBJETO".
@export var item: Color = Color(0.6, 0.76, 0.92)
@export var challenge: Color = Color(0.93, 0.28, 0.5)
## Objeto sorpresa: rosa perla (el blanco parecía una puerta apagada). Élite: rojo vino, más oscuro que el P2.
@export var surprise: Color = Color(1, 0.7, 0.78)
@export var elite: Color = Color(0.72, 0.1, 0.14)
@export var treasure: Color = Color(1.0, 0.72, 0.14)
@export var pipo_cabin: Color = Color(1.0, 0.86, 0.62)
@export var boss: Color = Color(0.82, 0.78, 0.68)
@export_group("Portal")
## Vueltas del remolino, en radianes por segundo.
@export var swirl_speed: float = 0.9
## Lo que tarda en prenderse. Igual a lo que tarda en poder usarse (RoomDoor.OPEN_TIME).
@export var light_up_time: float = 0.7
@export var light_energy: float = 1.6
@export var light_range: float = 5.0
## Brillo que se derrama en el piso, delante de la puerta.
@export_range(0.0, 1.0) var floor_glow: float = 0.5
@export_group("Ícono")
@export var icon_scale: float = 1.3
@export var icon_height: float = 5.05
## Cuánto se inclina hacia la cámara, en grados. La cámara mira desde 55°.
@export var icon_tilt: float = 40.0
## Vaivén hacia los costados (grados) y hacia arriba (metros).
@export var icon_swing: float = 24.0
@export var icon_bob: float = 0.1
@export_range(0.0, 1.0) var halo_strength: float = 0.4


func reward_color(reward: int) -> Color:
	match reward:
		RoomKind.Reward.GOLD:
			return gold
		RoomKind.Reward.CHALLENGE:
			return challenge
		RoomKind.Reward.SURPRISE:
			return surprise
		RoomKind.Reward.ELITE:
			return elite
	return item


func room_color(type: int) -> Color:
	match type:
		RoomKind.Type.TREASURE:
			return treasure
		RoomKind.Type.PIPO_CABIN:
			return pipo_cabin
	return boss
