// Barro, agua honda y vado del estilo cómic: manchas planas pintadas, con la misma forma que la zona
// del juego (room_zone.gdshader), de donde se copian las medidas.
shader_type spatial;
render_mode specular_disabled, depth_draw_opaque;

#include "res://assets/shaders/comic/comic_common.gdshaderinc"

// 0 = barro, 1 = agua honda, 2 = vado (agua baja).
uniform int mode = 0;
uniform vec2 zone_m = vec2(10.0, 4.0);
uniform vec2 plane_m = vec2(11.6, 5.6);
uniform bool round_shape = false;
uniform vec4 islands[6];
uniform int island_count = 0;
uniform vec2 flow = vec2(1.0, 0.0);

// El agua va para el azul: el verde agua es de la curación.
uniform vec3 water_shore : source_color = vec3(0.35, 0.445, 0.485);
uniform vec3 water_mid : source_color = vec3(0.275, 0.37, 0.425);
uniform vec3 water_deep : source_color = vec3(0.215, 0.3, 0.365);
uniform vec3 foam : source_color = vec3(0.68, 0.73, 0.74);
uniform vec3 bed : source_color = vec3(0.37, 0.4, 0.38);
uniform vec3 mud_shore : source_color = vec3(0.3, 0.25, 0.19);
uniform vec3 mud_mid : source_color = vec3(0.243, 0.203, 0.155);
uniform vec3 mud_deep : source_color = vec3(0.213, 0.18, 0.142);
uniform vec3 puddle_color : source_color = vec3(0.275, 0.305, 0.3);
// Cuánta luz hay en la sala (1 de día).
uniform float light_level = 1.0;

varying vec3 world_pos;

float sd_box(vec2 p, vec2 half_size) {
	vec2 d = abs(p) - half_size;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = (UV - 0.5) * plane_m;
	vec2 w = world_pos.xz;
	float wobble = (noise_at(w * 0.05) - 0.5) * 1.3 + (noise_at(w * 0.17 + 0.3) - 0.5) * 0.35;
	float d = round_shape ? length(p) - zone_m.x * 0.5 : sd_box(p, zone_m * 0.5);
	d += wobble;
	float dry = 1e5;
	for (int i = 0; i < 6; i++) {
		if (i >= island_count) {
			break;
		}
		dry = min(dry, sd_box(p - islands[i].xy, islands[i].zw - vec2(0.35)) - 0.35 + wobble * 0.8);
	}
	d = max(d, -dry);
	float inside = smoothstep(0.04, -0.04, d);
	if (inside <= 0.001) {
		discard;
	}
	float depth = -d;
	vec2 along = vec2(dot(w, flow), dot(w, vec2(-flow.y, flow.x)));
	vec3 color;
	if (mode == 0) {
		float n = noise_at(w * 0.07 + 0.4) - 0.5;
		color = mix(mud_shore, mud_mid, smoothstep(0.34, 0.46, depth + n * 0.5));
		color = mix(color, mud_deep, smoothstep(1.2, 1.4, depth + n * 2.6));
		// Labio más oscuro contra el pasto: el barro está hundido.
		color *= mix(0.7, 1.0, smoothstep(0.06, 0.16, depth));
		// Charcos: mancha plana del color del cielo, con un filo claro que se mueve apenas.
		float wet = noise_at(w * vec2(0.038, 0.055) + 0.15) + smoothstep(0.5, 1.6, depth) * 0.1 - 0.1;
		float puddle = smoothstep(0.635, 0.642, wet) * smoothstep(0.5, 0.9, depth);
		color = mix(color, puddle_color * 0.78, puddle);
		float gleam = smoothstep(0.672, 0.68, wet + (noise_at(w * 0.2 + TIME * 0.006) - 0.5) * 0.12);
		color = mix(color, puddle_color, puddle * gleam * 0.6);
	} else {
		bool deep_water = mode == 1;
		vec2 drift = flow * TIME * (deep_water ? 0.012 : 0.03);
		float n = noise_at(w * 0.06 - drift) - 0.5;
		if (deep_water) {
			color = mix(water_shore, water_mid, smoothstep(0.5, 0.62, depth + n * 0.7));
			color = mix(color, water_deep, smoothstep(1.5, 1.68, depth + n * 1.6));
		} else {
			// Vado: se ve el fondo de piedras planas.
			float stones = noise_at(w * 0.24);
			vec3 floor_color = mix(bed * 0.8, bed, smoothstep(0.52, 0.55, stones));
			color = mix(floor_color, mix(water_shore, water_mid, smoothstep(0.5, 0.8, depth + n)), 0.62);
		}
		// Rayitas de corriente, cortas y finas, a lo largo del agua.
		vec2 s = vec2(along.x * 0.035 - TIME * (deep_water ? 0.012 : 0.035), along.y * 0.2);
		float streak = smoothstep(0.7, 0.71, noise_at(s) + (noise_at(w * 0.11) - 0.5) * 0.25);
		color = mix(color, mix(water_shore, foam, 0.4), streak * 0.6);
		// Espuma de la orilla: una línea que respira y otra, cortada, un poco más adentro.
		float breath = sin(TIME * 1.1 + w.x * 0.7 + w.y * 0.5) * 0.05;
		float line = 1.0 - smoothstep(0.1, 0.13, depth + breath * 0.6);
		float second = smoothstep(0.045, 0.03, abs(depth - 0.36 - breath)) * smoothstep(0.48, 0.52, noise_at(w * 0.13 + drift));
		color = mix(color, foam, max(line * 0.85, second * 0.6));
	}
	ALBEDO = color;
	ROUGHNESS = 1.0;
	ALPHA = inside;
}

void light() {
	DIFFUSE_LIGHT += toon_shadow(ATTENUATION, LIGHT_IS_DIRECTIONAL) * toon_band(dot(NORMAL, LIGHT), 0.1) * LIGHT_COLOR / PI;
}
