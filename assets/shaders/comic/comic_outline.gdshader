// Contorno de la prueba cómic: marca la silueta y no los detalles de adentro. Es el mismo casco
// invertido del juego, pero corrido hacia atrás: lo que tiene cuerpo adelante queda tapado. Así
// puede ser más grueso sin ensuciar los modelos con muchas piezas (Pipo, Champaka).
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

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
