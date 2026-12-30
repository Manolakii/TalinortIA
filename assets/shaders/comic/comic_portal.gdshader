// Portal de las puertas del estilo cómic: remolino en tonos planos, del color del premio.
// UV = posición en metros dentro del arco (x desde el centro, y desde el piso).
// `power`: 0 = cerrada (gris y quieta), 1 = prendida. `flow` avanza desde el código, así una puerta
// cerrada queda quieta y al prenderse arranca sin saltos.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 prize_color : source_color = vec3(1.0, 0.72, 0.14);
uniform float power : hint_range(0.0, 1.0) = 0.0;
uniform float flow = 0.0;
uniform float half_width = 1.2;
uniform float spring = 1.6; // altura donde empieza la curva del arco
uniform float stretch = 1.4; // cuánto se estira la curva para arriba

void fragment() {
	vec2 q = (UV - vec2(0.0, 1.55)) * vec2(1.0, 0.7);
	float r = length(q);
	// Cuanto más cerca del centro, más girado: de ahí salen los brazos del remolino.
	float turn = 1.9 / (r + 0.4) + flow;
	vec2 s = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * q;
	float arms = 0.5 + 0.5 * sin(3.0 * atan(s.y, s.x) + 5.0 * (texture(noise_tex, s * 0.16).r - 0.5));
	float grain = texture(noise_tex, s * 0.3 + 0.4).r;
	float tone = arms * 0.62 + grain * 0.5 + 0.3 * smoothstep(0.55, 0.0, r) - 0.16;

	// Distancia al borde del arco, comida por el ruido para que no termine en una línea recta.
	float inside = UV.y < spring ? half_width - abs(UV.x) : half_width - length((UV - vec2(0.0, spring)) / vec2(1.0, stretch));
	// Abajo se deshace en puntas redondeadas: nunca una línea recta contra el piso.
	float corner = abs(UV.x) / half_width;
	inside = min(inside, UV.y - 0.12 - 0.3 * corner * corner);
	float wisps = texture(noise_tex, UV * 0.22 + vec2(0.0, -flow * 0.06)).r;
	float rim = 1.0 - smoothstep(0.04, 0.2, inside + (wisps - 0.5) * 0.3);

	// Tonos planos con el paso apenas suave, como el resto del estilo.
	vec3 deep = prize_color * 0.16;
	vec3 light = mix(prize_color, vec3(1.0), 0.55);
	vec3 lit = mix(deep, prize_color * 0.62, smoothstep(0.3, 0.36, tone));
	lit = mix(lit, prize_color, smoothstep(0.52, 0.57, tone));
	lit = mix(lit, light * 1.12, smoothstep(0.76, 0.8, tone));
	lit = mix(lit, light, rim * 0.7);

	vec3 off = mix(vec3(0.018, 0.022, 0.027), vec3(0.045, 0.052, 0.06), smoothstep(0.42, 0.52, tone));
	// Se prende desde el centro hacia afuera, con un frente claro.
	float front = power * 2.6 - r * 1.1;
	float on = smoothstep(0.0, 0.25, front);
	vec3 color = mix(off, lit, on);
	color += light * 0.5 * smoothstep(0.0, 0.2, front) * smoothstep(0.55, 0.2, front) * step(power, 0.995);
	ALBEDO = color;
	ALPHA = smoothstep(-0.12, 0.03, inside + (wisps - 0.62) * 0.35) * mix(0.8, 0.94, on);
}
