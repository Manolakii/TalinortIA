// Matas de pasto de la prueba cómic. UV.y = 0 en la raíz y 1 en la punta.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

#include "res://assets/shaders/comic/comic_common.gdshaderinc"

uniform vec3 tip_tint : source_color = vec3(0.44, 0.54, 0.34);
uniform float tip_amount : hint_range(0.0, 1.0) = 0.5;
uniform float wind_strength = 0.06;

varying vec3 root_pos;

void vertex() {
	root_pos = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float gust = sin(TIME * 1.3 + root_pos.x * 0.3 + root_pos.z * 0.2);
	gust += 0.4 * sin(TIME * 3.0 + root_pos.z * 0.6);
	vec3 wind = vec3(1.0, 0.0, 0.4) * gust * wind_strength * UV.y * UV.y;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(wind, 0.0)).xyz;
}

void fragment() {
	vec3 base = grass_paint(root_pos.xz);
	ALBEDO = mix(base * 0.92, mix(base, tip_tint, tip_amount), smoothstep(0.1, 0.9, UV.y)) * COLOR.rgb;
	ROUGHNESS = 1.0;
	// La normal mira siempre para arriba, de los dos lados de la brizna. Sin esto, Godot la da
	// vuelta cuando se ve de atrás y la brizna queda negra (las rayas negras del pasto actual).
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}

void light() {
	DIFFUSE_LIGHT += toon_shadow(ATTENUATION, LIGHT_IS_DIRECTIONAL) * toon_band(dot(NORMAL, LIGHT), 0.1) * LIGHT_COLOR / PI;
}
