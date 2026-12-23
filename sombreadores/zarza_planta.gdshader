shader_type spatial;
// Planta de la fruta Zarza: tres tonos planos con la luz pegada a la camara.
render_mode unshaded, shadows_disabled;
#include "res://sombreadores/zarza.gdshaderinc"
#include "res://sombreadores/zarza_color.gdshaderinc"

void vertex() {
	v_color = nace(COLOR.rgb);
	coloca(VERTEX, NORMAL, CUSTOM0, brota(CUSTOM0.w));
}

void fragment() {
	ALBEDO = tonos(v_color, normalize(NORMAL), destello);
}
