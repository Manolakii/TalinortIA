class_name ComicStyle
extends Resource
## Números del estilo cómic (2026-12-29): luz, pasto, personajes y avisos. Los usan la escena de
## prueba, las salas del Stage 1 y Birig Bamba. Los colores de cada lugar están en
## data/visual/palettes (ComicPalette).

@export_group("Luz")
## La luz de día del 1-1. En las otras (noche, lluvia) cambia en la misma proporción que la del juego.
@export var environment: Environment
@export var sun_color: Color = Color(1, 0.88, 0.7)
@export var sun_energy: float = 1.45
@export var shadow_blur: float = 0.7
## Hasta dónde bajan de noche los personajes y la luz de relleno, para que se siga viendo.
@export_range(0.0, 1.0) var darkest_light_level: float = 0.62
@export_group("Lugares")
## Colores de cada escenario del Stage 1 (1-1, 1-2, 1-3) y de la arena del boss.
@export var palettes: Array[ComicPalette] = []
@export var boss_palette: ComicPalette
@export_group("Paredes")
## Largo de cada tramo que se puede transparentar por separado.
@export var wall_section: float = 2.5
@export_group("Pasto")
## Manchones de matas por metro de borde, al pie de rocas, árboles y paredes.
@export var clumps_per_meter: float = 0.62
## Manchones sueltos cada 100 m² de piso, siempre lejos del centro.
@export var loose_clumps: float = 1.8
## Radio del centro despejado, donde se pelea (x, z).
@export var clear_center: Vector2 = Vector2(9.0, 5.5)
## Qué parte de los manchones de pasto lleva flores.
@export_range(0.0, 1.0) var flower_chance: float = 0.4
## Grupitos de piedras sueltas cada 100 m², sobre todo al borde de la tierra.
@export var pebble_groups: float = 2.4
## Más allá de las paredes, qué tan oscuro queda el pasto (el piso lo tiene en su material).
@export_range(0.0, 1.0) var outside_grass: float = 0.5
@export_group("Personajes")
## Qué tan suave es el paso de luz a sombra.
@export_range(0.01, 0.5) var shade_softness: float = 0.07
@export var shade_tint: Color = Color(0.5, 0.58, 0.82)
@export var outline_width: float = 0.055
@export var outline_color: Color = Color(0.05, 0.03, 0.08)
## Los jugadores van más vivos que los enemigos (GDD, Presentación).
@export var player_brightness: float = 1.6
@export var player_saturation: float = 1.25
@export var player_rim: float = 0.7
@export var enemy_brightness: float = 1.15
@export var enemy_saturation: float = 0.45
@export var enemy_rim: float = 0.22
@export var enemy_outline_width: float = 0.045
## Las vasijas: sin apagarlas quedaban del naranja de los avisos de ataque.
@export var prop_saturation: float = 0.55
## La utilería y las cosas de los eventos (cajas, jaulas, la carreta).
@export var scenery_saturation: float = 0.42
@export var scenery_brightness: float = 0.95
## Cuánto del brillo propio conserva lo que avisa algo (símbolos, ojos, hongos).
@export var signal_glow: float = 0.45
## Lo más oscuro que puede quedar un color de base (0 = como el modelo).
@export_range(0.0, 0.3) var darkest_tone: float = 0.06
## Luz mínima del lado de la sombra, para que nadie quede casi negro.
@export_range(0.0, 0.1) var shade_floor: float = 0.036
@export_subgroup("Destello de golpe")
## Cuánto dura, en segundos. En el aspecto actual son 0,12.
@export var flash_time: float = 0.07
## Cuánto aclara: 1 = mitad de camino al blanco.
@export_range(0.0, 1.0) var flash_strength: float = 0.4
@export_group("Avisos de ataque")
## El mismo naranja del juego, con más luz: sobre el piso apagado se leía medio rojo.
@export var telegraph_base: Color = Color(1.2, 0.58, 0.02, 0.3)
@export var telegraph_fill: Color = Color(1.15, 0.5, 0.02, 0.92)


func palette_for(scenario: int, boss: bool) -> ComicPalette:
	return boss_palette if boss else palettes[clampi(scenario, 0, palettes.size() - 1)]
