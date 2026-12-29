// Prueba de estilo cómic (2026-12-29): lo que comparten los shaders del escenario.
// El ruido sale de una textura simplex sin costuras. NO usar el fract(sin(...)) de los shaders
// viejos: se parte en el borde de cada celda y es lo que dibuja los bloquecitos cuadrados.

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

uniform vec3 grass_deep : source_color = vec3(0.195, 0.262, 0.222);
uniform vec3 grass_mid : source_color = vec3(0.225, 0.295, 0.24);
uniform vec3 grass_high : source_color = vec3(0.275, 0.345, 0.255);

float noise_at(vec2 p) {
	return texture(noise_tex, p).r;
}

// Color del pasto en un punto del mundo: tres tonos planos con borde suave, como manchas de pincel.
// Lo usan el piso y las matas, así las matas nacen del color del piso y no se recortan.
vec3 grass_paint(vec2 p) {
	float warp = noise_at(p * 0.03) - 0.5;
	float tone = noise_at(p * 0.014 + warp * 0.08) * 0.75 + noise_at(p * 0.05 + 0.37) * 0.25;
	vec3 color = mix(grass_deep, grass_mid, smoothstep(0.38, 0.46, tone));
	return mix(color, grass_high, smoothstep(0.56, 0.64, tone));
}

// Banda de luz con borde suave. La sombra no es negra: la llena la luz ambiente azulada.
float toon_band(float ndl, float softness) {
	return smoothstep(-softness, softness, ndl - 0.12);
}

float toon_shadow(float attenuation) {
	// Nunca del todo a oscuras: un personaje parado en la sombra se tiene que ver.
	return mix(0.14, 1.0, smoothstep(0.25, 0.75, attenuation));
}
