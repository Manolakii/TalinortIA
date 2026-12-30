// Fondo de las pantallas con un personaje hablando: el juego oscurecido y unos rayos de historieta que
// giran despacio detrás de él.
shader_type canvas_item;

uniform vec2 center = vec2(0.3, 0.5);
uniform float aspect = 1.78;
uniform vec3 ray_color : source_color = vec3(0.42, 0.32, 0.2);
uniform float strength = 0.24;

void fragment() {
	vec2 d = (UV - center) * vec2(aspect, 1.0);
	float r = length(d);
	float a = atan(d.y, d.x) + TIME * 0.03;
	float rays = smoothstep(-0.12, 0.12, sin(a * 14.0));
	float light = rays * smoothstep(1.15, 0.1, r) * strength + smoothstep(0.75, 0.0, r) * strength * 0.7;
	COLOR = vec4(vec3(0.016, 0.013, 0.012) + ray_color * light, 0.97);
}
