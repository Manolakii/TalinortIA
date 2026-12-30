// Piedra y madera talladas del estilo cómic: cada cara es un tono plano, con el filo gastado
// más claro. La malla la arma ComicMeshes: UV.x = distancia al filo en metros, COLOR.r = tono de
// la cara, COLOR.g = altura (0 abajo, 1 arriba).
shader_type spatial;
render_mode specular_disabled;

#include "res://assets/shaders/comic/comic_carved.gdshaderinc"
