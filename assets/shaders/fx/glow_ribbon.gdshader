// Cinta recta que mira a la cámara: cometa de un tiro (punta redonda y cola que se afina) o rayo.
// El nodo pone el eje X = largo y el eje Y = ancho. UV.x = de la cola (0) a la punta (1).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

uniform vec4 core_color : source_color = vec4(1.0);
uniform vec4 edge_color : source_color = vec4(0.3, 0.6, 1.0, 1.0);
uniform float core_glow = 2.0;
uniform float opacity = 0.9;
// 1 = cometa, 0 = rayo parejo.
uniform float comet = 1.0;
// Solo rayos: cuánto se apagó (0 a 1). Se afina en vez de transparentarse.
uniform float fade = 0.0;
// Cuánto se acerca a la cámara, en metros.
uniform float pull = 0.3;

varying float aspect;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec3 along = MODEL_MATRIX[0].xyz;
	float wide = length(MODEL_MATRIX[1].xyz);
	aspect = length(along) / max(wide, 0.001);
	vec3 at = MODEL_MATRIX[3].xyz + along * VERTEX.x;
	vec3 to_camera = CAMERA_POSITION_WORLD - at;
	at += normalize(cross(along, to_camera)) * wide * VERTEX.y;
	vec4 view = VIEW_MATRIX * vec4(at, 1.0);
	view.xyz *= 1.0 - pull / length(view.xyz);
	POSITION = PROJECTION_MATRIX * view;
}

void fragment() {
	float side = abs(UV.y * 2.0 - 1.0);
	float narrow = mix(1.0 - fade * 0.8, mix(0.12, 1.0, UV.x), comet);
	// Bordes que tiemblan apenas, para que no sea una barra.
	float ripple = noise(vec2(UV.x * aspect * 1.6 - TIME * 14.0 * (1.0 - comet), 3.0)) * 0.22 * (1.0 - comet);
	float v = side / max(narrow - ripple, 0.01);
	// Puntas redondas, medidas en anchos.
	float to_head = (1.0 - UV.x) * aspect * 2.0;
	float to_tail = UV.x * aspect * 2.0;
	float cap = max(1.0 - to_head, (1.0 - to_tail) * (1.0 - comet));
	float r = cap > 0.0 ? length(vec2(cap, v)) : v;
	float body = 1.0 - smoothstep(0.4, 1.0, r);
	float core = 1.0 - smoothstep(0.16, 0.46, r);
	float along_fade = mix(1.0, smoothstep(0.0, 0.85, UV.x), comet);
	core *= mix(1.0, smoothstep(0.35, 0.95, UV.x), comet);
	ALBEDO = mix(edge_color.rgb, core_color.rgb * core_glow, core);
	ALPHA = max(body * 0.8, core) * along_fade * opacity * (1.0 - smoothstep(0.75, 1.0, fade));
}
