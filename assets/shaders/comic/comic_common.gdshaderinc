// Prueba de estilo cómic (2026-12-29): lo que comparten los shaders del escenario.
// El ruido sale de una textura simplex sin costuras. NO usar el fract(sin(...)) de los shaders
// viejos: se parte en el borde de cada celda y es lo que dibuja los bloquecitos cuadrados.

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

uniform vec3 grass_deep : source_color = vec3(0.212, 0.28, 0.228);
uniform vec3 grass_mid : source_color = vec3(0.23, 0.3, 0.238);
uniform vec3 grass_high : source_color = vec3(0.254, 0.323, 0.247);

float noise_at(vec2 p) {
	return texture(noise_tex, p).r;
}

// Color del pasto en un punto del mundo: tres tonos parecidos que se funden de a poco, como acuarela.
// Lo usan el piso y las matas, así las matas nacen del color del piso y no se recortan.
vec3 grass_paint(vec2 p) {
	float warp = noise_at(p * 0.03) - 0.5;
	float tone = noise_at(p * 0.014 + warp * 0.08) * 0.75 + noise_at(p * 0.05 + 0.37) * 0.25;
	vec3 color = mix(grass_deep, grass_mid, smoothstep(0.3, 0.52, tone));
	return mix(color, grass_high, smoothstep(0.5, 0.74, tone));
}

// Banda de luz con borde suave. La sombra no es negra: la llena la luz ambiente azulada.
float toon_band(float ndl, float softness) {
	return smoothstep(-softness, softness, ndl - 0.12);
}

// Sombra del sol con borde marcado. Nunca del todo a oscuras: un personaje parado en la sombra se
// tiene que ver. Las luces chicas (armas, antorchas) usan su caída normal; si se les pusiera ese
// mínimo, iluminarían en bloques cuadrados hasta donde llega su alcance.
float toon_shadow(float attenuation, bool is_sun) {
	return is_sun ? mix(0.14, 1.0, smoothstep(0.25, 0.75, attenuation)) : attenuation;
}

// Vaivén de las hojas. Está acá porque comic_see_through_depth tiene que mover todo exactamente igual.
vec3 leaf_sway(mat4 model, float time) {
	vec3 world = (model * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 sway = vec3(1.0, 0.0, 0.4) * 0.03 * sin(time * 1.1 + world.x * 0.8 + world.y);
	return (inverse(model) * vec4(sway, 0.0)).xyz;
}
