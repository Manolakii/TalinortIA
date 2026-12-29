// Contorno de la prueba cómic: marca la silueta y no los detalles de adentro. Es el mismo casco
// invertido del juego, pero corrido hacia atrás: lo que tiene cuerpo adelante queda tapado. Así
// puede ser más grueso sin ensuciar los modelos con muchas piezas (Pipo, Champaka).
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// 1 = personaje a la vista (ver comic_ghost).
stencil_mode write, 1;

#include "res://assets/shaders/comic/comic_outline_body.gdshaderinc"
