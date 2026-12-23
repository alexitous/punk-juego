shader_type spatial;
// Tallo flexible de la fruta Zarza: el mismo dibujo que zarza_planta, doblado por una curva que cambia en cada fotograma.
render_mode unshaded, shadows_disabled;
#define FLEXIBLE
#include "res://sombreadores/zarza.gdshaderinc"
#include "res://sombreadores/zarza_color.gdshaderinc"

void vertex() {
	v_color = nace(COLOR.rgb);
	coloca(VERTEX, NORMAL, CUSTOM0, brota(CUSTOM0.w));
}

void fragment() {
	ALBEDO = tonos(v_color, normalize(NORMAL), destello);
}
