shader_type spatial;
// Burbuja del escudo: el borde bien marcado y el centro casi invisible, así se nota quién tiene escudo sin
// tapar al personaje. Con poco escudo el borde se afina; al absorber un golpe destella entera un instante.
render_mode unshaded, cull_back, shadows_disabled, depth_draw_never, fog_disabled;

uniform vec4 color : source_color = vec4(0.72, 0.88, 1.0, 1.0);
uniform float level : hint_range(0.0, 1.0) = 1.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float edge = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float line = smoothstep(mix(0.74, 0.6, level), 0.9, edge);
	float haze = pow(edge, 3.0) * 0.16;
	ALBEDO = color.rgb * (1.0 + flash * 0.5);
	ALPHA = clamp(line * mix(0.5, 0.8, level) + haze + 0.025 + flash * (0.1 + line * 0.2), 0.0, 1.0);
}
