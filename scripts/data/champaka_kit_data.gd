class_name ChampakaKitData
extends Resource
## Números del Capitán Champaka (KITS_MVP, GDD; rework de las tablas del grupo, 2026-12-03).

@export_group("Pasiva")
## Recibe menos daño siempre (GDD: 15%).
@export var damage_reduction: float = 0.15
## Cada cuánto daño recibido brota un hongo, y cuánto cura.
@export var spores_per_mushroom: float = 100.0
@export var mushroom_heal: float = 5.0
## Papá del grupo: los aliados a esta distancia reciben menos daño.
@export var dad_radius: float = 3.0
@export var dad_reduction: float = 0.1

@export_group("Golpe común")
## Rework (2026-12-03): un golpe en cono cada `swipe_interval` s; a veces sale un Aplauso.
@export var swipe_damage: float = 23.0
@export var swipe_interval: float = 1.25
@export var swipe_range: float = 2.7
@export var swipe_angle_deg: float = 140.0
@export var swipe_knockback: float = 2.5
## Chance de que el golpe salga como Aplauso: golpe en círculo que pega más y aleja.
@export var clap_chance: float = 0.2
@export var clap_damage: float = 44.0
@export var clap_radius: float = 3.0
@export var clap_knockback: float = 7.0

@export_group("Abrazo de Oso")
@export var hug_cooldown: float = 12.0
@export var hug_range: float = 2.8
@export var hug_damage: float = 80.0
@export var hug_hold: float = 1.0
@export var hug_hold_elite: float = 2.0
## Sobre Tali en Furia (o Agucci en Posesión): se la corta y le cura esto (fijo).
@export var hug_ally_heal: float = 10.0

@export_group("Panzazo")
@export var belly_distance: float = 4.0
@export var belly_duration: float = 0.38
@export var belly_recharge: float = 5.0
## No da invulnerabilidad: recibe menos daño durante el trayecto (GDD, Choques: 40%).
@export var belly_damage_reduction: float = 0.4
@export var belly_damage: float = 15.0
@export var belly_knockback: float = 8.0
## Aturdimiento a los que embiste (segundos).
@export var belly_stun: float = 1.0

@export_group("Floración del Hongo")
@export var bloom_duration: float = 8.0
@export var bloom_radius: float = 6.0
## Curación en toda la duración base: a los aliados y a Champaka (se mantiene la proporción).
@export var bloom_heal_allies: float = 24.0
@export var bloom_heal_self: float = 35.0
## Enraizados: lentos (no aturdidos), pegan menos y atacan más lento. Duran un rato al salir.
@export var root_slow: float = 0.5
@export var root_damage_reduction: float = 0.15
@export var root_attack_slow: float = 0.15
@export var root_linger: float = 1.0
## Cada tantos segundos de Floración brota un hongo adentro que cura esto.
@export var bloom_mushroom_interval: float = 5.0
@export var bloom_mushroom_heal: float = 10.0
## Modelo con las flores, los hongitos y el hongo gigante de la Floración. Vacío = hongo simple.
@export_file("*.glb") var bloom_props_path: String = ""

@export_group("Reliquias")
## Raíz del árbol mundial: cada golpe común que conecta suelta una fila de raíces.
@export var root_line_damage: float = 23.0
@export var root_line_length: float = 6.0
@export var root_line_width: float = 1.3
## Funga venenosa: daño por segundo alrededor según el planeta (stage 1, 2 y 3).
@export var funga_dps: PackedFloat32Array = PackedFloat32Array([10.0, 20.0, 25.0])
@export var funga_radius: float = 3.0
## Acelerador Espiritual: la Floración daña la vida actual por segundo (élites y bosses, menos).
@export var bloom_current_hp_dps: float = 0.04
@export var bloom_current_hp_dps_elite: float = 0.005
