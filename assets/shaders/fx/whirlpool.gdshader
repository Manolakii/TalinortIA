// Remolino en el piso (Kanji Azul): brazos en espiral que giran hacia el centro, con cresta clara.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 core_color : source_color = vec4(0.85, 0.95, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.35, 0.65, 1.0, 1.0);
uniform float core_glow = 1.3;
uniform float opacity = 0.7;
uniform float speed = 4.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float angle = atan(p.y, p.x);
	float spiral = angle * 3.0 - 7.0 * log(r + 0.12) - TIME * speed;
	float wave = 0.5 + 0.5 * sin(spiral);
	float arm = smoothstep(0.55, 0.95, wave);
	float crest = smoothstep(0.93, 1.0, wave) * smoothstep(0.12, 0.4, r);
	// El borde marca hasta dónde llega.
	float rim = smoothstep(0.95, 0.975, r) * (1.0 - smoothstep(0.985, 1.0, r));
	ALBEDO = mix(edge_color.rgb, core_color.rgb * core_glow, max(crest, rim * 0.5));
	ALPHA = clamp(0.12 + arm * 0.5 * mix(1.0, 0.6, r) + crest * 0.4 + rim * 0.6, 0.0, 1.0) * opacity;
}
