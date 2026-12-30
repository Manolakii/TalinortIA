class_name ProjectileGlow
extends RefCounted
## Cómo se ve un tiro de un ProjectilePool: punta que brilla, cola del color del jugador y giro.
## Todos los tiros de un mismo tipo comparten el material, así una ráfaga o una perdigonada cuestan
## poco. Es solo dibujo: velocidad, alcance y radio los sigue poniendo cada ataque.

## Ancho y largo de la cola, en metros.
var width: float
var tail: float
## Da vueltas como algo tirado (una piedra) en vez de girar sobre su eje (una bala, un kunai).
var tumble: bool = false
## Otra forma para este tiro (null = la del pool). Con +Y hacia adelante si es un cono.
var mesh: Mesh
var mesh_material: Material
var mesh_basis := Basis.IDENTITY
## Vueltas por segundo.
var spin: float
var material: ShaderMaterial = GlowBeam.make_material(1.0)

var _style: EffectStyle
var _color: Color
var _painted: float = -1.0


## null si el personaje no tiene estilo: el pool dibuja como siempre.
static func make(style: EffectStyle, color: Color) -> ProjectileGlow:
	if style == null:
		return null
	var glow := ProjectileGlow.new()
	glow._style = style
	glow._color = color
	glow.width = style.shot_width
	glow.tail = style.shot_tail
	glow.spin = style.bolt_spin
	return glow


## Ajusta el brillo a cuántos juegan. Se llama en cada tiro: solo repinta si cambió.
func refresh(who: Node) -> void:
	var effects: AttackEffects = AttackEffects.of(who)
	var brightness: float = effects.brightness() if effects != null else 1.0
	if is_equal_approx(brightness, _painted):
		return
	_painted = brightness
	GlowBeam.paint_material(material, _style, _color, brightness)
