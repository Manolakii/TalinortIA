// Fondo de la pausa: el juego desenfocado y oscurecido, más negro en el medio (atrás de las letras) y en
// los bordes. `amount` va de 0 a 1 al entrar.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float amount : hint_range(0.0, 1.0) = 1.0;
uniform vec3 tint : source_color = vec3(1.0, 0.86, 0.72);

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * 3.0 * amount;
	float lod = 2.4 * amount;
	vec3 color = textureLod(screen, SCREEN_UV, lod).rgb * 0.28;
	for (int i = 0; i < 6; i++) {
		float a = float(i) * 1.0472;
		color += textureLod(screen, SCREEN_UV + vec2(cos(a), sin(a)) * px * 1.6, lod).rgb * 0.12;
	}
	vec2 p = SCREEN_UV - 0.5;
	float band = exp(-pow(abs(p.x) * 3.4, 2.4));
	float edge = smoothstep(0.25, 0.75, length(p * vec2(1.0, 0.85)));
	vec3 dark = color * tint * max(0.85 - 0.5 * band - 0.4 * edge, 0.12);
	COLOR = vec4(mix(color, dark, amount), 1.0);
}
