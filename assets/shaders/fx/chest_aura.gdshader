// Aura de un cofre que se puede abrir. `veil` 0 = halo en el piso; 1 = velo de luz que sube.
// Bordes suaves, para que no se confunda con el aro de un jugador ni con un aviso de ataque.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 aura_color : source_color = vec4(1.0, 0.76, 0.22, 1.0);
uniform float strength = 0.7;
uniform float pulse_speed = 0.55;
uniform float veil = 0.0;
// Cuánto está prendida.
uniform float power = 0.0;

void fragment() {
	float beat = 0.82 + 0.18 * sin(TIME * TAU * pulse_speed);
	float shape;
	if (veil < 0.5) {
		vec2 p = UV * 2.0 - 1.0;
		float r = length(p);
		float a = atan(p.y, p.x);
		// Rayitos anchos que giran despacio.
		float rays = 0.85 + 0.15 * sin(a * 6.0 + TIME * 0.7) * sin(a * 3.0 - TIME * 0.45);
		// Más fuerte pegado al cofre y se deshace hacia afuera, sin borde.
		float edge = 1.0 - smoothstep(0.2, 1.0, r);
		shape = edge * edge * mix(1.0, rays, smoothstep(0.3, 0.8, r)) * 1.15;
	} else {
		float up = clamp(1.0 - UV.y * 2.0, 0.0, 1.0);
		float a = UV.x * TAU;
		float waves = 0.6 + 0.4 * sin(a * 6.0 + TIME * 0.9) * sin(a * 3.0 - TIME * 0.6);
		// Se afina arriba y se borra en los costados, donde el cilindro se ve de canto.
		shape = pow(1.0 - up, 1.7) * waves * smoothstep(0.0, 0.45, abs(dot(NORMAL, VIEW)));
	}
	ALBEDO = aura_color.rgb * 1.25;
	ALPHA = clamp(shape * strength * beat * power, 0.0, 0.92);
}
