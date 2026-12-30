// Edificios de la ciudad flotante, vistos desde muy arriba: tonos planos, ventanas y bruma según la
// altura. Sin luces ni sombras, para que casi no cueste.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

uniform vec3 haze_color : source_color = vec3(0.27, 0.38, 0.5);
uniform vec3 wall_color : source_color = vec3(0.4, 0.49, 0.58);
uniform vec3 roof_color : source_color = vec3(0.43, 0.52, 0.6);
uniform vec3 window_color : source_color = vec3(0.58, 0.72, 0.8);
uniform vec2 window_size = vec2(2.4, 3.0);
// Entre estas alturas el edificio se pierde en la bruma.
uniform float haze_top = 0.0;
uniform float haze_bottom = -80.0;
// La torre es redonda: las ventanas van con el ángulo.
uniform float around = 0.0;

varying vec3 spot;
varying vec3 side;
varying float tone;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	// Medidas en metros desde el centro del edificio: así las ventanas no resbalan al volar.
	mat3 scale_only = mat3(vec3(length(MODEL_MATRIX[0].xyz), 0.0, 0.0), vec3(0.0, length(MODEL_MATRIX[1].xyz), 0.0),
			vec3(0.0, 0.0, length(MODEL_MATRIX[2].xyz)));
	spot = scale_only * VERTEX;
	side = NORMAL;
	tone = INSTANCE_CUSTOM.x;
}

void fragment() {
	float height = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y;
	vec3 color;
	if (side.y > 0.5) {
		color = roof_color * mix(0.85, 1.05, tone);
	} else {
		float across = around > 0.0 ? UV.x * around : (abs(side.x) > abs(side.z) ? spot.z : spot.x);
		vec2 cell = vec2(across, spot.y) / window_size;
		vec2 f = abs(fract(cell) - 0.5);
		float lit = step(0.68, hash(floor(cell) + tone * 17.0));
		float pane = step(f.x, 0.3) * step(f.y, 0.28);
		color = wall_color * mix(0.62, 0.86, tone) * (abs(side.x) > abs(side.z) ? 0.82 : 1.0);
		color = mix(color, mix(color * 0.82, window_color, lit), pane);
	}
	ALBEDO = mix(color, haze_color, smoothstep(haze_top, haze_bottom, height) * 0.94);
}
