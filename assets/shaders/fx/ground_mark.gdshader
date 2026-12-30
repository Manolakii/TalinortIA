// Marca breve en el piso: un salpicón de pinceladas que sale para el lado del golpe (+X del plano).
// Nunca es un disco lleno ni tiene borde blanco: así no se confunde con un aviso de ataque.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 edge_color : source_color = vec4(0.3, 0.6, 1.0, 1.0);
uniform float opacity = 0.55;
uniform float fade = 0.0;
uniform float seed = 0.0;
// 1 = todo para el lado del golpe; 0 = parejo para todos lados (muertes).
uniform float lean = 1.0;

float hash(float n) {
	return fract(sin(n * 78.233 + seed * 12.9898) * 43758.5453);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float angle = atan(p.y, p.x);
	const float STROKES = 15.0;
	float slot = (angle / TAU + 0.5) * STROKES;
	float id = floor(slot);
	float across = abs(fract(slot) - 0.5) * 2.0;
	float toward = 0.5 + 0.5 * cos(angle);
	float reach = mix(0.35, 1.0, hash(id)) * mix(1.0, mix(0.35, 1.0, toward), lean);
	float start = 0.16 + 0.12 * hash(id + 31.0);
	float t = (r - start) / max(reach - start, 0.01);
	// Cada pincelada nace gruesa y termina en punta.
	float thick = (0.9 - 0.75 * t) * mix(0.5, 1.0, hash(id + 7.0));
	float stroke = smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.85, 1.0, t)) * (1.0 - smoothstep(thick * 0.7, thick, across));
	float gone = smoothstep(0.0, 1.0, fade + t * 0.25 * fade);
	ALBEDO = edge_color.rgb;
	ALPHA = stroke * (1.0 - gone) * opacity;
}
