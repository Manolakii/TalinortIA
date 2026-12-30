// Naves lejanas que cruzan la ciudad. Se mueven solas en la placa: INSTANCE_CUSTOM = velocidad, fase, y tono.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

uniform vec3 car_color : source_color = vec3(0.86, 0.93, 1.0);
uniform float span = 160.0;

varying float tone;

void vertex() {
	float at = fract(TIME * INSTANCE_CUSTOM.x / span + INSTANCE_CUSTOM.y);
	VERTEX.z += (at - 0.5) * span / length(MODEL_MATRIX[2].xyz) * sign(INSTANCE_CUSTOM.x);
	tone = INSTANCE_CUSTOM.z;
}

void fragment() {
	ALBEDO = car_color * mix(0.55, 1.0, tone);
}
