extends SceneTree
## Dibuja las barras de vida con diseño de Tali y de Agucci (2026-12-09, pedido del grupo: que tengan
## arte como la de Champaka). Se dibujan al doble de tamaño y se achican, para que los bordes salgan suaves.
## Uso: Godot_..._console.exe --headless --path . -s tools/ui/generar_barras.gd
## Escribe assets/ui/hud/<personaje>/health_bg.png y health_fill.png.
## El relleno sigue siendo verde agua (el color de la vida es el mismo para todos los personajes).

const S := 2  # sobremuestreo
const BG := Vector2i(840, 80)
const FILL := Vector2i(830, 64)

var img: Image
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	rng.seed = 2026
	_tali_bg().save_png("res://assets/ui/hud/tali/health_bg.png")
	_tali_fill().save_png("res://assets/ui/hud/tali/health_fill.png")
	_agucci_bg().save_png("res://assets/ui/hud/agucci/health_bg.png")
	_agucci_fill().save_png("res://assets/ui/hud/agucci/health_fill.png")
	print("barras listas")
	quit()


# ---------- Herramientas de dibujo (coordenadas en px finales; se multiplican por S) ----------

func _begin(size: Vector2i) -> void:
	img = Image.create(size.x * S, size.y * S, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))


func _end(size: Vector2i) -> Image:
	img.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	return img


