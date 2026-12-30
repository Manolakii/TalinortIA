class_name DamageInfo
extends RefCounted
## Un golpe: cuánto pega, de dónde viene y qué efectos tiene.

enum Team { PLAYERS, ENEMIES }
## Qué tipo de golpe es (pedido del grupo, 2026-12-03). Decide qué bonus de daño lo suben y si
## puede ser crítico: el golpe común sí; las habilidades no (salvo con Mira encantada); lo que
## invoca una habilidad (torretas) y lo que sale de objetos y reliquias, tampoco.
enum Kind { BASIC, ABILITY, SUMMON, PROC }

var amount: float = 0.0
var is_crit: bool = false
var kind: Kind = Kind.ABILITY
var attacker: Node3D
var attacker_team: Team = Team.PLAYERS
## Desde dónde viene el golpe (para saber si fue por la espalda y hacia dónde empuja).
var origin: Vector3 = Vector3.ZERO
## Empuje, en m/s.
var knockback: float = 0.0
var stun: float = 0.0
var hitstop: float = 0.0
## Sacudida de cámara que genera este golpe (0 a 1).
var shake: float = 0.0
var is_melee: bool = true
## Color del destello y las chispas del impacto. Transparente = el del que pega.
var tint := Color.TRANSPARENT
## Etiquetas libres (por ejemplo &"lucky_shot", &"thrown").
var tags: Array[StringName] = []
## De qué objeto o reliquia sale el golpe (para el registro de balance): por ejemplo
## &"objeto:petardo_birig" o &"reliquia:ejecutor". Vacío = del kit del personaje.
var source: StringName = &""
## Con cuánta vida te deja como mínimo (0 = puede matar). La caída al vacío: 1.
var min_health_left: float = 0.0
## Llegó de otra compu (online): ya trae los bonus del que pegó, no se vuelve a calcular nada.
var from_net: bool = false
## Lo que realmente se descontó de vida, después de resistencias. Lo llena HealthComponent.
var final_amount: float = 0.0
## Lo que sobró si el golpe mató (lo llena HealthComponent).
var overkill: float = 0.0


func clone() -> DamageInfo:
	var copy := DamageInfo.new()
	copy.amount = amount
	copy.is_crit = is_crit
	copy.kind = kind
	# Si el que tiró el golpe ya murió (una bala en el aire de un enemigo muerto), sin atacante:
	# asignar uno borrado rompía el clon (lo encontró el benchmark, 2026-11-26).
	copy.attacker = attacker if is_instance_valid(attacker) else null
	copy.attacker_team = attacker_team
	copy.origin = origin
	copy.knockback = knockback
	copy.stun = stun
	copy.hitstop = hitstop
	copy.shake = shake
	copy.is_melee = is_melee
	copy.tint = tint
	copy.tags = tags.duplicate()
	copy.source = source
	copy.min_health_left = min_health_left
	return copy


## Dirección horizontal desde el origen del golpe hacia `target`.
func push_direction(target: Vector3) -> Vector3:
	var flat := Vector3(target.x - origin.x, 0.0, target.z - origin.z)
	return flat.normalized() if flat.length_squared() > 0.0001 else Vector3.FORWARD


## Golpe fuerte: impacto más grande, y es el único que lleva micro pausa y sacudida.
func mark_strong() -> void:
	if not tags.has(&"strong"):
		tags.append(&"strong")


## Los críticos también cuentan como fuertes.
func is_strong() -> bool:
	return is_crit or tags.has(&"strong")


func is_basic() -> bool:
	return kind == Kind.BASIC


func has_tag(tag: StringName) -> bool:
	return tags.has(tag)
