// Destello de impacto y brillo de los proyectiles: una estrella de cuatro puntas que mira a la
// cámara, con centro claro y puntas de color.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

uniform vec4 core_color : source_color = vec4(1.0);
uniform vec4 edge_color : source_color = vec4(0.3, 0.6, 1.0, 1.0);
uniform float core_glow = 2.0;
uniform float turn = 0.0;
uniform float opacity = 1.0;
// Cuánto se acerca a la cámara, en metros, para que no lo tape el cuerpo golpeado.
uniform float pull = 1.4;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	float away = length(CAMERA_POSITION_WORLD - center);
	center += (CAMERA_POSITION_WORLD - center) / away * pull;
	float size = length(MODEL_MATRIX[0].xyz) * (1.0 - pull / away);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size,
			INV_VIEW_MATRIX[2] * size, vec4(center, 1.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
	vec2 d = abs(p);
	float far = clamp(1.0 - length(p), 0.0, 1.0);
	float ray = max(1.0 - d.x / max(0.13 * (1.0 - d.y), 0.001), 1.0 - d.y / max(0.13 * (1.0 - d.x), 0.001));
	ray = clamp(ray, 0.0, 1.0) * smoothstep(0.0, 0.35, far);
	float heart = smoothstep(0.62, 0.95, far);
	float halo = far * far * 0.4;
	float core = clamp(heart + ray * ray * smoothstep(0.25, 0.8, far), 0.0, 1.0);
	ALBEDO = mix(edge_color.rgb, core_color.rgb * core_glow, core);
	ALPHA = clamp(max(max(ray, heart), halo), 0.0, 1.0) * opacity;
}
