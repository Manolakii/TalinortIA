class_name OccluderPart
extends RefCounted
## Una pieza del escenario que se vuelve semitransparente cuando tapa a alguien: la copa de un
## árbol, una roca, un tramo de pared. La maneja OcclusionHelper.
##
## No usa colisiones: tiene sus propios volúmenes (elipsoides y cajas) que copian lo dibujado. Así
## una copa puede tapar aunque se camine por debajo, y las colisiones quedan como están.

## Cuánto se transparenta (0 = nada, 1 = invisible).
const FADED := 0.75
## Lo que tarda en irse o en volver.
const FADE_TIME := 0.2
## Cuánto espera sin tapar a nadie antes de volver. Junto con EXIT_MARGIN evita el parpadeo
## cuando alguien se mueve justo en el borde.
const HOLD_TIME := 0.25
## Una vez transparente, el volumen cuenta como un poco más grande.
const EXIT_MARGIN := 1.15

## Lo que se dibuja. No tiene que dar sombra: de eso se ocupa otra malla que no cambia nunca.
var geometries: Array[GeometryInstance3D] = []
## De 0 (entera) a 1 (transparente del todo).
var fade: float = 0.0
var _hold: float = 0.0
var _solid: Array[Material] = []
var _see_through: Array[Material] = []
var _ellipsoids: Array[Transform3D] = []  # del mundo a una esfera de radio 1
var _boxes: Array[AABB] = []
## Caja que encierra todo, para descartar rápido lo que está fuera de pantalla.
var _bounds := AABB()


## `see_through` es el material mientras está transparente (null = el mismo de siempre).
func add_geometry(geometry: GeometryInstance3D, see_through: Material = null) -> void:
	geometries.append(geometry)
	_solid.append(geometry.material_override)
	_see_through.append(see_through if see_through != null else geometry.material_override)


func add_ellipsoid(at: Transform3D, half_size: Vector3) -> void:
	_ellipsoids.append((at * Transform3D(Basis.from_scale(half_size), Vector3.ZERO)).affine_inverse())
	_grow_bounds(at * AABB(-half_size, half_size * 2.0))


func add_box(box: AABB) -> void:
	_boxes.append(box)
	_grow_bounds(box)


func _grow_bounds(box: AABB) -> void:
	_bounds = _bounds.merge(box) if _bounds.has_volume() else box


## ¿Se ve algo de esta pieza? `frustum`: los planos de la cámara (Camera3D.get_frustum), que miran
## hacia afuera.
func is_on_screen(frustum: Array[Plane]) -> bool:
	var center: Vector3 = _bounds.get_center()
	var radius: float = _bounds.size.length() * 0.5
	for plane: Plane in frustum:
		if plane.distance_to(center) > radius:
			return false
	return true


## ¿Queda alguno de los puntos detrás de esta pieza, visto desde la cámara?
func covers(camera: Vector3, points: PackedVector3Array) -> bool:
	var margin: float = EXIT_MARGIN if _hold > 0.0 else 1.0
	for to_unit: Transform3D in _ellipsoids:
		var from: Vector3 = to_unit * camera
		for point: Vector3 in points:
			var along: Vector3 = to_unit * point - from
			var t: float = clampf(-from.dot(along) / along.length_squared(), 0.0, 1.0)
			if (from + along * t).length_squared() < margin * margin:
				return true
	for box: AABB in _boxes:
		var grown: AABB = box.grow(margin - 1.0)
		for point: Vector3 in points:
			if grown.intersects_segment(camera, point) != null:
				return true
	return false


## Avisa si ahora mismo tapa a alguien.
func set_covering(covering: bool) -> void:
	if covering:
		_hold = HOLD_TIME


func is_covering() -> bool:
	return _hold > 0.0


func update(delta: float) -> void:
	var before: float = fade
	fade = move_toward(fade, 1.0 if _hold > 0.0 else 0.0, delta / FADE_TIME)
	_hold = maxf(_hold - delta, 0.0)
	if fade != before:
		_apply(before)


## Vuelve a verse entera, sin transición.
func reset() -> void:
	_hold = 0.0
	if fade > 0.0:
		var before: float = fade
		fade = 0.0
		_apply(before)


func _apply(before: float) -> void:
	for i: int in geometries.size():
		if not is_instance_valid(geometries[i]):
			continue
		geometries[i].transparency = FADED * smoothstep(0.0, 1.0, fade)
		if (before > 0.0) != (fade > 0.0):
			geometries[i].material_override = _see_through[i] if fade > 0.0 else _solid[i]
