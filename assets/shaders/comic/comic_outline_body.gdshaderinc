// Casco invertido del contorno cómic. Lo usan comic_outline y comic_ghost_outline.
uniform vec4 outline_color : source_color = vec4(0.05, 0.03, 0.08, 1.0);
// Grosor en metros del mundo, sin importar la escala del modelo.
uniform float outline_width = 0.055;
uniform float push_back = 0.22;

void vertex() {
	vec3 view = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 normal = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	view += normal * outline_width;
	// Se aleja siguiendo la mirada de la cámara: en pantalla no se mueve.
	view += normalize(view) * push_back;
	POSITION = PROJECTION_MATRIX * vec4(view, 1.0);
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
