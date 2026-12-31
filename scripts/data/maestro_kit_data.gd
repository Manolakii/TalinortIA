class_name MaestroKitData
extends Resource
## Números del Maestro Uwey (rework del grupo, 2026-12-03: docs/cambios_2026-12-03). Lo que el
## documento no dice está anotado en docs/DECISIONES.md.

@export_group("Vasija de espíritus")
## Almas por enemigo que remata (común, élite y boss).
@export var souls_common: float = 1.0
@export var souls_elite: float = 3.0
@export var souls_boss: float = 10.0
## Hitos: golpe giratorio, carga extra de Salto, Kanji Negro, +25% y +50%.
@export var milestone_spin: float = 25.0
@export var milestone_dodge: float = 50.0
@export var milestone_black: float = 100.0
@export var milestone_bonus: float = 150.0
@export var milestone_bonus_max: float = 200.0
@export var bonus_low: float = 0.25
@export var bonus_high: float = 0.5

@export_group("Maestro del Bastón")
## Golpes 1 a 3 y el 4 (abanico que levanta).
@export var staff_damage: Array[float] = [18.0, 18.0, 18.0, 32.0]
@export var staff_step_durations: Array[float] = [0.5, 0.5, 0.5, 0.75]
@export var staff_range: float = 2.3
## Cuánto se mueve mientras pega (1 = como caminando): golpes comunes, y abanico o giro.
@export var staff_move_multiplier: float = 0.85
@export var staff_heavy_move_multiplier: float = 0.75
@export var staff_angle_deg: float = 100.0
@export var fan_range: float = 2.8
@export var fan_angle_deg: float = 130.0
@export var fan_stun: float = 0.6
## Golpe giratorio (con 25 almas): después del cuarto.
@export var spin_damage: float = 40.0
@export var spin_radius: float = 2.6
@export var spin_duration: float = 0.6

@export_group("Kanji Místico")
@export var kanji_cooldown: float = 12.0
## Cada kanji se ve este tiempo; si no elegís, sigue girando hasta el máximo.
@export var kanji_step: float = 0.5
@export var kanji_max_time: float = 10.0
## El kanji arriba de la cabeza: cuánto mide y a qué altura va, en metros.
@export var kanji_sign_size: float = 1.3
@export var kanji_sign_height: float = 2.95
## Kanjis con los que arranca (2026-12-03, el grupo: solo el rojo; el verde y el azul salen con
## mejoras y el negro con almas).
@export var base_kanjis: Array[StringName] = [&"red"]
## Rojo: dash que corta y giro al final.
@export var red_dash_distance: float = 5.0
@export var red_dash_time: float = 0.25
@export var red_dash_damage: float = 40.0
@export var red_dash_width: float = 1.6
@export var red_spin_damage: float = 60.0
@export var red_spin_radius: float = 2.8
## Verde: canaliza y devuelve los golpes (y se cura una parte de lo devuelto).
@export var green_duration: float = 3.0
@export var green_heal_ratio: float = 0.02
## Azul: remolino que frena, atrae y daña.
@export var blue_duration: float = 4.0
@export var blue_radius: float = 3.5
@export var blue_range: float = 7.0
@export var blue_dps: float = 18.0
@export var blue_pull_speed: float = 1.4
## Negro: dos cortes en abanico grande.
@export var black_damage: float = 80.0
@export var black_range: float = 6.0
@export var black_angle_deg: float = 120.0
@export var black_gap: float = 0.35
@export var black_kill_souls: float = 2.0

@export_group("Salto de Bastón")
@export var pole_distance: float = 4.5
@export var pole_duration: float = 0.4
@export var pole_charges: int = 2
@export var pole_recharge: float = 4.0
## Rebote en aliados: si cae al lado de un aliado, vuelve a saltar (hasta este tope seguido).
@export var pole_bounce_radius: float = 1.3
@export var pole_max_bounces: int = 3
## Impacto ancestral (mejora): radio del golpe al caer.
@export var pole_impact_radius: float = 2.5

@export_group("Alma de la Tortuga")
@export var turtle_duration: float = 20.0
@export var turtle_health: float = 180.0
## La tortuga camina hacia los enemigos, sin alejarse mucho del Maestro.
@export var turtle_speed: float = 3.5
@export var turtle_leash: float = 9.0
@export var turtle_attack_interval: float = 1.4
@export var turtle_attack_damage: float = 35.0
@export var turtle_attack_radius: float = 2.5
@export var turtle_attack_reach: float = 2.0
## Provocación: a los cercanos, 3 s, y recibe menos daño.
@export var taunt_radius: float = 7.0
@export var taunt_duration: float = 3.0
@export var taunt_damage_reduction: float = 0.3
## Caudal de Agua: chorro adelante, más ancho y más corto que el Riel del Croco.
@export var water_duration: float = 3.0
@export var water_dps: float = 50.0
@export var water_length: float = 7.0
@export var water_width: float = 3.0
## Caparazón: escudo a los aliados cercanos.
@export var shell_shield: float = 10.0
@export var shell_radius: float = 6.0
## Protección de la tortuga (mejora): radio de los aliados protegidos.
@export var protect_radius: float = 6.0
## Aparición imponente (mejora): radio del golpe al aparecer.
@export var entrance_radius: float = 3.5

@export_group("Reliquias")
## Kanji oculto: velocidad de ataque mientras el Kanji Místico está listo.
@export var hidden_kanji_attack_speed: float = 0.2
## Trazo certero: segundos que baja el Kanji Místico cada muerte con un kanji.
@export var kanji_kill_refund: float = 1.0
## Acelerador Espiritual: segundos con todos los hitos de la Vasija.
@export var accelerator_time: float = 7.0
