// Piedra y madera talladas de la prueba cómic: cada cara es un tono plano, con el filo gastado
// más claro. La malla la arma ComicMeshes: UV.x = distancia al filo en metros, COLOR.r = tono de
// la cara, COLOR.g = altura (0 abajo, 1 arriba).
shader_type spatial;
render_mode specular_disabled;
// 2 = "esto tapa": los avisos de ataque y las siluetas se dibujan encima (ver comic_ghost).
stencil_mode write, 2;

#include "res://assets/shaders/comic/comic_rock_body.gdshaderinc"
