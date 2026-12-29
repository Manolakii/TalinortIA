// Borde oscuro de la silueta de un personaje tapado. Va debajo de comic_ghost y usa la misma regla:
// solo donde lo tapa una roca o un árbol.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, depth_draw_never, depth_test_inverted, blend_mix;
stencil_mode read, compare_equal, 2;

#include "res://assets/shaders/comic/comic_outline_body.gdshaderinc"
