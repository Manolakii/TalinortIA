// Personajes y enemigos de la prueba cómic: toon suave de dos escalones, con la sombra teñida de
// azul en vez de oscurecida. No usa la luz ambiente de la escena, así se ven igual de vivos en
// cualquier fondo.
shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform vec3 shade_tint : source_color = vec3(0.5, 0.58, 0.82);
uniform float softness : hint_range(0.01, 0.5) = 0.07;
uniform float brightness = 1.0;
uniform float saturation = 1.0;
uniform float rim = 0.7;
// Destello al recibir daño: lo copia el script del material original.
uniform float flash = 0.0;

void fragment() {
	vec3 color = texture(albedo_tex, UV).rgb * albedo_color.rgb;
	float gray = dot(color, vec3(0.2126, 0.7152, 0.0722));
	ALBEDO = max(mix(vec3(gray), color, saturation), vec3(0.0)) * brightness;
	ROUGHNESS = 1.0;
	// Relleno parejo: es lo que se ve en el lado de la sombra.
	EMISSION = ALBEDO * shade_tint * 0.5 + vec3(flash);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = 0.62 * smoothstep(0.2, 0.2 + softness, ndl) + 0.38 * smoothstep(0.62, 0.62 + softness, ndl);
	float lit = smoothstep(0.25, 0.75, ATTENUATION);
	// Filo de luz en el borde, del lado que da al sol.
	float edge = smoothstep(0.62, 0.72, 1.0 - max(dot(NORMAL, VIEW), 0.0)) * step(0.0, ndl);
	DIFFUSE_LIGHT += (band + edge * rim) * lit * LIGHT_COLOR / PI;
}
