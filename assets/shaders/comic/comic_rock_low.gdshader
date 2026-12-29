// La misma piedra tallada que comic_rock, para lo que no tapa a nadie: la pared del fondo y las
// piedritas. No marca el stencil, así no se dibujan siluetas ni avisos encima.
shader_type spatial;
render_mode specular_disabled;

#include "res://assets/shaders/comic/comic_rock_body.gdshaderinc"
