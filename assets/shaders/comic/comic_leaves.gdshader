// Copas de los árboles del estilo cómic. La malla (ComicMeshes.crown) le da a cada hoja la normal de
// la bola a la que pertenece, así la copa se ilumina por masas y no hoja por hoja. COLOR.r = tono.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

#include "res://assets/shaders/comic/comic_common.gdshaderinc"

uniform vec3 leaf_dark : source_color = vec3(0.12, 0.2, 0.2);
uniform vec3 leaf_mid : source_color = vec3(0.19, 0.29, 0.22);
uniform vec3 leaf_light : source_color = vec3(0.33, 0.41, 0.25);

varying vec3 mass_normal;
varying float pick;

void vertex() {
	mass_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	pick = COLOR.r;
	VERTEX += leaf_sway(MODEL_MATRIX, VERTEX, TIME);
}

void fragment() {
	float up = mass_normal.y + (pick - 0.5) * 0.5;
	vec3 color = mix(leaf_dark, leaf_mid, smoothstep(0.1, 0.25, up));
	ALBEDO = mix(color, leaf_light, smoothstep(0.72, 0.84, up) * 0.8);
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(mass_normal, 0.0)).xyz);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = 0.5 * toon_band(ndl, 0.08) + 0.5 * smoothstep(0.5, 0.62, ndl);
	DIFFUSE_LIGHT += max(toon_shadow(ATTENUATION, LIGHT_IS_DIRECTIONAL), LIGHT_IS_DIRECTIONAL ? 0.4 : 0.0) * band * LIGHT_COLOR / PI;
}
