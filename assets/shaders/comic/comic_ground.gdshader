// Piso de la prueba cómic: pasto y tierra en manchas planas, con borde pintado entre los dos.
// Usa la misma máscara de tierra que el piso del juego (GroundWithGrass).
shader_type spatial;
render_mode specular_disabled;

#include "res://assets/shaders/comic/comic_common.gdshaderinc"

uniform sampler2D dirt_mask : filter_linear, repeat_disable;
uniform vec2 mask_world_size = vec2(110.0, 80.0);
uniform vec3 dirt_deep : source_color = vec3(0.27, 0.215, 0.17);
uniform vec3 dirt_mid : source_color = vec3(0.325, 0.262, 0.2);
uniform vec3 dirt_high : source_color = vec3(0.385, 0.315, 0.235);
// Más allá de la pared norte, el piso se oscurece: la vista se queda en la sala.
uniform float outside_z = -8.0;
uniform float outside_shade : hint_range(0.0, 1.0) = 0.45;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float dirt = texture(dirt_mask, p / mask_world_size + 0.5).r;
	// Borde irregular entre pasto y tierra.
	float edge = dirt + (noise_at(p * 0.09) - 0.5) * 0.55 + (noise_at(p * 0.31) - 0.5) * 0.25;
	float soil = smoothstep(0.46, 0.54, edge);

	float tone = noise_at(p * 0.03 + 0.6) * 0.7 + noise_at(p * 0.11) * 0.3;
	vec3 dirt_color = mix(dirt_deep, dirt_mid, smoothstep(0.34, 0.42, tone));
	dirt_color = mix(dirt_color, dirt_high, smoothstep(0.56, 0.64, tone));
	// Sombra pintada donde el pasto termina, como si tuviera espesor.
	dirt_color *= mix(0.68, 1.0, smoothstep(0.54, 0.72, edge));

	vec3 color = mix(grass_paint(p), dirt_color, soil);
	// Pinceladas largas y apenas marcadas.
	vec2 q = vec2(p.x * 0.8 + p.y * 0.6, p.y * 0.8 - p.x * 0.6);
	color *= 0.97 + 0.05 * smoothstep(0.35, 0.65, noise_at(q * vec2(0.03, 0.3)));
	color *= mix(1.0, outside_shade, smoothstep(outside_z + 0.5, outside_z - 3.0, p.y));

	ALBEDO = color;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += toon_shadow(ATTENUATION) * toon_band(dot(NORMAL, LIGHT), 0.1) * LIGHT_COLOR / PI;
}
