class_name RoomPost
extends Marker3D
## Puesto de una sala hecha a mano (salas estilo Hades, 2026-12-03): dónde espera un grupo de la
## primera tanda y qué está haciendo.
##   camp: acampando en ronda, mirando al centro.
##   guard: de guardia, mirando hacia la entrada (sur).
##   sleep: dormidos (los Gronks): se despiertan con el ruido de la pelea o si te acercás mucho.
##   ambush: escondidos (por ejemplo, en el pasto alto).
##   perch: arriba de algo (balcón, techo): ideal para los de distancia.
##   fight: ya peleando cuando entrás (contra los refugiados, por ejemplo).

## Qué hacen.
@export var kind: StringName = &"camp"
## Cuántos enemigos, más o menos.
@export var size: int = 3
## Qué enemigos prefiere: any, melee, ranged, gronk.
@export var prefer: StringName = &"any"
## Para dónde miran (grados; 0 = norte, 180 = hacia la entrada).
@export var facing_deg: float = 180.0
## Qué tan desparramados están.
@export var spread: float = 1.8
