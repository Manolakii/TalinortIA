// El forro del chaleco de Yole, que se abre como la tapa de un libro (2026-12-30): tela con pliegues,
// ribete verde con filete dorado y costura. Se dibuja por fórmula, así queda nítido en cualquier pantalla.
shader_type canvas_item;

uniform float open : hint_range(0.0, 1.0) = 0.0;
uniform vec2 size = vec2(1500.0, 780.0);
// El borde de arriba sube desde el hombro (px) y en qué parte del ancho termina de subir.
uniform float rise = 0.0;
uniform float rise_width = 0.17;
uniform vec3 cloth : source_color = vec3(0.19, 0.115, 0.085);
uniform vec3 trim : source_color = vec3(0.24, 0.27, 0.16);
uniform vec3 thread : source_color = vec3(0.72, 0.52, 0.27);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.55);
}

void fragment() {
	vec2 p = UV * size;
	float v = p.y / size.y;
	// El borde de afuera va último y panzudo mientras se abre; abierto, apenas se mueve.
	float edge = open * (size.x - 96.0) + sin(v * PI) * 70.0 * (1.0 - open)
			+ sin(v * 7.0 + TIME * 0.9) * 5.0 * open;
	float u = clamp(p.x / max(edge, 1.0), 0.0, 1.0);
	float climb = 1.0 - clamp(u / rise_width, 0.0, 1.0);
	float top = 14.0 + sin(u * PI) * 12.0 + rise * climb * climb;
	// Donde sube, la distancia al borde se mide en diagonal: el ribete queda igual de ancho.
	float slope = rise * 2.0 * climb / (rise_width * max(edge, 1.0));
	float from_top = (p.y - top) / sqrt(1.0 + slope * slope);
	float bottom = size.y - 22.0 - sin(u * PI) * 10.0 + sin(u * 16.0 + TIME * 0.8) * 5.0;
	// Distancia al borde más cercano, hacia adentro.
	float inside = min(edge - p.x, min(from_top, bottom - p.y));
	float alpha = smoothstep(0.0, 1.5, inside);

	float folds = sin(u * 58.0 + sin(v * 3.0) * 0.8) * 0.6 + sin(u * 23.0 + 1.0) * 0.4;
	float shade = 1.0 + folds * mix(0.5, 0.07, open);
	float weave = 0.97 + 0.06 * hash(floor(p / 2.0));
	vec3 color = cloth * shade * weave;
	// Más oscuro hacia Yole, como si le hiciera sombra.
	color *= mix(0.5, 1.0, smoothstep(0.0, 0.34, u));
	color *= 1.0 + 0.22 * (1.0 - v);

	float along = (abs(edge - p.x - inside) < 0.5) ? p.y : p.x;
	float stitch = smoothstep(1.6, 0.6, abs(inside - 36.0)) * step(fract(along / 20.0), 0.58);
	color = mix(color, thread * 0.75, stitch);
	color = mix(trim * (0.85 + 0.3 * shade * weave), color, smoothstep(21.0, 22.5, inside));
	color = mix(color, thread, smoothstep(2.6, 1.4, abs(inside - 22.0)));
	color = mix(vec3(0.03, 0.02, 0.02), color, smoothstep(4.0, 5.5, inside));
	COLOR = vec4(color, alpha);
}
