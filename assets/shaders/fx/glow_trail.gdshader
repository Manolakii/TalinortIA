// Estela de lo que vuela o se lanza: centro claro, borde de color, y se afina hacia atrás.
// UV.x = de la cola (0) a la punta (1). UV.y = de lado a lado.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

uniform vec4 core_color : source_color = vec4(1.0);
uniform vec4 edge_color : source_color = vec4(0.3, 0.6, 1.0, 1.0);
uniform float core_glow = 2.0;
uniform float opacity = 0.85;

void fragment() {
	float across = abs(UV.y * 2.0 - 1.0);
	float body = 1.0 - smoothstep(0.45, 1.0, across);
	float core = (1.0 - smoothstep(0.08, 0.34, across)) * smoothstep(0.35, 1.0, UV.x);
	ALBEDO = mix(edge_color.rgb, core_color.rgb * core_glow, core);
	ALPHA = max(body * 0.8, core) * smoothstep(0.0, 0.9, UV.x) * opacity;
}
