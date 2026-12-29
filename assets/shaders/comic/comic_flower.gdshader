// Florcitas del piso de la prueba cómic. COLOR = color de los pétalos (uno por flor); UV.x = 1 en
// el centro de la flor, UV.y = 1 en el tallo.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

#include "res://assets/shaders/comic/comic_common.gdshaderinc"

uniform vec3 heart_color : source_color = vec3(0.45, 0.36, 0.24);

void fragment() {
	vec3 color = mix(COLOR.rgb, heart_color, step(0.5, UV.x));
	ALBEDO = mix(color, grass_high * 0.9, step(0.5, UV.y));
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}

void light() {
	DIFFUSE_LIGHT += toon_shadow(ATTENUATION, LIGHT_IS_DIRECTIONAL) * toon_band(dot(NORMAL, LIGHT), 0.1) * LIGHT_COLOR / PI;
}
