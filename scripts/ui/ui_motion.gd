class_name UiMotion
extends RefCounted
## Entradas cortas para los paneles de siempre (McoinIA, logros, inventario, pausa...), para que toda la
## interfaz se mueva parecido (2026-12-30).


## Aparece creciendo apenas, con un rebote cortito. No frena nada: ya se puede usar mientras entra.
static func pop_in(panel: Control, time: float = 0.22) -> void:
	if not panel.is_inside_tree():
		return
	panel.modulate.a = 0.0
	# Recién al acomodarse sabe cuánto mide.
	panel.pivot_offset = panel.size * 0.5
	panel.resized.connect(func() -> void: panel.pivot_offset = panel.size * 0.5)
	panel.scale = Vector2.ONE * 0.94
	var tween: Tween = panel.create_tween().set_parallel(true)
	tween.tween_property(panel, "modulate:a", 1.0, time * 0.6)
	tween.tween_property(panel, "scale", Vector2.ONE, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
