// Ícono del premio sobre las puertas del estilo cómic. No depende de la luz de la sala, para leerse
// igual de día, de noche y con lluvia. `power`: 0 = apagado y gris, 1 = prendido.
shader_type spatial;
render_mode unshaded;

uniform vec3 base_color : source_color = vec3(1.0, 0.72, 0.14);
uniform float power : hint_range(0.0, 1.0) = 0.0;

varying vec3 local_pos;

void vertex() {
	local_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float key = dot(n, normalize(vec3(-0.45, 0.65, 0.6)));
	vec3 light = mix(base_color, vec3(1.0), 0.6);
	vec3 color = mix(base_color * 0.3, base_color * 0.68, smoothstep(0.1, 0.16, key));
	color = mix(color, base_color, smoothstep(0.42, 0.5, key));
	color = mix(color, light, smoothstep(0.8, 0.87, key));
	// Un reflejo que cruza cada tanto, como el brillo de una moneda.
	float sweep = fract(TIME * 0.3) * 7.0 - 1.5;
	float across = local_pos.x * 0.8 + local_pos.y * 0.6;
	float shine = smoothstep(0.16, 0.08, abs(fract((across - sweep) / 7.0 + 0.5) * 7.0 - 3.5));
	color = mix(color, vec3(1.25), shine * 0.6 * power);
	float grey = dot(color, vec3(0.25, 0.6, 0.15));
	vec3 off = mix(vec3(grey), color, 0.15) * vec3(0.24, 0.27, 0.31) + 0.02;
	ALBEDO = mix(off, color * 1.08, power);
}
