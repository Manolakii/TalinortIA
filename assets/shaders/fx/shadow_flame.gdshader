// Llama de sombra en estilo cómic: tres tonos bien cortados (violeta oscuro, violeta y corazón claro) que
// suben y se deshacen. Cada llama mira a la cámara, con el pie apoyado en el piso. Violeta = sombra.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec3 outer : source_color = vec3(0.24, 0.07, 0.5);
uniform vec3 middle : source_color = vec3(0.55, 0.24, 0.95);
uniform vec3 core : source_color = vec3(0.93, 0.8, 1.0);
uniform float glow = 1.5;
// 0 = apagada, 1 = entera.
uniform float life : hint_range(0.0, 1.0) = 1.0;

varying flat float phase;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	phase = INSTANCE_CUSTOM.x * 10.0;
	float beat = 1.0 + 0.14 * sin(TIME * (7.0 + INSTANCE_CUSTOM.y * 4.0) + phase * 6.0);
	float wide = length(MODEL_MATRIX[0].xyz) * mix(0.5, 1.0, life);
	float tall = length(MODEL_MATRIX[1].xyz) * beat * life;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * wide, 0.0),
			vec4(INV_VIEW_MATRIX[1].xyz * tall, 0.0), vec4(INV_VIEW_MATRIX[2].xyz, 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	float y = 1.0 - UV.y;
	float rise = TIME * 1.9;
	float bend = (noise(vec2(phase, y * 2.2 - rise)) - 0.5) * 0.55 * y;
	float x = (UV.x - 0.5) * 2.0 + bend;
	// Gota: redonda abajo, en punta arriba.
	float width = 0.98 * pow(max(1.0 - y, 0.0), 0.7) * smoothstep(-0.12, 0.16, y);
	float body = width - abs(x);
	body -= noise(vec2(x * 2.6 + phase, y * 3.4 - rise * 1.5)) * (0.06 + 0.34 * y);
	float soft = fwidth(body) * 1.2 + 0.01;
	float inside = smoothstep(0.0, soft, body);
	float mid = smoothstep(0.13, 0.13 + soft, body);
	float hot = smoothstep(0.42, 0.42 + soft, body + 0.06 * (1.0 - y));
	ALBEDO = mix(mix(outer, middle * glow, mid), core * glow, hot);
	ALPHA = inside * mix(0.8, 1.0, mid) * smoothstep(0.0, 0.15, life);
}
