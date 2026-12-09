shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;
// Zonas del piso de las salas hechas a mano (2026-12-09): barro, agua honda y vado.
// Borde irregular (nada de rectángulos), islas secas que dejan ver el pasto, agua con ondas
// y espuma en la orilla, barro con charcos que brillan.

// 0 = barro, 1 = agua honda, 2 = vado (agua baja).
uniform int mode = 0;
// Tamaño de la zona y del plano dibujado (un poco más grande, para el borde irregular), en metros.
uniform vec2 zone_m = vec2(10.0, 4.0);
uniform vec2 plane_m = vec2(11.6, 5.6);
uniform bool round_shape = false;
// Islas (barro) en coordenadas de la zona: centro x, centro z, medio ancho, medio fondo.
uniform vec4 islands[6];
uniform int island_count = 0;
// Hacia dónde corre el agua (para las ondas y la espuma del vado).
uniform vec2 flow = vec2(1.0, 0.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float total = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		total += noise(p) * amp;
		p *= 2.03;
		amp *= 0.5;
	}
	return total;
}

float sd_box(vec2 p, vec2 half_size) {
	vec2 d = abs(p) - half_size;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

// Piedritas redondas (celdas con un punto adentro): devuelve cuánto se está sobre una.
float pebbles(vec2 p, float density) {
	vec2 cell = floor(p);
	vec2 local = fract(p);
	float best = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			if (hash(c + 7.3) > density) {
				continue;
			}
			vec2 center = vec2(hash(c), hash(c + 3.1));
			float r = 0.18 + hash(c + 9.7) * 0.2;
			float d = length(local - vec2(float(x), float(y)) - center);
			best = max(best, smoothstep(r, r * 0.6, d));
		}
	}
	return best;
}

void fragment() {
	vec2 p = (UV - 0.5) * plane_m;
	// Distancia al borde de la zona (negativa adentro), movida con ruido: orilla irregular.
	float d = round_shape ? length(p) - zone_m.x * 0.5 : sd_box(p, zone_m * 0.5);
	d += (fbm(p * 0.55) - 0.5) * 0.9;
	// Islas secas (solo barro): agujeros redondeados e irregulares en la zona.
	float dry = 1e5;
	for (int i = 0; i < 6; i++) {
		if (i >= island_count) {
			break;
		}
		vec4 isl = islands[i];
		float di = sd_box(p - isl.xy, isl.zw - vec2(0.35)) - 0.35;
		di += (fbm(p * 0.8 + 11.0) - 0.5) * 0.7;
		dry = min(dry, di);
	}
	d = max(d, -dry);
	float inside = smoothstep(0.12, -0.12, d);
	if (inside <= 0.001) {
		discard;
	}
	float depth = clamp(-d, 0.0, 4.0);
	vec3 color;
	float rough;
	float alpha = inside;
	vec2 drift = flow * TIME;
	if (mode == 0) {
		// Barro: marrón húmedo, más seco y claro en la orilla, charcos oscuros que brillan y piedritas.
		float n = fbm(p * 0.9);
		vec3 wet = vec3(0.2, 0.13, 0.07);
		vec3 drier = vec3(0.37, 0.27, 0.16);
		color = mix(drier, wet, smoothstep(0.0, 1.1, depth) * (0.65 + n * 0.5));
		float puddle = smoothstep(0.58, 0.64, fbm(p * 0.45 + 4.0)) * smoothstep(0.4, 1.2, depth);
		color = mix(color, vec3(0.15, 0.1, 0.06), puddle * 0.7);
		// Brillo del cielo en los charcos, que se mueve un poquito.
		color += vec3(0.1, 0.11, 0.12) * puddle * smoothstep(0.5, 0.9, fbm(p * 0.8 + TIME * 0.05));
		color = mix(color, vec3(0.42, 0.36, 0.3), pebbles(p * 1.6, 0.06) * (1.0 - puddle) * 0.7);
		// Huellitas / grietas finas.
		color *= 0.92 + 0.08 * smoothstep(0.2, 0.5, abs(noise(p * 2.2) - 0.5) * 2.0);
		rough = mix(0.85, 0.08, puddle);
	} else if (mode == 1) {
		// Agua honda: clara en la orilla, oscura en el medio, con ondas y espuma en el borde.
		vec3 shallow = vec3(0.3, 0.55, 0.55);
		vec3 deep = vec3(0.1, 0.28, 0.38);
		color = mix(shallow, deep, smoothstep(0.0, 2.2, depth));
		float ripple = fbm(p * 1.3 + drift * 0.35) - fbm(p * 1.3 - drift * 0.2 + 5.0);
		color += vec3(0.05, 0.08, 0.08) * smoothstep(0.08, 0.25, ripple);
		float foam_band = smoothstep(0.35, 0.0, depth) * smoothstep(0.45, 0.7, fbm(p * 1.6 + drift * 0.6));
		color = mix(color, vec3(0.8, 0.9, 0.9), foam_band * 0.55);
		alpha = inside * mix(0.8, 0.95, smoothstep(0.0, 1.5, depth));
		rough = 0.04;
		NORMAL_MAP = normalize(vec3(0.5 + (noise(p * 2.0 + drift) - 0.5) * 0.35,
				0.5 + (noise(p * 2.0 - drift + 3.0) - 0.5) * 0.35, 1.0));
	} else {
		// Vado: agua bajita y transparente sobre piedras, con espuma que corre.
		vec3 bed = mix(vec3(0.3, 0.27, 0.2), vec3(0.52, 0.5, 0.44), pebbles(p * 1.1, 0.5));
		vec3 water = vec3(0.22, 0.5, 0.56);
		color = mix(bed, water, 0.55);
		float streak = smoothstep(0.74, 0.86, noise(vec2(dot(p, flow) * 0.8 - TIME * 1.2, dot(p, vec2(-flow.y, flow.x)) * 3.0)));
		color = mix(color, vec3(0.85, 0.93, 0.93), streak * 0.35);
		float edge_foam = smoothstep(0.3, 0.0, depth) * 0.35;
		color = mix(color, vec3(0.85, 0.92, 0.9), edge_foam);
		alpha = inside * 0.85;
		rough = 0.1;
		NORMAL_MAP = normalize(vec3(0.5 + (noise(p * 2.5 + drift * 1.5) - 0.5) * 0.3, 0.5, 1.0));
	}
	// Los colores de arriba están pensados como se ven en pantalla (sRGB): pasarlos a lineal.
	ALBEDO = pow(max(color, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = mode == 0 ? 0.35 : 0.6;
	ALPHA = alpha;
}
