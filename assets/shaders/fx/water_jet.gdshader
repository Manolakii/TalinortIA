// Chorro de la tortuga: agua que corre hacia adelante con vetas claras y borde de color.
// Va sobre un plano de 1 x 1 estirado: UV.y = 1 en la boca, 0 en la punta.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 core_color : source_color = vec4(0.88, 0.96, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.3, 0.6, 1.0, 1.0);
uniform float core_glow = 1.3;
uniform float opacity = 0.7;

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
	float along = 1.0 - UV.y;
	float across = abs(UV.x * 2.0 - 1.0);
	float flow = noise(vec2(UV.x * 9.0, along * 5.0 - TIME * 9.0));
	float fine = noise(vec2(UV.x * 24.0, along * 9.0 - TIME * 14.0));
	float mouth = mix(0.45, 1.0, smoothstep(0.0, 0.25, along));
	float limit = mouth * (0.93 + 0.07 * flow);
	float body = 1.0 - smoothstep(limit - 0.06, limit, across);
	float foam = smoothstep(limit - 0.22, limit - 0.05, across) * (0.4 + 0.6 * fine);
	float veins = smoothstep(0.62, 0.85, flow * 0.6 + fine * 0.4) * (1.0 - across * 0.5);
	float light = clamp(max(foam, veins), 0.0, 1.0);
	ALBEDO = mix(edge_color.rgb, core_color.rgb * core_glow, light);
	ALPHA = body * mix(0.42, 1.0, light) * (1.0 - smoothstep(0.85, 1.0, along + 0.1 * fine)) * opacity;
}
