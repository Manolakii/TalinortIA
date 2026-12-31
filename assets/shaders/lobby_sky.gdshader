shader_type spatial;
// Fondo de la selección de personaje: la ilustración del menú, lejos y fuera de foco, como en una foto.
render_mode unshaded, shadows_disabled, fog_disabled;

uniform sampler2D art : source_color, filter_linear, repeat_disable;
uniform float blur = 0.0032;
uniform float brightness = 0.5;

void fragment() {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 16; i++) {
		// Espiral: desenfoque parejo sin cuadraditos.
		float r = sqrt((float(i) + 0.5) / 16.0);
		float a = 2.39996 * float(i);
		sum += texture(art, UV + vec2(cos(a), sin(a) * 1.78) * r * blur).rgb;
	}
	ALBEDO = sum / 16.0 * brightness;
}
