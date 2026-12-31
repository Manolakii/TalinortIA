shader_type spatial;
// Columna de luz del color del jugador cuando confirma su personaje. Se apaga hacia arriba. Solo se dibuja
// la mitad de atrás, así no lava los colores del modelo.
render_mode unshaded, blend_add, cull_front, shadows_disabled, depth_draw_never, fog_disabled;

uniform vec4 color : source_color = vec4(1.0);
uniform float strength = 0.0;

void fragment() {
	float height = clamp(1.0 - UV.y / 0.5, 0.0, 1.0); // CylinderMesh sin tapas: UV.y 0 arriba, 0.5 abajo
	float rays = 0.75 + 0.25 * sin(UV.x * 50.0 + TIME * 0.7) * sin(UV.x * 31.0 - TIME * 0.5);
	float facing = abs(dot(NORMAL, VIEW));
	ALBEDO = color.rgb;
	ALPHA = pow(1.0 - height, 2.0) * rays * facing * strength;
}
