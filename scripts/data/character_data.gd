class_name CharacterData
extends Resource
## Datos base de un personaje jugable.
## Valores de referencia del GDD: Stage 1, Normal, 1 jugador, sin objetos.

@export var id: StringName
@export var display_name: String = ""
## Iniciales para el retrato del HUD y el círculo de revivir (hasta que haya retratos).
@export var initials: String = ""
## Texto corto que se muestra en la pantalla de unión.
@export_multiline var blurb: String = ""

@export_group("Estadísticas")
@export var max_health: float = 100.0
## Metros por segundo.
@export var move_speed: float = 5.6
## 0.05 = 5%.
@export var crit_chance: float = 0.05
## 1.5 = 150% de daño.
@export var crit_multiplier: float = 1.5

@export_group("Definitiva")
## Puntos de barra (de 100) por cada punto de daño hecho y recibido.
## Recibir carga más rápido que pegar (DECISIONES 2026-11-13). Objetivo: ~40 s de pelea.
@export var ult_per_damage_dealt: float = 0.04
@export var ult_per_damage_taken: float = 0.35

@export_group("Kit")
## Script del kit (hereda de CharacterKit). Vacío = solo moverse y esquivar.
@export var kit_script: Script
## Datos del kit (por ejemplo, TaliKitData).
@export var kit_data: Resource

@export_group("Esquiva genérica (si el kit no define la suya)")
@export var dodge_distance: float = 3.5
@export var dodge_duration: float = 0.28
@export var dodge_charges: int = 2
@export var dodge_recharge: float = 4.0

@export_group("Movimiento (feel)")
## Qué tan rápido llega a la velocidad máxima (m/s²). Alto = respuesta inmediata.
@export var acceleration: float = 90.0
## Qué tan rápido frena al soltar el stick (m/s²).
@export var deceleration: float = 120.0
## Velocidad de giro hacia donde apunta (radianes por segundo).
@export var turn_speed: float = 22.0

@export_group("Modelo")
## Modelo 3D (.glb desde Blender). Vacío = cápsula placeholder. Se escala a placeholder_height.
@export_file("*.glb", "*.gltf") var model_path: String = ""
## Alto del modelo en metros (0 = placeholder_height). Los enemigos se ven de ~2 m.
@export var model_height: float = 0.0
## Otros modelos del mismo personaje (por ejemplo &"furia" para la bestia de Tali).
@export var model_variants: Dictionary[StringName, String] = {}

@export_group("Efectos")
## Cómo se ven sus golpes (AttackEffects). Vacío = los efectos comunes.
@export var effect_style: EffectStyle

@export_group("Placeholder")
## Alto y radio de la cápsula mientras no hay modelo final.
@export var placeholder_height: float = 1.8
@export var placeholder_radius: float = 0.4
