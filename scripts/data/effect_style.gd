class_name EffectStyle
extends Resource
## Cómo se ven los golpes de un personaje: arcos, proyectiles, impactos y muertes (2026-12-29).
## Es solo aspecto: el alcance y el ángulo los pasa cada ataque, y salen de los datos del kit.
## Se elige en CharacterData.effect_style. Vacío = los efectos de antes.

@export_group("Arco del golpe")
## Color del núcleo (el centro del filo).
@export var core_color := Color(1.0, 0.98, 0.92)
## Cuánto brilla el núcleo. Por encima de 1,2 resplandece.
@export var core_glow: float = 2.0
## Ancho del filo, como parte del alcance.
@export_range(0.1, 0.9) var arc_width: float = 0.42
## Cuánto tarda en barrer y cuánto dura en total, en segundos.
@export var arc_sweep_time: float = 0.07
@export var arc_time: float = 0.22
## Altura sobre el piso y cuánto se inclina (de un golpe al otro cambia de lado).
@export var arc_height: float = 0.55
@export var arc_tilt_deg: float = 7.0
@export_range(0.0, 1.0) var arc_opacity: float = 0.9

@export_group("Proyectiles y arrojadizos")
## Tamaño del brillo, en metros.
@export var bolt_size: float = 1.1
## Vueltas por segundo.
@export var bolt_spin: float = 5.0
## Velocidad de los que son solo dibujo (el golpe devuelto del Kanji Verde ya pegó), en m/s.
@export var bolt_speed: float = 45.0
@export var trail_width: float = 0.34
@export var trail_time: float = 0.16
## Tiros (balas, piedras, kunai): ancho y largo de la cola, en metros.
@export var shot_width: float = 0.34
@export var shot_tail: float = 1.5
## Cuánto tarda en apagarse un rayo.
@export var beam_time: float = 0.2

@export_group("Golpes en área")
## Cuánto tarda en abrirse y apagarse la onda.
@export var burst_time: float = 0.36

@export_group("Impacto")
@export var flash_size: float = 1.5
@export var flash_time: float = 0.13
## Cuánto tapa el destello al golpeado. Con 1 le dejaba una mancha blanca encima (2026-12-29).
@export_range(0.0, 1.0) var flash_opacity: float = 0.5
@export var spark_length: float = 0.55
@export var spark_speed: float = 8.0
@export var mark_size: float = 1.1
@export var mark_time: float = 0.45
@export_range(0.0, 1.0) var mark_opacity: float = 0.55
## Cuánto más grandes son en un golpe fuerte.
@export var strong_scale: float = 1.45

@export_group("Muerte")
@export var death_flash_size: float = 3.2
@export var death_flash_time: float = 0.22
@export var death_ring_radius: float = 2.1
@export var death_mark_size: float = 1.9
