// Onda de un golpe en área: un aro que se abre hasta el radio real del ataque, con núcleo claro,
// borde de color y estela rota hacia adentro. El plano mide 2 x radio.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

uniform vec4 core_color : source_color = vec4(1.0);
uniform vec4 edge_color : source_color = vec4(0.3, 0.6, 1.0, 1.0);
uniform float core_glow = 2.0;
uniform float opacity = 0.9;
// Por dónde va (0 a 1).
uniform float fade = 0.0;
uniform float seed = 0.0;
uniform float pull = 0.4;

void vertex() {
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
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float open = 1.0 - pow(1.0 - fade, 3.0);
	float front = mix(0.4, 0.985, open);
	float band = mix(0.42, 0.16, open);
	vec2 around = p / max(r, 0.001);
	// Vetas que salen del centro: la estela se rompe en puntas.
	float teeth = noise(around * 7.0 + seed) * 0.6 + noise(around * 15.0 + seed) * 0.4;
	float x = (front - r) / (band * mix(0.45, 1.3, teeth));
	float body = smoothstep(-0.03, 0.08, x) * (1.0 - smoothstep(0.35, 1.0, x));
	float core = smoothstep(0.02, 0.1, x) * (1.0 - smoothstep(0.14, 0.34, x)) * (1.0 - smoothstep(0.3, 0.75, fade));
	float left = 1.0 - smoothstep(teeth - 0.2, teeth + 0.25, fade * 1.5 - 0.45);
	ALBEDO = mix(edge_color.rgb, core_color.rgb * core_glow, core);
	ALPHA = clamp(body * 0.8 + core, 0.0, 1.0) * left * opacity;
}
