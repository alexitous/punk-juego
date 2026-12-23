shader_type spatial;
// La misma pieza, que se puede ver a traves: las que caen encima de alguien y pueden tapar al que mira. Aparte, porque descartar puntos cuesta.
render_mode unshaded, shadows_disabled;
#define CLAREA
#include "res://sombreadores/gambito_pieza.gdshaderinc"
