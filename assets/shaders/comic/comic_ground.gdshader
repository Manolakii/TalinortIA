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

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float dirt = texture(dirt_mask, p / mask_world_size + 0.5).r;
	// Borde irregular entre pasto y tierra.
	float edge = dirt + (noise_at(p * 0.09) - 0.5) * 0.5 + (noise_at(p * 0.31) - 0.5) * 0.12;
	float soil = smoothstep(0.42, 0.58, edge);

	float tone = noise_at(p * 0.03 + 0.6) * 0.7 + noise_at(p * 0.11) * 0.3;
	vec3 dirt_color = mix(dirt_deep, dirt_mid, smoothstep(0.28, 0.5, tone));
	dirt_color = mix(dirt_color, dirt_high, smoothstep(0.5, 0.74, tone));
	// Sombra pintada donde el pasto termina, como si tuviera espesor.
	dirt_color *= mix(0.84, 1.0, smoothstep(0.55, 0.8, edge));

	vec3 color = mix(grass_paint(p), dirt_color, soil);
	vec2 past = max(inside.xy - p, p - inside.zw);
	color *= mix(1.0, outside_shade, smoothstep(-0.5, 3.0, max(past.x, past.y)));

	ALBEDO = color;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += toon_shadow(ATTENUATION, LIGHT_IS_DIRECTIONAL) * toon_band(dot(NORMAL, LIGHT), 0.1) * LIGHT_COLOR / PI;
}
