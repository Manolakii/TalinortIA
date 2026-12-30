// Arco de un golpe: un filo que barre, con núcleo claro, borde de color y estela que se deshace.
// El plano mira a -Z y mide 2 x alcance. Mezcla normal y no suma de luz: varios arcos encimados no
// se vuelven una mancha blanca.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

uniform vec4 core_color : source_color = vec4(1.0);
uniform vec4 edge_color : source_color = vec4(0.3, 0.6, 1.0, 1.0);
uniform float core_glow = 2.0;
uniform float angle_deg = 100.0;
// 1 barre de izquierda a derecha; -1, al revés.
uniform float side = 1.0;
uniform float width : hint_range(0.05, 1.0) = 0.42;
// Por dónde va la punta (0 a 1) y cuánto se deshizo la estela (0 a 1).
uniform float sweep = 1.0;
uniform float fade = 0.0;
uniform float opacity = 0.9;

// Cuánto se acerca a la cámara, en metros.
uniform float pull = 2.4;
// Ancho del núcleo claro. Se afina en los colores oscuros, para que se vea la tinta.
uniform float core_width = 1.0;

void vertex() {
	// Se acerca sin moverse en la pantalla: así el filo no queda tapado por los cuerpos que corta.
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	view.xyz *= 1.0 - pull / length(view.xyz);
	POSITION = PROJECTION_MATRIX * view;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float r = length(p);
	float total = radians(angle_deg);
	float along = (atan(p.x, p.y) * side + total * 0.5) / total;
	float behind = sweep - along;
	if (r > 1.0 || along < 0.0 || along > 1.0 || behind < 0.0) {
		discard;
	}
	// El filo es ancho en la punta y se afina hacia la cola.
	float tail = clamp(1.0 - behind, 0.0, 1.0);
	float ends = smoothstep(0.0, 0.22, along) * smoothstep(0.0, 0.05, behind + 0.012);
	float blade = max(width * mix(0.3, 1.0, tail) * mix(0.35, 1.0, ends), 0.01);
	// 0 en el borde de afuera, 1 en el de adentro.
	float x = (0.985 - r) / blade;
	float body = smoothstep(-0.02, 0.05, x) * (1.0 - smoothstep(0.55, 1.0, x));
	float core = smoothstep(0.03, 0.03 + 0.09 * core_width, x) * (1.0 - smoothstep(0.03 + 0.11 * core_width, 0.03 + 0.27 * core_width, x)) * smoothstep(0.15, 0.7, tail);
	// Vetas a lo largo del corte: por ahí se deshace.
	float streaks = noise(vec2(r * 34.0, along * 5.0)) * 0.65 + noise(vec2(r * 80.0, along * 9.0)) * 0.35;
	float left = 1.0 - smoothstep(streaks - 0.25, streaks + 0.1, fade * 1.35 - tail * 0.2);
	core *= 1.0 - smoothstep(0.25, 0.75, fade);
	ALBEDO = mix(edge_color.rgb, core_color.rgb * core_glow, core);
	ALPHA = clamp(body * mix(0.7, 1.0, tail) * mix(0.75, 1.0, streaks) + core * 0.5, 0.0, 1.0) * left * ends * opacity;
}
