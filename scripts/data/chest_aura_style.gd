class_name ChestAuraStyle
extends Resource
## Aura dorada de los cofres que se pueden abrir (pedido del grupo, 2026-12-30: a veces no se entendía que
## se abrían). La dibuja ChestAura.

## Dorado = oro y recompensa (colores reservados del GDD).
@export var color: Color = Color(1.0, 0.76, 0.22)
## Halo del piso: radio en metros y cuánto se nota.
@export var radius: float = 1.75
@export_range(0.0, 1.0) var halo_strength: float = 0.75
## Velo de luz que sube alrededor del cofre: alto en metros y cuánto se nota.
@export var veil_height: float = 1.5
@export_range(0.0, 1.0) var veil_strength: float = 0.5
## Latidos por segundo.
@export var pulse_speed: float = 0.55
## Luz que tira sobre el piso (de noche se nota más).
@export var light_energy: float = 0.7
## Chispitas que suben.
@export var sparkles: int = 9
## Lo que tarda en prenderse y en apagarse.
@export var fade_time: float = 0.35