func _plot(x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	var under: Color = img.get_pixel(x, y)
	img.set_pixel(x, y, under.blend(c))


## Distancia con signo a un rectángulo redondeado (negativa adentro). Coordenadas en px de la imagen grande.
func _sd_round_rect(p: Vector2, rect: Rect2, radius: float) -> float:
	var c: Vector2 = rect.get_center()
	var half: Vector2 = rect.size * 0.5 - Vector2(radius, radius)
	var q: Vector2 = (p - c).abs() - half
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - radius


## Octágono (rectángulo con las puntas cortadas): distancia con signo aproximada.
func _sd_cut_rect(p: Vector2, rect: Rect2, cut: float) -> float:
	var c: Vector2 = rect.get_center()
	var d: Vector2 = (p - c).abs()
	var half: Vector2 = rect.size * 0.5
	var box: float = maxf(d.x - half.x, d.y - half.y)
	var corner: float = (d.x + d.y - (half.x + half.y - cut)) * 0.7071
	return maxf(box, corner)


## Pinta cada pixel donde `shape(p)` < 0 con `paint(p, distancia)`.
func _fill_shape(shape: Callable, paint: Callable) -> void:
	for y: int in img.get_height():
		for x: int in img.get_width():
			var p := Vector2(x + 0.5, y + 0.5)
			var d: float = shape.call(p)
			if d < 0.0:
				_plot(x, y, paint.call(p, d))


func _disc(center: Vector2, radius: float, c: Color) -> void:
	var cs: Vector2 = center * S
	var r: float = radius * S
	for y: int in range(int(cs.y - r - 1), int(cs.y + r + 2)):
		for x: int in range(int(cs.x - r - 1), int(cs.x + r + 2)):
			var d: float = Vector2(x + 0.5, y + 0.5).distance_to(cs)
			if d < r:
				_plot(x, y, Color(c, c.a * clampf(r - d, 0.0, 1.0)))


## Línea gruesa: discos a lo largo del camino. `width` puede ser un número o un Callable(t).
func _stroke(points: PackedVector2Array, width: Variant, c: Color) -> void:
	var total: float = 0.0
	for i: int in points.size() - 1:
		total += points[i].distance_to(points[i + 1])
	var done: float = 0.0
	for i: int in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var steps: int = maxi(int(a.distance_to(b) * 2.0), 1)
		for k: int in steps:
			var t: float = (done + a.distance_to(b) * k / steps) / maxf(total, 0.001)
			var w: float = width.call(t) if width is Callable else float(width)
			_disc(a.lerp(b, float(k) / steps), w * 0.5, c)
		done += a.distance_to(b)


func _bezier(a: Vector2, b: Vector2, c: Vector2, d: Vector2, n: int = 24) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in n + 1:
		var t: float = float(i) / n
		var u: float = 1.0 - t
		out.append(a * u * u * u + b * 3 * u * u * t + c * 3 * u * t * t + d * t * t * t)
	return out


func _spiral(center: Vector2, radius: float, turns: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n: int = int(turns * 30)
	for i: int in n + 1:
		var t: float = float(i) / n
		var a: float = t * turns * TAU
		out.append(center + Vector2(cos(a), sin(a)) * radius * t)
	return out


## Relleno verde agua de la vida: degradé de arriba (claro) a abajo (oscuro) con brillo arriba.
func _health_base(size: Vector2i) -> void:
	var h: float = size.y * S
	for y: int in img.get_height():
		var t: float = (y + 0.5) / h
		var c: Color
		if t < 0.45:
			c = Color(0.36, 0.9, 0.74).lerp(Color(0.13, 0.72, 0.58), t / 0.45)
		else:
			c = Color(0.13, 0.72, 0.58).lerp(Color(0.04, 0.42, 0.37), (t - 0.45) / 0.55)
		for x: int in img.get_width():
			img.set_pixel(x, y, c)
	# Brillo de vidrio arriba.
	for y: int in range(int(h * 0.16), int(h * 0.3)):
		for x: int in img.get_width():
			_plot(x, y, Color(1, 1, 1, 0.16))


# ---------- Tali: piedra y cuero, dibujos tribales ----------

func _tali_bg() -> Image:
	_begin(BG)
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.045
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var bumps := FastNoiseLite.new()
	bumps.seed = 3
	bumps.frequency = 0.02
	var outer := Rect2(Vector2(2, 2) * S, Vector2(BG.x - 4, BG.y - 4) * S)
	# Marco de piedra: gris cálido con grietas (ruido celular), canto irregular y borde oscuro.
	var stone_shape := func(p: Vector2) -> float:
		return _sd_round_rect(p, outer.grow(-3.0 * S), 18.0 * S) + bumps.get_noise_2d(p.x, p.y) * 3.0 * S
	_fill_shape(stone_shape, func(p: Vector2, d: float) -> Color:
		if d > -3.0 * S:
			return Color(0.09, 0.08, 0.07)
		var n: float = noise.get_noise_2d(p.x, p.y)
		var crack: float = smoothstep(0.08, 0.0, absf(n))
		var grain: float = bumps.get_noise_2d(p.x * 6.0, p.y * 6.0) * 0.06
		var shade: float = 0.62 + grain - 0.16 * ((p.y - outer.position.y) / outer.size.y)
		var stone := Color(shade, shade * 0.9, shade * 0.76)
		if d > -7.0 * S:
			stone = stone.lightened(0.2)  # canto iluminado
		return stone.lerp(Color(0.13, 0.11, 0.1), crack))
	# Hueco de la barra, oscuro, con sombra arriba.
	var inner := Rect2(Vector2(BG.x * 0.025, BG.y * 0.2) * S, Vector2(BG.x * 0.95, BG.y * 0.6) * S)
	_fill_shape(_sd_round_rect.bind(inner.grow(2.0 * S), 9.0 * S), func(_p: Vector2, d: float) -> Color:
		return Color(0.07, 0.06, 0.05) if d > -1.5 * S else Color(0.13, 0.1, 0.08))
	_fill_shape(_sd_round_rect.bind(Rect2(inner.position, Vector2(inner.size.x, 6 * S)), 3.0 * S),
			func(_p: Vector2, _d: float) -> Color: return Color(0, 0, 0, 0.35))
	# Ataduras de cuero en las puntas y en el medio de arriba y abajo.
	for x: float in [12.0, 828.0]:
		_lashing(Vector2(x, BG.y * 0.5), 14.0, BG.y - 14.0)
	for x: float in [280.0, 560.0]:
		_lashing(Vector2(x, 9.0), 14.0, 10.0)
		_lashing(Vector2(x, BG.y - 9.0), 14.0, 10.0)
	# Pintitas rojas de pintura tribal sobre la piedra.
	for i: int in 14:
		var x: float = 60.0 + i * 55.0 + rng.randf_range(-6, 6)
		var y: float = 8.5 if i % 2 == 0 else BG.y - 8.5
		_disc(Vector2(x, y), 2.0, Color(0.7, 0.25, 0.12, 0.85))
	return _end(BG)


## Atadura de cuero: banda marrón con vueltas en diagonal.
func _lashing(center: Vector2, width: float, height: float) -> void:
	var rect := Rect2((center - Vector2(width, height) * 0.5) * S, Vector2(width, height) * S)
	_fill_shape(_sd_round_rect.bind(rect, 3.0 * S), func(p: Vector2, d: float) -> Color:
		if d > -1.5 * S:
			return Color(0.16, 0.09, 0.05)
		var band: float = fmod(p.y + p.x * 0.6, 7.0 * S) / (7.0 * S)
		var c := Color(0.52, 0.32, 0.17).darkened(0.35 if band < 0.25 else 0.0)
		return c.lightened(0.12 * (1.0 - absf(p.x - rect.get_center().x) / rect.size.x * 2.0)))


func _tali_fill() -> Image:
	_begin(FILL)
	_health_base(FILL)
	var ink := Color(0.8, 1.0, 0.92, 0.6)
	var mid: float = FILL.y * 0.5
	# Zigzag tribal a lo largo, más marcado hacia la derecha.
	var zig := PackedVector2Array()
	var x: float = 235.0
	var up: bool = true
	while x < FILL.x:
		zig.append(Vector2(x, mid + (-11.0 if up else 11.0)))
		x += 18.0
		up = not up
	_stroke(zig, 3.6, ink)
	# Espirales y piedritas alternadas, como pinturas rupestres.
	for i: int in 6:
		var cx: float = 280.0 + i * 100.0
		if i % 2 == 0:
			_stroke(_spiral(Vector2(cx, mid), 15.0, 2.0), 3.2, Color(ink, 0.7))
		else:
			for k: int in 3:
				var o := Vector2(cx - 12.0 + k * 12.0, mid + (k % 2) * 6.0 - 3.0)
				_stroke(_ellipse(o, Vector2(6.0, 4.4)), 2.6, Color(ink, 0.7))
	# Puntitos arriba y abajo.
	for i: int in 30:
		var px: float = 235.0 + i * 20.0
		_disc(Vector2(px, 16.0), 2.4, Color(ink, 0.5))
		_disc(Vector2(px + 10.0, FILL.y - 16.0), 2.4, Color(ink, 0.5))
	return _end(FILL)


## Disco de borde muy suave (para humo).
func _soft_disc(center: Vector2, radius: float, c: Color) -> void:
	var cs: Vector2 = center * S
	var r: float = radius * S
	for y: int in range(int(cs.y - r - 1), int(cs.y + r + 2)):
		for x: int in range(int(cs.x - r - 1), int(cs.x + r + 2)):
			var d: float = Vector2(x + 0.5, y + 0.5).distance_to(cs) / r
			if d < 1.0:
				var k: float = (1.0 - d) * (1.0 - d)
				_plot(x, y, Color(c, c.a * k))


## Difumina la imagen achicándola y agrandándola `times` veces.
func _blur(times: int) -> void:
	var size: Vector2i = img.get_size()
	for i: int in times:
		img.resize(size.x / 10, size.y / 10, Image.INTERPOLATE_BILINEAR)
		img.resize(size.x, size.y, Image.INTERPOLATE_CUBIC)


func _ellipse(center: Vector2, radius: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in 25:
		var a: float = TAU * i / 24.0
		out.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	return out


# ---------- Agucci: laca negra, cordón de katana, humo de sombra ----------

func _agucci_bg() -> Image:
	_begin(BG)
	var outer := Rect2(Vector2(5, 7) * S, Vector2(BG.x - 10, BG.y - 14) * S)
	# Laca negra con borde azul marino y filo rojo oscuro por dentro.
	_fill_shape(_sd_cut_rect.bind(outer, 14.0 * S), func(p: Vector2, d: float) -> Color:
		if d > -2.5 * S:
			return Color(0.22, 0.26, 0.45)
		if d > -4.5 * S:
			return Color(0.04, 0.04, 0.06)
		var gloss: float = 0.05 * (1.0 - (p.y - outer.position.y) / outer.size.y)
		return Color(0.07 + gloss, 0.07 + gloss, 0.1 + gloss))
	var inner := Rect2(Vector2(BG.x * 0.025, BG.y * 0.2) * S, Vector2(BG.x * 0.95, BG.y * 0.6) * S)
	_fill_shape(_sd_cut_rect.bind(inner.grow(3.0 * S), 6.0 * S), func(_p: Vector2, d: float) -> Color:
		if d > -3.0 * S:
			return Color(0.62, 0.08, 0.11)
		return Color(0.04, 0.03, 0.05))
	_fill_shape(_sd_round_rect.bind(Rect2(inner.position, Vector2(inner.size.x, 5 * S)), 2.0 * S),
			func(_p: Vector2, _d: float) -> Color: return Color(0, 0, 0, 0.4))
	# Puntas: empuñadura de katana (cordón negro cruzado sobre rojo oscuro, rombos).
	for x: float in [14.0, 826.0]:
		_tsuka(Vector2(x, BG.y * 0.5), 18.0, BG.y - 18.0)
	# Guardas redondas (tsuba) donde la empuñadura toca la barra.
	for x: float in [26.0, 814.0]:
		_disc(Vector2(x, BG.y * 0.5), 7.5, Color(0.05, 0.05, 0.06))
		_disc(Vector2(x, BG.y * 0.5), 6.0, Color(0.3, 0.3, 0.33))
		_disc(Vector2(x, BG.y * 0.5), 3.0, Color(0.05, 0.05, 0.06))
	return _end(BG)


func _tsuka(center: Vector2, width: float, height: float) -> void:
	var rect := Rect2((center - Vector2(width, height) * 0.5) * S, Vector2(width, height) * S)
	_fill_shape(_sd_round_rect.bind(rect, 3.0 * S), func(p: Vector2, d: float) -> Color:
		if d > -1.5 * S:
			return Color(0.03, 0.03, 0.04)
		var q: Vector2 = (p - rect.position) / S
		var a: float = fmod(q.y + q.x, 9.0)
		var b: float = fmod(q.y - q.x + 90.0, 9.0)
		var cord: bool = a < 3.2 or b < 3.2
		if cord:
			return Color(0.08, 0.08, 0.1).lightened(0.15 if (a < 1.0 or b < 1.0) else 0.0)
		return Color(0.5, 0.06, 0.09))


func _agucci_fill() -> Image:
	_begin(FILL)
	_health_base(FILL)
	var mid: float = FILL.y * 0.5
	# Humo de sombra que entra por la derecha y se enrosca: bocanadas suaves que se pisan.
	for i: int in 7:
		var x0: float = FILL.x - 20.0 - i * 75.0
		var y0: float = mid + rng.randf_range(-12, 12)
		var curl := _bezier(Vector2(x0 + 40, y0 + 10), Vector2(x0 + 10, y0 - 20),
				Vector2(x0 - 40, y0 + 20), Vector2(x0 - 70, y0 - 6), 60)
		var alpha: float = 0.2 * (1.0 - i / 9.0)
		for k: int in curl.size():
			var t: float = float(k) / (curl.size() - 1)
			_soft_disc(curl[k], lerpf(17.0, 6.0, t), Color(0.1, 0.03, 0.2, alpha))
	# Tajos de katana: rayas finas y brillantes en diagonal.
	for i: int in 5:
		var x: float = 190.0 + i * 130.0 + rng.randf_range(-20, 20)
		_stroke(PackedVector2Array([Vector2(x - 18, FILL.y - 8), Vector2(x + 18, 8)]),
				func(t: float) -> float: return 4.5 * sin(t * PI) + 0.4, Color(0.9, 1.0, 0.97, 0.7))
	return _end(FILL)

