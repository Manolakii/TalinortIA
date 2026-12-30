// Chispa alargada: se estira hacia donde va y siempre muestra la cara a la cámara.
// La partícula trae la dirección en su eje Y (align_y) y lo transparente en COLOR.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, world_vertex_coords;

uniform vec4 core_color : source_color = vec4(1.0);
uniform vec4 edge_color : source_color = vec4(0.3, 0.6, 1.0, 1.0);
uniform float core_glow = 2.0;
uniform float thickness = 0.16;

void vertex() {
	vec3 along = MODEL_MATRIX[1].xyz;
	vec3 center = MODEL_MATRIX[3].xyz;
	vec3 across = cross(along, CAMERA_POSITION_WORLD - center);
	across = normalize(across + vec3(0.00001)) * length(along) * thickness;
	VERTEX = center + along * (0.5 - UV.y) + across * (UV.x - 0.5);
	// Más cerca de la cámara, para que no las tape el cuerpo golpeado.
	VERTEX += normalize(CAMERA_POSITION_WORLD - center) * 1.2;
}

void fragment() {
	float across = abs(UV.x * 2.0 - 1.0);
	// Aguja: gruesa adelante, afinada atrás.
	float half_width = smoothstep(0.0, 0.18, UV.y) * (1.0 - UV.y);
	float body = 1.0 - smoothstep(half_width * 0.6, half_width + 0.001, across);
	float core = 1.0 - smoothstep(half_width * 0.2, half_width * 0.6 + 0.001, across);
	ALBEDO = mix(edge_color.rgb, core_color.rgb * core_glow, core);
	ALPHA = body * COLOR.a;
}
