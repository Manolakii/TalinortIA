// Electricidad entre las chapas del arma del Croco: rayitos que saltan, sobre un resplandor suave.
// El plano va a lo largo del arma: UV.x de la culata (0) a la boca (1).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, blend_add;

uniform vec4 core_color : source_color = vec4(0.86, 0.97, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.16, 0.55, 1.0, 1.0);
// 0 = apagada, 1 = tranquila, 2 o más = disparando.
uniform float power = 1.0;
// Largo del plano dividido por su alto.
uniform float aspect = 4.0;
uniform float seed = 0.0;

float hash(float n) {
	return fract(sin(n * 127.1 + seed) * 43758.5453);
}

float jag(float x, float s) {
	float i = floor(x);
	return mix(hash(i + s), hash(i + 1.0 + s), fract(x)) * 2.0 - 1.0;
}

float bolt(vec2 p, float s, float swing) {
	float tick = floor(TIME * 18.0 + s) * 7.0;
	float x = p.x * aspect;
	float y = (jag(x * 1.7, s + tick) * 0.65 + jag(x * 5.3, s + tick + 31.0) * 0.35) * swing;
	return abs(p.y - y);
}

void fragment() {
	vec2 p = vec2(UV.x, UV.y * 2.0 - 1.0);
	float ends = smoothstep(0.0, 0.06, UV.x) * smoothstep(1.0, 0.9, UV.x);
	float near = min(bolt(p, 3.0, 0.62), bolt(p, 17.0, 0.5));
	float thin = 0.05 + 0.03 * power;
	float line = 1.0 - smoothstep(thin * 0.35, thin, near);
	float haze = (1.0 - smoothstep(0.0, 0.55, near)) * 0.34;
	float base = pow(max(1.0 - abs(p.y), 0.0), 2.0) * 0.16;
	float edge = 1.0 - smoothstep(0.75, 1.0, abs(p.y));
	ALBEDO = (core_color.rgb * line * 1.5 + edge_color.rgb * (haze + base) * 1.6) * power * ends * edge;
	ALPHA = 1.0;
}
