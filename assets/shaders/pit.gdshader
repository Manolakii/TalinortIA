shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
// Agujero del vacío (Pozo sin fondo y barrancos): se oscurece hacia adentro hasta el negro, con un
// polvito que cae y se mueve despacio, para que se lea como una caída y no como una mancha.

uniform vec2 size_m = vec2(10.0, 10.0);
uniform bool round_shape = true;
uniform vec3 edge_color : source_color = vec3(0.22, 0.17, 0.12);
// Cuánto mide la franja que se va oscureciendo desde el borde (metros).
uniform float fade_m = 2.2;
// Repisas de tierra firme adentro del barranco (coordenadas del agujero: centro x, z, medio ancho, fondo).
uniform vec4 ledges[4];
uniform int ledge_count = 0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 p = (UV - 0.5) * size_m;
	float depth;
	if (round_shape) {
		float r = size_m.x * 0.5;
		if (length(p) > r) {
			discard;
		}
		depth = clamp((r - length(p)) / fade_m, 0.0, 1.0);
	} else {
		vec2 d = size_m * 0.5 - abs(p);
		depth = clamp(min(d.x, d.y) / fade_m, 0.0, 1.0);
	}
	for (int i = 0; i < 4; i++) {
		if (i >= ledge_count) {
			break;
		}
		vec2 q = abs(p - ledges[i].xy) - ledges[i].zw;
		float dl = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
		if (dl < 0.0) {
			discard;
		}
		// Cerca de la repisa también se ve el borde de tierra, no el negro.
		depth = min(depth, clamp(dl / fade_m, 0.0, 1.0));
	}
	vec3 color = mix(edge_color, vec3(0.0), smoothstep(0.0, 1.0, depth));
	// Polvo que cae: puntitos claros que se mueven hacia adentro.
	vec2 cell = floor(p * 5.0 + vec2(0.0, TIME * 1.2));
	float dust = step(0.993, hash(cell)) * (1.0 - depth * 0.7) * 0.25;
	ALBEDO = color + vec3(dust);
}
