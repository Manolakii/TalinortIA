// Piedra y madera talladas de la prueba cómic: cada cara es un tono plano, con el filo gastado
// más claro. La malla la arma ComicMeshes: UV.x = distancia al filo en metros, COLOR.r = tono de
// la cara, COLOR.g = altura (0 abajo, 1 arriba).
shader_type spatial;
render_mode specular_disabled;

#include "res://assets/shaders/comic/comic_common.gdshaderinc"

uniform vec3 base_color : source_color = vec3(0.385, 0.39, 0.345);
uniform vec3 edge_color : source_color = vec3(0.56, 0.56, 0.48);
uniform float edge_width = 0.035;
uniform float edge_amount : hint_range(0.0, 1.0) = 0.2;
uniform vec3 moss_color : source_color = vec3(0.25, 0.32, 0.24);
uniform float moss_amount : hint_range(0.0, 1.0) = 0.35;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// El ruido se proyecta de frente a cada cara (arriba, norte-sur o costado). Mezclando los tres
	// ejes en uno salían rayas en diagonal.
	vec3 facing = abs(world_normal);
	vec2 p = facing.y > 0.6 ? world_pos.xz : (facing.z > facing.x ? world_pos.xy : world_pos.zy);
	float n = noise_at(p * 0.16);
	vec3 color = base_color * mix(0.78, 1.14, COLOR.r);
	color *= 0.96 + 0.08 * smoothstep(0.35, 0.65, n);
	// Musgo en manchas, solo en lo que mira para arriba.
	float moss = smoothstep(0.58, 0.74, noise_at(p * 0.05 + 0.2) + (moss_amount - 0.35))
			* smoothstep(0.55, 0.8, world_normal.y);
	color = mix(color, moss_color, moss);
	// Filo gastado: más ancho o más fino según el ruido, y más fuerte en lo de arriba.
	float worn = edge_width * smoothstep(0.4, 0.66, noise_at(p * 0.22));
	float edge = 1.0 - smoothstep(worn * 0.6, worn + 0.012, UV.x);
	color = mix(color, edge_color, edge * edge_amount * mix(0.3, 1.0, clamp(world_normal.y + 0.3, 0.0, 1.0)) * (1.0 - moss));
	// Al pie, más oscuro: apoya la piedra en el piso.
	color *= mix(0.62, 1.0, smoothstep(0.0, 0.4, COLOR.g));
	ALBEDO = color;
	ROUGHNESS = 1.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// Dos escalones: media luz y luz plena.
	float band = 0.45 * toon_band(ndl, 0.06) + 0.55 * smoothstep(0.42, 0.56, ndl);
	DIFFUSE_LIGHT += toon_shadow(ATTENUATION, LIGHT_IS_DIRECTIONAL) * band * LIGHT_COLOR / PI;
}
