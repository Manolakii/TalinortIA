// Hojas de los árboles de la prueba cómic. Cada hoja toma la normal de la bola de la copa a la
// que pertenece (INSTANCE_CUSTOM.rgb), así la copa se ilumina por masas y no hoja por hoja.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
// 2 = "esto tapa" (ver comic_ghost).
stencil_mode write, 2;

#include "res://assets/shaders/comic/comic_common.gdshaderinc"

uniform vec3 leaf_dark : source_color = vec3(0.12, 0.2, 0.2);
uniform vec3 leaf_mid : source_color = vec3(0.19, 0.29, 0.22);
uniform vec3 leaf_light : source_color = vec3(0.33, 0.41, 0.25);
uniform bool use_instance_normal = true;

varying vec3 mass_normal;
varying float pick;

void vertex() {
	if (use_instance_normal) {
		mass_normal = normalize(INSTANCE_CUSTOM.rgb * 2.0 - 1.0);
		pick = INSTANCE_CUSTOM.a;
	} else {
		mass_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
		pick = 0.0;
	}
	vec3 world = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 sway = vec3(1.0, 0.0, 0.4) * 0.03 * sin(TIME * 1.1 + world.x * 0.8 + world.y);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(sway, 0.0)).xyz;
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
