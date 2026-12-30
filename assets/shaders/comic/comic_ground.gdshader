// Piso del estilo cómic: pasto y tierra en manchas planas, con borde pintado entre los dos.
// Usa la misma máscara de tierra que el piso del juego (GroundWithGrass).
shader_type spatial;
render_mode specular_disabled;

#include "res://assets/shaders/comic/comic_common.gdshaderinc"

uniform sampler2D dirt_mask : filter_linear, repeat_disable;
uniform vec2 mask_world_size = vec2(110.0, 80.0);
uniform vec3 dirt_deep : source_color = vec3(0.298, 0.24, 0.188);
uniform vec3 dirt_mid : source_color = vec3(0.322, 0.26, 0.2);
uniform vec3 dirt_high : source_color = vec3(0.35, 0.284, 0.216);
// Más allá de las paredes el piso se oscurece: la vista se queda en la sala. Son los bordes de
// adentro: x mínimo, z mínimo, x máximo, z máximo.
uniform vec4 inside = vec4(-1000.0, -1000.0, 1000.0, 1000.0);
uniform float outside_shade : hint_range(0.0, 1.0) = 0.45;

// Más tierra (positivo) o más pasto (negativo) según el lugar.
uniform float dirt_bias = 0.0;
// Ruinas: la tierra es una calle vieja, con lajas sueltas y partidas.
uniform float paving : hint_range(0.0, 1.0) = 0.0;
uniform vec3 slab_color : source_color = vec3(0.4, 0.375, 0.335);

varying vec3 world_pos;

// Laja en un punto: x = cuánto hay (0 = falta), y = tono.
vec2 slab_at(vec2 p) {
	p += (vec2(noise_at(p * 0.05), noise_at(p * 0.05 + 0.5)) - 0.5) * 0.5;
	p /= vec2(1.75, 1.15);
	float row = floor(p.y);
	p.x += noise_at(vec2(row * 0.173, 0.21)) * 3.0;
	vec2 id = vec2(floor(p.x), row);
	vec2 f = abs(fract(p) - 0.5);
	float pick = noise_at(id * vec2(0.137, 0.291) + 0.07);
	float gap = max((f.x - 0.5) * 1.75, (f.y - 0.5) * 1.15) + 0.055;
	return vec2(smoothstep(0.012, -0.012, gap) * smoothstep(0.4, 0.42, pick), pick);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float dirt = texture(dirt_mask, p / mask_world_size + 0.5).r;
	// Borde irregular entre pasto y tierra.
	// Manchones de más donde el lugar es más seco.
	dirt = max(dirt, smoothstep(0.62 - dirt_bias, 0.7 - dirt_bias, noise_at(p * 0.021 + 0.71)) * step(0.001, dirt_bias));
	dirt += min(dirt_bias, 0.0);
	float edge = dirt + (noise_at(p * 0.09) - 0.5) * 0.5 + (noise_at(p * 0.31) - 0.5) * 0.12;
	float soil = smoothstep(0.42, 0.58, edge);

	float tone = noise_at(p * 0.03 + 0.6) * 0.7 + noise_at(p * 0.11) * 0.3;
	vec3 dirt_color = mix(dirt_deep, dirt_mid, smoothstep(0.28, 0.5, tone));
	dirt_color = mix(dirt_color, dirt_high, smoothstep(0.5, 0.74, tone));
	// Sombra pintada donde el pasto termina, como si tuviera espesor.
	dirt_color *= mix(0.84, 1.0, smoothstep(0.55, 0.8, edge));

	if (paving > 0.0) {
		vec2 slab = slab_at(p);
		vec2 above = slab_at(p + vec2(0.0, -0.07));
		float laid = smoothstep(0.62, 0.66, edge + (slab.y - 0.5) * 0.5) * paving;
		// Borde de abajo más oscuro: la laja tiene espesor.
		dirt_color *= mix(1.0, 0.74, above.x * (1.0 - slab.x) * laid);
		dirt_color = mix(dirt_color, slab_color * mix(0.84, 1.12, smoothstep(0.42, 0.62, slab.y)), slab.x * laid);
	}
	vec3 color = mix(grass_paint(p), dirt_color, soil);
	vec2 past = max(inside.xy - p, p - inside.zw);
	color *= mix(1.0, outside_shade, smoothstep(-0.5, 3.0, max(past.x, past.y)));

	ALBEDO = color;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += toon_shadow(ATTENUATION, LIGHT_IS_DIRECTIONAL) * toon_band(dot(NORMAL, LIGHT), 0.1) * LIGHT_COLOR / PI;
}
