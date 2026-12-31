shader_type spatial;
// Kanji del Maestro arriba de la cabeza: siempre de frente, adelante de todo y sin sombra. El trazo va en
// su color, con un borde finito para que se lea en cualquier piso y un brillo suave del mismo color.
render_mode unshaded, depth_test_disabled, shadows_disabled, cull_disabled, blend_mix, fog_disabled;

uniform sampler2D sign_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 fill : source_color = vec4(1.0);
uniform vec4 edge : source_color = vec4(0.05, 0.05, 0.07, 1.0);
uniform vec4 glow : source_color = vec4(1.0);
uniform float edge_width = 0.014;
uniform float glow_strength = 0.75;
uniform float flash = 0.0;
uniform float fade = 1.0;
// Cuánto lugar queda alrededor del dibujo para el brillo.
const float ROOM = 1.3;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			normalize(INV_VIEW_MATRIX[0]) * length(MODEL_MATRIX[0].xyz),
			normalize(INV_VIEW_MATRIX[1]) * length(MODEL_MATRIX[1].xyz),
			normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
}

float ink(vec2 uv, float lod) {
	vec2 inside = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	return textureLod(sign_tex, uv, lod).a * inside.x * inside.y;
}

void fragment() {
	vec2 uv = (UV - 0.5) * ROOM + 0.5;
	vec2 on = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	float body = texture(sign_tex, uv).a * on.x * on.y;
	float border = body;
	for (int i = 0; i < 12; i++) {
		float a = 6.2831853 * float(i) / 12.0;
		border = max(border, ink(uv + vec2(cos(a), sin(a)) * edge_width, 1.5));
	}
	float halo = 0.0;
	for (int i = 0; i < 8; i++) {
		float a = 6.2831853 * float(i) / 8.0;
		halo += ink(uv + vec2(cos(a), sin(a)) * 0.05, 5.0);
	}
	halo = smoothstep(0.0, 0.75, halo / 8.0 + ink(uv, 5.0) * 0.5) * glow_strength * (1.0 + flash);
	vec3 stroke = mix(fill.rgb, glow.rgb * 1.3 + 0.25, flash * 0.8);
	vec3 color = mix(edge.rgb, stroke, body);
	float solid = max(body, border * edge.a);
	ALBEDO = mix(glow.rgb, color, solid / max(solid + halo * (1.0 - solid), 0.001));
	ALPHA = clamp(solid + halo * (1.0 - solid), 0.0, 1.0) * fade;
}
