class_name SkyPrototypeConfig
extends Resource
## Números del prototipo del Stage 2 (docs/propuesta_stage2.md). Se editan en data/stage2/prototype.tres.

@export_group("Viaje en nave")
## Lo que dura el vuelo, desde que despega hasta que atraca.
@export var trip_seconds: float = 5.0
## Velocidad de crucero (m/s). Más alta = la ciudad pasa más rápido; el viaje dura lo mismo.
@export var trip_speed: float = 17.0
## Cuánto tarda en agarrar velocidad y en frenar.
@export var speed_up_seconds: float = 1.1
@export var slow_down_seconds: float = 1.7
## El saltito a la cubierta.
@export var boarding_seconds: float = 0.55
## Online: si alguien tarda en armar la plataforma, la nave sigue volando, como mucho, esto de más.
@export var max_extra_wait: float = 20.0
@export_group("Puente de luz")
@export var bridge_length: float = 22.0
## Lo que tarda en armarse. Cruzarlo caminando lleva unos 4 s más.
@export var bridge_seconds: float = 1.6
@export_group("Armado de la plataforma")
## Cuánto trabaja por cuadro mientras viajan (milésimas de segundo). Más = termina antes, pero se nota.
@export var build_budget_ms: float = 1.5
@export_group("Viento")
@export var wind_first_after: float = 5.0
@export var wind_pause: float = 9.0
@export var wind_warning: float = 1.5
@export var wind_seconds: float = 3.0
## Cuánto empuja (m/s). Un personaje camina a unos 5,5.
@export var wind_push: float = 2.0
@export var wind_push_enemies: float = 2.4
## Hasta esta distancia, un contenedor del lado del viento te cubre.
@export var wind_cover_distance: float = 3.5
@export_group("Peleas")
@export var waves: Array[RoomWaves] = []
## Lo que tardan en atracar las lanchas con refuerzos.
@export var boat_seconds: float = 1.2
## Viajes por partida de prueba. Más de 3 no: las posiciones online llegan hasta 163 m del origen.
@export_range(1, 3) var trips: int = 3
@export_group("Colores")
@export var floor_color: Color = Color(0.6, 0.63, 0.66)
@export var floor_alt_color: Color = Color(0.55, 0.585, 0.62)
@export var trim_color: Color = Color(0.5, 0.58, 0.64)
@export var hull_color: Color = Color(0.36, 0.41, 0.48)
@export var ship_color: Color = Color(0.72, 0.75, 0.78)
@export var container_colors: Array[Color] = [Color(0.44, 0.55, 0.64), Color(0.62, 0.6, 0.56)]
@export var haze_color: Color = Color(0.27, 0.38, 0.5)
@export var light_color: Color = Color(0.8, 0.92, 1.0)


## La oleada de la plataforma número `index`.
func waves_for(index: int) -> RoomWaves:
	return waves[index % waves.size()]


# --- El vuelo (metros recorridos según el tiempo) ---

## Recorrido desde el despegue.
func travelled(elapsed: float) -> float:
	var up: float = minf(speed_up_seconds, trip_seconds * 0.4)
	return _ramp(minf(elapsed, up), up) + trip_speed * maxf(elapsed - up, 0.0)


## Lo que falta para atracar cuando quedan `left` segundos.
func remaining(left: float) -> float:
	var down: float = minf(slow_down_seconds, trip_seconds * 0.4)
	return _ramp(clampf(left, 0.0, down), down) + trip_speed * maxf(left - down, 0.0)


func speed_at(elapsed: float, left: float) -> float:
	var up: float = minf(speed_up_seconds, trip_seconds * 0.4)
	var down: float = minf(slow_down_seconds, trip_seconds * 0.4)
	return trip_speed * minf(smoothstep(0.0, up, elapsed), smoothstep(0.0, down, left))


## Cuántos segundos antes de atracar la plataforma nueva entraría en cuadro, si está a `distance` metros.
func seconds_to_cover(distance: float) -> float:
	var left: float = 0.0
	while remaining(left) < distance and left < trip_seconds:
		left += 0.05
	return left


## Metros recorridos al acelerar (o al frenar, al revés): la integral de smoothstep.
func _ramp(t: float, total: float) -> float:
	var u: float = t / total
	return trip_speed * total * (u * u * u - 0.5 * u * u * u * u)
