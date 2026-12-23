shader_type spatial;
// El cristal grande que puede tapar al personaje: puede clarearse. Va aparte porque descartar pixeles sale caro.
render_mode unshaded, shadows_disabled;
#define CLAREA
#include "res://sombreadores/geoda_cristal.gdshaderinc"
