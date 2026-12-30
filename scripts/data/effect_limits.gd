class_name EffectLimits
extends Resource
## Topes de los efectos de golpe para que con 4 jugadores no sea una sopa de luces (2026-12-29).

## Destellos que pueden salir juntos. Un giro que le pega a 8 suelta esta cantidad, y al resto
## solo le salen chispas.
@export var max_flashes: int = 3
## Marcas del piso que pueden salir juntas.
@export var max_marks: int = 4
## Dos golpes separados por menos de esto cuentan como "juntos", en segundos.
@export var burst_window: float = 0.09
## Brillo según cuántos juegan (1, 2, 3 y 4).
@export var brightness_by_players: Array[float] = [1.0, 0.92, 0.84, 0.76]
## Nada de lo que hace un jugador puede quedar en el naranja de los avisos enemigos: los tonos entre
## estos dos (en grados) se corren al borde más cercano. Arranca en -10 (carmín) porque los rojos
## comunes, con la luz de la sala, también terminan tirando a naranja.
@export var warning_hue_from: float = -10.0
@export var warning_hue_to: float = 44.0


func brightness(players: int) -> float:
	if brightness_by_players.is_empty():
		return 1.0
	return brightness_by_players[clampi(players - 1, 0, brightness_by_players.size() - 1)]


## El mismo color, salvo que se confunda con un aviso de ataque.
func safe_color(color: Color) -> Color:
	var hue: float = color.h * 360.0
	if hue > 180.0:
		hue -= 360.0
	if color.s < 0.35 or hue <= warning_hue_from or hue >= warning_hue_to:
		return color
	var middle: float = (warning_hue_from + warning_hue_to) * 0.5
	var moved: float = warning_hue_from if hue < middle else warning_hue_to
	return Color.from_hsv(fposmod(moved, 360.0) / 360.0, color.s, color.v, color.a)
