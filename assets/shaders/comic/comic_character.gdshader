// Personajes y enemigos del estilo cómic: toon suave de dos escalones, con la sombra teñida de
// azul en vez de oscurecida. No usa la luz ambiente de la escena, así se ven igual de vivos en
// cualquier fondo.
shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform vec3 shade_tint : source_color = vec3(0.5, 0.58, 0.82);
uniform float softness : hint_range(0.01, 0.5) = 0.07;
uniform float brightness = 1.0;
uniform float saturation = 1.0;
// Cuánto tiene de metal el material original. En el juego el metal se ve oscuro y azulado porque
// refleja el cielo; acá no hay reflejos, así que se tiñe.
uniform float metal : hint_range(0.0, 1.0) = 0.0;
uniform vec3 metal_tint : source_color = vec3(0.6, 0.64, 0.74);
uniform float rim = 0.7;
// Cuánta luz hay en la sala: 1 de día, menos de noche. Baja el relleno y la luz de borde.
uniform float light_level : hint_range(0.0, 1.0) = 1.0;
// Luz de borde: recorta la figura contra el piso, sobre todo de la mitad para arriba. No depende
// del sol, así también se ve adentro de una sombra.
uniform vec3 rim_color : source_color = vec3(1.0, 0.95, 0.84);
// Brillo propio del material original (destello al recibir daño, luces de las armas). Lo copia el
// script, con su color y su textura.
uniform vec3 glow = vec3(0.0);
uniform sampler2D glow_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;

// Destello de golpe, de 0 a 1. Aclara sin borrar: se siguen viendo la forma, la sombra y el contorno.
uniform float flash : hint_range(0.0, 1.0) = 0.0;
// Lo más oscuro que puede quedar un color de base, y la luz mínima del lado de la sombra.
uniform float darkest : hint_range(0.0, 0.3) = 0.06;
uniform float shade_floor : hint_range(0.0, 0.1) = 0.036;

// 1 si el modelo trae colores pintados por vértice (los pliegues del Maestro).
uniform float painted : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 color = texture(albedo_tex, UV).rgb * albedo_color.rgb * mix(vec3(1.0), COLOR.rgb, painted);
	color *= mix(vec3(1.0), metal_tint, metal);
	float gray = dot(color, vec3(0.2126, 0.7152, 0.0722));
	// Lo que ya es intenso casi no se satura más: la piel de la Furia de Tali terminaba en el mismo
	// naranja que los avisos de ataque.
	float peak = max(max(color.r, color.g), max(color.b, 0.001));
	float intensity = 1.0 - min(min(color.r, color.g), color.b) / peak;
	float boost = saturation > 1.0 ? mix(saturation, 0.8, smoothstep(0.65, 0.9, intensity)) : saturation;
	color = clamp(mix(vec3(gray), color, boost), 0.0, 1.0);
	// Aclara los tonos oscuros y medios sin quemar los claros. Se calcula sobre el canal más alto y
	// se aplica igual a los tres, para no correr el color (si no, lo rojizo se va a naranja).
	float top = max(max(color.r, color.g), max(color.b, 0.001));
	color *= (1.0 - pow(1.0 - top, brightness)) / top;
	// Lo que está por debajo del mínimo sube hasta ahí sin perder su color: el marrón oscuro queda
	// marrón, y el negro, que no tiene color, un gris azulado.
	float level = dot(color, vec3(0.2126, 0.7152, 0.0722));
	float missing = max(darkest - level, 0.0);
	color += missing * mix(vec3(0.93, 1.0, 1.2), color / max(level, 0.001), smoothstep(0.0, 0.02, level) * 0.75);
	ALBEDO = mix(color, vec3(1.0), flash * 0.5);
	ROUGHNESS = 1.0;
	// Relleno parejo: es lo que se ve en el lado de la sombra.
	float grazing = smoothstep(0.5, 0.66, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
	float upper = smoothstep(-0.25, 0.35, NORMAL.y);
	vec3 fill = ALBEDO * shade_tint * 0.55;
	// Si queda por debajo del mínimo, sube con el color del personaje y no con el azul de la sombra:
	// si no, todos los enemigos se ven violáceos, y ese color está reservado.
	const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);
	fill += ALBEDO / max(dot(ALBEDO, LUMA), 0.001) * vec3(0.92, 1.0, 1.12) * max(shade_floor - dot(fill, LUMA), 0.0);
	EMISSION = (fill + rim_color * grazing * upper * rim) * light_level + glow * texture(glow_tex, UV).rgb;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = 0.62 * smoothstep(0.2, 0.2 + softness, ndl) + 0.38 * smoothstep(0.62, 0.62 + softness, ndl);
	// Adentro de una sombra igual llega un poco de sol: se sigue viendo la forma.
	float lit = LIGHT_IS_DIRECTIONAL ? mix(0.3, 1.0, smoothstep(0.25, 0.75, ATTENUATION)) : ATTENUATION;
	DIFFUSE_LIGHT += band * lit * LIGHT_COLOR / PI;
}
