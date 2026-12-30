// Piezas talladas de varios colores en una sola malla (casas, empalizadas, puentes, huesos). La arma
// ComicBaker: COLOR.rgb = color de la pieza, COLOR.a = tono de la cara, UV.x = distancia al filo en
// metros, UV.y = altura (0 abajo, 1 arriba).
shader_type spatial;
render_mode specular_disabled;

#define PAINTED
#include "res://assets/shaders/comic/comic_carved.gdshaderinc"
