// Silueta de un personaje tapado por una roca o un árbol. Se dibuja solo en los píxeles donde lo
// que se ve es algo que tapa (stencil 2) y el personaje está detrás (profundidad al revés).
// Los personajes a la vista marcan 1 y las rocas y copas marcan 2.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_never, depth_test_inverted;
stencil_mode read, compare_equal, 2;

uniform vec4 ghost_color : source_color = vec4(0.8, 0.74, 0.66, 0.7);
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;

void fragment() {
	// Mezcla con la pantalla en vez de usar transparencia: donde se pisan dos piezas del modelo
	// el color queda igual, sin manchas.
	ALBEDO = mix(textureLod(screen_tex, SCREEN_UV, 0.0).rgb, ghost_color.rgb, ghost_color.a);
	ALPHA = 1.0;
}
