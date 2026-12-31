class_name EnemyData
extends Resource
## Datos de un enemigo (GDD, Enemigos). Valores de Normal con 1 jugador.

@export var id: StringName
@export var display_name: String = ""

@export_group("Modelo")
## Modelo 3D (.glb). Vacío = forma simple (placeholder). Pedido del grupo, 2026-11-16.
@export_file("*.glb", "*.gltf") var model_path: String = ""
## Piezas del modelo que se esconden (armas que no van).
@export var model_hide: PackedStringArray = PackedStringArray()
## Tinte (los enemigos van más apagados que los jugadores).
@export var model_tint: Color = Color(0.8, 0.78, 0.8)
## El modelo mide body_height × esto.
@export var model_scale: float = 1.0
@export var anim_attack: String = "1H_Melee_Attack_Chop"
## Con modelo, si igual se agregan los detalles de la forma simple (bolsa, carteles...).
@export var model_keep_extras: bool = false

@export_group("Estadísticas")
@export var max_health: float = 160.0
@export var damage: float = 10.0
## Metros por segundo.
@export var move_speed: float = 3.2
## Qué tan rápido gira (radianes por segundo). Bajo = torpe.
@export var turn_speed: float = 5.0
## Para el Revoleo de Tali: agarra al de mayor tamaño.
@export var size_rank: int = 1

@export_group("Ataque cuerpo a cuerpo")
## A qué distancia empieza a atacar.
@export var attack_range: float = 1.7
## Tiempo de aviso (naranja) antes de pegar.
@export var windup: float = 0.6
## Tiempo quieto después de pegar.
@export var recovery: float = 0.9
## Zona del golpe: sector de este radio y ángulo, hacia adelante.
@export var attack_radius: float = 2.0
@export var attack_angle_deg: float = 100.0
## Empuje que le da al jugador (m/s).
@export var attack_knockback: float = 4.0

@export_group("Distancia y ritmo")
## Distancia que intenta mantener con su objetivo (0 = va al cuerpo a cuerpo).
@export var preferred_distance: float = 0.0
## Tiempo entre ataques (los de distancia).
@export var attack_interval: float = 2.0

@export_group("Proyectiles")
@export var projectile_speed: float = 16.0
@export var projectile_count: int = 1
@export var spread_deg: float = 0.0
@export var projectile_range: float = 14.0
## Piedras en parábola: tiempo de vuelo y radio del impacto.
@export var flight_time: float = 1.0
@export var impact_radius: float = 1.3

@export_group("Embestidas y cargas")
@export var dash_distance: float = 0.0
@export var charge_speed: float = 0.0
@export var charge_max_distance: float = 0.0
@export var charge_width: float = 1.6
## Aturdido si choca contra una pared.
@export var wall_stun: float = 0.0

@export_group("Golpes de cerca del Gronk (2026-12-03, pedido del grupo)")
## Si estás cerca, alterna un garrotazo en abanico y un pisotón alrededor (0 = no tiene).
@export var melee_range: float = 0.0
@export var swipe_radius: float = 3.4
@export var swipe_angle_deg: float = 130.0
@export var swipe_damage_ratio: float = 0.8
@export var stomp_radius: float = 3.6
@export var stomp_damage_ratio: float = 1.0
@export var stomp_stun: float = 0.4
@export var melee_windup: float = 0.6
@export var melee_cooldown: float = 1.4

@export_group("Zonas y auras")
@export var aura_radius: float = 0.0
## Velocidad extra que da a los cegados cercanos (0,2 = +20%).
@export var aura_speed_bonus: float = 0.0
## Al morir: aturde a los cegados a esta distancia...
@export var death_radius: float = 0.0
## ...este tiempo...
@export var death_stun: float = 0.0
## ...y esta parte de ellos despierta y huye.
@export var wake_chance: float = 0.0

@export_group("Chamán: fuego de sombra (2026-12-31, pedido del grupo)")
## Daño por segundo del piso prendido y cuánto dura. El frasco pega `damage` al romperse, cae en
## `impact_radius` y se tira cada `attack_interval`.
@export var fire_dps: float = 0.0
@export var fire_time: float = 0.0

@export_group("Chamán: explosión de sombra alrededor suyo (2026-12-31, pedido del grupo)")
## La hace si alguien se le acerca. Se avisa en naranja `burst_windup` segundos y se le puede cortar.
@export var burst_damage: float = 0.0
@export var burst_radius: float = 0.0
@export var burst_windup: float = 0.9
@export var burst_interval: float = 0.0

@export_group("Chamán: rezo que enciende a los cegados (2026-12-31, pedido del grupo)")
## Cada cuánto reza, cuánto tarda (se le puede cortar) y cuánto dura el efecto.
@export var rally_interval: float = 0.0
@export var rally_windup: float = 1.0
@export var rally_time: float = 0.0
## A cuántos cegados enciende como mucho, y hasta qué distancia.
@export var rally_targets: int = 0
@export var rally_radius: float = 0.0
## Velocidad extra de los encendidos (reemplaza a la del aura) y por cuánto se multiplica el tiempo entre
## sus ataques. El aviso naranja dura lo mismo.
@export var rally_speed_bonus: float = 0.0
@export var rally_pace: float = 1.0

@export_group("Táctica cuerpo a cuerpo (pedido del grupo: IA más natural)")
## Después de pegar: chance de retroceder un paso o de rodear al jugador (si no, vuelve a la carga).
@export var backstep_chance: float = 0.0
@export var strafe_chance: float = 0.0
## Chance de encadenar un segundo golpe rápido (con aviso más corto).
@export var combo_chance: float = 0.0
## Cuánto zigzaguea al acercarse (0 = derecho).
@export var weave: float = 0.0

@export_group("Grupo")
## Distancia que intentan mantener con otros enemigos.
@export var separation_radius: float = 1.1

@export_group("Placeholder")
@export var body_height: float = 1.7
@export var body_radius: float = 0.42
## Colores más apagados que los de los jugadores (GDD, Estilo visual).
@export var body_color: Color = Color(0.45, 0.38, 0.31)
