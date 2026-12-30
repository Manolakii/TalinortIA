// Vacío del estilo cómic: no es una mancha negra, se ve la pared del barranco. Se calcula por dónde
// sigue la mirada debajo del piso hasta chocar con el borde de enfrente o con una repisa, y ahí se pinta
// la tierra en capas, que se pierde en azul oscuro (el violeta es de la sombra).
shader_type spatial;
render_mode unshaded, depth_draw_opaque;

#include "res://assets/shaders/comic/comic_common.gdshaderinc"

uniform vec2 size_m = vec2(10.0, 10.0);
uniform bool round_shape = true;
uniform vec4 ledges[4];
uniform int ledge_count = 0;
uniform vec3 soil : source_color = vec3(0.4, 0.31, 0.23);
uniform vec3 stone : source_color = vec3(0.36, 0.36, 0.34);
uniform vec3 abyss : source_color = vec3(0.035, 0.05, 0.085);
uniform vec3 mist : source_color = vec3(0.13, 0.18, 0.26);
// A cuántos metros de profundidad ya no se ve la pared.
uniform float fade_m = 7.0;
uniform float light_level = 1.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = (UV - 0.5) * size_m;
	vec2 half_size = size_m * 0.5;
	float r = half_size.x;
	if (round_shape && length(p) > r) {
		discard;
	}
	vec3 look = normalize(world_pos - CAMERA_POSITION_WORLD);
	vec2 dir = look.xz;
	float drop = max(-look.y, 0.05);
	vec2 safe = vec2(abs(dir.x) < 0.0001 ? 0.0001 : dir.x, abs(dir.y) < 0.0001 ? 0.0001 : dir.y);
	// Hasta dónde llega la mirada antes de chocar con el borde del agujero.
	float t;
	float side; // 1 = pared que mira a la cámara, 0 = de costado
	if (round_shape) {
		float a = dot(dir, dir);
		float b = dot(p, dir);
		float c = dot(p, p) - r * r;
		t = (-b + sqrt(max(b * b - a * c, 0.0))) / max(a, 0.0001);
		side = abs(normalize(p + dir * t).y);
	} else {
		vec2 to_edge = (sign(safe) * half_size - p) / safe;
		t = min(to_edge.x, to_edge.y);
		side = step(to_edge.y, to_edge.x);
	}
	for (int i = 0; i < 4; i++) {
		if (i >= ledge_count) {
			break;
		}
		vec2 q = p - ledges[i].xy;
		if (abs(q.x) < ledges[i].z && abs(q.y) < ledges[i].w) {
			discard;
		}
		vec2 t1 = (-ledges[i].zw - q) / safe;
		vec2 t2 = (ledges[i].zw - q) / safe;
		vec2 enter = min(t1, t2);
		vec2 leave = max(t1, t2);
		float hit = max(enter.x, enter.y);
		if (hit > 0.0 && hit < min(leave.x, leave.y) && hit < t) {
			t = hit;
			side = step(enter.x, enter.y);
		}
	}
	float down = t * drop;
	vec2 at = world_pos.xz + dir * t;
	// Largo a lo largo de la pared: x en las que miran a la cámara, z en las de costado.
	float u = mix(at.y, at.x, step(0.5, side));
	// Capas de tierra y piedra, con el borde ondulado y cortes verticales como de roca partida.
	float wave = (noise_at(vec2(u * 0.05, 0.3)) - 0.5) * 1.5;
	float chunk = noise_at(vec2(u * 0.16, floor((down + wave) / 1.15) * 0.37));
	float layer = fract((down + wave) / 2.3);
	vec3 wall = mix(soil, stone, step(0.5, layer));
	wall *= mix(0.84, 1.05, smoothstep(0.44, 0.56, chunk));
	wall *= mix(0.62, 1.0, smoothstep(0.0, 0.05, abs(layer - 0.5)) * smoothstep(0.0, 0.05, min(layer, 1.0 - layer)));
	wall *= mix(0.62, 1.0, side);
	// Bajo el borde del pasto cuelga una franja de tierra más oscura.
	wall *= mix(0.55, 1.0, smoothstep(0.1, 0.22, down + (noise_at(vec2(u * 0.3, 0.7)) - 0.5) * 0.3));
	float gone = smoothstep(0.0, fade_m, down);
	vec3 color = mix(wall * 0.8, abyss, sqrt(gone));
	// Niebla que se mueve en el fondo.
	vec2 low = world_pos.xz + dir * min(t, 9.0);
	float haze = smoothstep(0.5, 0.62, noise_at(low * 0.035 + vec2(TIME * 0.004, TIME * 0.002)));
	color = mix(color, mist, haze * smoothstep(0.55, 1.0, gone) * 0.7);
	ALBEDO = color * light_level;
}
