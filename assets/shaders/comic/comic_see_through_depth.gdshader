// Primera pasada de una copa, roca o tramo de pared mientras está semitransparente: no pinta nada,
// solo anota la distancia. La segunda pasada (el dibujo de siempre) pinta entonces nada más que lo
// de adelante. Sin esto, en una copa se verían todas las hojas y bolas de adentro encimadas.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_always;

#include "res://assets/shaders/comic/comic_common.gdshaderinc"

uniform bool is_leaves = false;

void vertex() {
	if (is_leaves) {
		VERTEX += leaf_sway(MODEL_MATRIX, VERTEX, TIME);
	}
}

void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
