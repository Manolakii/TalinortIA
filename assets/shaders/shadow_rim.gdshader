// Brillo de la Sombra consumida (Posesión de Agucci): un borde violeta que late y vetas que
// suben por el cuerpo. Va como pasada extra (aditiva) sobre los materiales del modelo.
// Violeta = sombra (GDD > Estilo visual, colores reservados).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

uniform vec4 rim_color : source_color = vec4(0.62, 0.3, 1.0, 1.0);
// Brillo general (0 = apagado). El kit lo sube de golpe al transformarse y lo deja latiendo.
uniform float intensity = 1.0;
// Cuánto de vetas: alto en las partes de sombra, bajo en la ropa.
uniform float veins = 1.0;
// Fuerza del borde: menos en la ropa, para que la sombra resalte.
uniform float rim_strength = 1.0;
uniform float pulse_speed = 5.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float pulse = 0.65 + 0.35 * sin(TIME * pulse_speed);
	// Vetas: ruido estirado que sube, con líneas finas donde el ruido cruza 0,5.
	vec2 uv = vec2(world_pos.x * 7.0 + world_pos.z * 5.0, world_pos.y * 3.0 - TIME * 1.6);
	float n = noise(uv) * 0.65 + noise(uv * 2.3) * 0.35;
	float vein = smoothstep(0.06, 0.0, abs(n - 0.5)) * veins;
	ALBEDO = rim_color.rgb * (fresnel * 1.2 * rim_strength * pulse + vein * 1.2 * pulse) * intensity;
}
