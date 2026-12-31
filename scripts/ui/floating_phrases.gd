class_name FloatingPhrases
extends CanvasLayer
## Frases cortas arriba de los personajes ("¡Abrazo de oso!", "¡Refuerzos!", los nombres al empezar).
## Van en la pantalla y no en el mundo (2026-12-30): así tienen siempre el mismo tamaño, no se salen del
## cuadro ni se meten abajo del título o de los paneles, y no se enciman entre sí. Los números de daño
## siguen en DamageNumbers.

const FONT_SIZE := 21
const OUTLINE := 6
## El tamaño que pide cada frase se respeta poco: un grito es apenas más grande.
const SCALE_RANGE := Vector2(0.85, 1.2)
const LIFETIME := 1.1
## Una frase larga se queda un poco más: segundos por letra, desde la 12.
const EXTRA_PER_LETTER := 0.03
## La misma frase repetida más cerca que esto es la misma (varios golpes juntos), y no se apila.
const SAME_SPOT := 3.0
const FADE := 0.25
## Más que esto a la vez no se lee: se va la más vieja. Entran los 4 nombres y el cartel de la oleada.
const MAX_SHOWN := 6
## Lo que ocupan el título de arriba y los paneles de abajo.
const MARGIN_TOP := 92.0
const MARGIN_BOTTOM := 250.0
const MARGIN_SIDE := 18.0
## Cuánto más arriba de la cabeza (en píxeles), para no tapar ni la barra de vida.
const LIFT := 16.0
const GAP := 3.0
const HEAD_HEIGHT := 2.5
## Si el que habla está más afuera de la pantalla que esto (en píxeles), la frase no se muestra.
const OFFSCREEN := 90.0


class Phrase:
	var label: Label
	var size: Vector2
	var at: Vector3  # en el mundo; si sigue a alguien, se actualiza sola
	var who: WeakRef
	var speaker: int = 0
	## Altura sobre el que la dice: la de la cabeza, o más si lo pidieron.
	var height: float = HEAD_HEIGHT
	var age: float = 0.0
	var life: float = LIFETIME
	var lifted: float = 0.0


var _phrases: Array[Phrase] = []
var _camera: Camera3D
var _camera_since: int = -1


func _init() -> void:
	name = "Phrases"
	layer = 20  # abajo del HUD


## `who`: quién la dice. La sigue, y si dice otra cosa, reemplaza a la anterior.
func show_phrase(text: String, at: Vector3, color: Color, size: float = 1.0, who: Node3D = null,
		life: float = LIFETIME) -> void:
	var speaker: int = who.get_instance_id() if who != null else 0
	for i: int in range(_phrases.size() - 1, -1, -1):
		var other: Phrase = _phrases[i]
		if (speaker != 0 and other.speaker == speaker) or (speaker == 0 and other.label.text == text and other.at.distance_to(at) < SAME_SPOT):
			_remove(i)
	while _phrases.size() >= MAX_SHOWN:
		_remove(0)
	var phrase := Phrase.new()
	phrase.at = at
	phrase.who = weakref(who) if who != null else null
	phrase.speaker = speaker
	if who != null and who.is_inside_tree():
		phrase.height = maxf(at.y - who.global_position.y, HEAD_HEIGHT)
	phrase.life = life + maxf(text.length() - 12.0, 0.0) * EXTRA_PER_LETTER
	phrase.label = Label.new()
	phrase.label.text = text
	phrase.label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	phrase.label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phrase.label.add_theme_font_override("font", UiSkin.font("body"))
	phrase.label.add_theme_font_size_override("font_size",
			roundi(FONT_SIZE * clampf(size, SCALE_RANGE.x, SCALE_RANGE.y)))
	phrase.label.add_theme_color_override("font_color", color)
	phrase.label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08, 0.9))
	phrase.label.add_theme_constant_override("outline_size", OUTLINE)
	phrase.label.visible = false
	add_child(phrase.label)
	phrase.size = phrase.label.get_minimum_size()
	phrase.label.size = phrase.size
	_phrases.append(phrase)
	_layout()


func _process(delta: float) -> void:
	for i: int in range(_phrases.size() - 1, -1, -1):
		var phrase: Phrase = _phrases[i]
		phrase.age += delta
		if phrase.age >= phrase.life:
			_remove(i)
			continue
		phrase.label.modulate.a = clampf((phrase.life - phrase.age) / FADE, 0.0, 1.0)
	_layout()


## Las más viejas se quedan en su lugar y las nuevas se corren para arriba hasta no pisar a ninguna.
func _layout() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera != _camera:
		_camera = camera
		_camera_since = Engine.get_process_frames()
	# Una cámara recién puesta todavía no sabe proyectar: se espera un cuadro.
	if camera == null or _camera_since == Engine.get_process_frames():
		return
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var taken: Array[Rect2] = []
	for phrase: Phrase in _phrases:
		var who := phrase.who.get_ref() as Node3D if phrase.who != null else null
		if who != null and who.is_inside_tree():
			phrase.at = who.global_position + Vector3.UP * phrase.height
		phrase.label.visible = false
		if camera.is_position_behind(phrase.at):
			continue
		var anchor: Vector2 = camera.unproject_position(phrase.at)
		if not Rect2(Vector2.ZERO, screen).grow(OFFSCREEN).has_point(anchor):
			continue
		phrase.label.visible = true
		var spot := Vector2(anchor.x - phrase.size.x * 0.5, anchor.y - LIFT - phrase.size.y - phrase.lifted)
		var rect := Rect2(_clamped(spot, phrase.size, screen), phrase.size)
		rect = _free_spot(rect, taken, screen)
		# Queda corrida lo que se corrió: si la de abajo se va, no salta.
		phrase.lifted = maxf(phrase.lifted, anchor.y - LIFT - phrase.size.y - rect.position.y) if rect.position.y > MARGIN_TOP else phrase.lifted
		taken.append(rect)
		phrase.label.position = rect.position.round()


static func _clamped(spot: Vector2, size: Vector2, screen: Vector2) -> Vector2:
	return Vector2(clampf(spot.x, MARGIN_SIDE, maxf(screen.x - MARGIN_SIDE - size.x, MARGIN_SIDE)),
			clampf(spot.y, MARGIN_TOP, screen.y - MARGIN_BOTTOM - size.y))


## Primero para arriba y, si llega al borde, para abajo.
static func _free_spot(rect: Rect2, taken: Array[Rect2], screen: Vector2) -> Rect2:
	for direction: float in [-1.0, 1.0]:
		var tried: Rect2 = rect
		for attempt: int in MAX_SHOWN + 1:
			var hit: int = -1
			for i: int in taken.size():
				if tried.grow(GAP).intersects(taken[i]):
					hit = i
					break
			if hit < 0:
				return tried
			tried.position.y = taken[hit].position.y - rect.size.y - GAP * 2.0 if direction < 0.0 \
					else taken[hit].end.y + GAP * 2.0
			if tried.position != _clamped(tried.position, rect.size, screen):
				break
	return rect


func _remove(index: int) -> void:
	_phrases[index].label.queue_free()
	_phrases.remove_at(index)
