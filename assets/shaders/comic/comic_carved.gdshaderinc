// Cuerpo de comic_rock y comic_piece: caras de tono plano con el filo gastado, musgo arriba y el pie más
// oscuro. Con PAINTED el color viene en cada vértice.
#include "res://assets/shaders/comic/comic_common.gdshaderinc"

#ifdef PAINTED
uniform vec3 piece_tint : source_color = vec3(1.0);
uniform float piece_saturation = 0.8;
#endif
uniform vec3 base_color : source_color = vec3(0.385, 0.39, 0.345);
uniform vec3 edge_color : source_color = vec3(0.56, 0.56, 0.48);
uniform float edge_width = 0.035;
uniform float edge_amount : hint_range(0.0, 1.0) = 0.2;
uniform vec3 moss_color : source_color = vec3(0.25, 0.32, 0.24);
uniform float moss_amount : hint_range(0.0, 1.0) = 0.35;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// El ruido se proyecta de frente a cada cara (arriba, norte-sur o costado). Mezclando los tres
	// ejes en uno salían rayas en diagonal.
	vec3 facing = abs(world_normal);
	vec2 p = facing.y > 0.6 ? world_pos.xz : (facing.z > facing.x ? world_pos.xy : world_pos.zy);
	float n = noise_at(p * 0.16);
#ifdef PAINTED
	vec3 paint = pow(COLOR.rgb, vec3(2.2)) * piece_tint;
	paint = mix(vec3(dot(paint, vec3(0.2126, 0.7152, 0.0722))), paint, piece_saturation);
	// Lo muy claro (revoque, hueso, lona) baja: si no, brilla más que los personajes.
	paint /= 1.0 + 1.1 * max(dot(paint, vec3(0.2126, 0.7152, 0.0722)) - 0.12, 0.0) * 2.0;
	vec3 worn_color = mix(paint, vec3(1.0), 0.16) * 1.15;
	float tone = COLOR.a;
	float high = UV.y;
#else
	vec3 paint = base_color;
	vec3 worn_color = edge_color;
	float tone = COLOR.r;
	float high = COLOR.g;
#endif
	vec3 color = paint * mix(0.78, 1.14, tone);
	color *= 0.96 + 0.08 * smoothstep(0.35, 0.65, n);
	// Musgo en manchas, solo en lo que mira para arriba.
	float moss = smoothstep(0.58, 0.74, noise_at(p * 0.05 + 0.2) + (moss_amount - 0.35))
			* smoothstep(0.55, 0.8, world_normal.y);
	color = mix(color, moss_color, moss);
	// Filo gastado: más ancho o más fino según el ruido, y más fuerte en lo de arriba.
	float worn = edge_width * smoothstep(0.4, 0.66, noise_at(p * 0.22));
	float edge = 1.0 - smoothstep(worn * 0.6, worn + 0.012, UV.x);
	color = mix(color, worn_color, edge * edge_amount * mix(0.3, 1.0, clamp(world_normal.y + 0.3, 0.0, 1.0)) * (1.0 - moss));
	// Al pie, más oscuro: apoya la piedra en el piso.
	color *= mix(0.62, 1.0, smoothstep(0.0, 0.4, high));
	ALBEDO = color;
	ROUGHNESS = 1.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// Dos escalones: media luz y luz plena.
	float band = 0.45 * toon_band(ndl, 0.06) + 0.55 * smoothstep(0.42, 0.56, ndl);
	DIFFUSE_LIGHT += toon_shadow(ATTENUATION, LIGHT_IS_DIRECTIONAL) * band * LIGHT_COLOR / PI;
}
