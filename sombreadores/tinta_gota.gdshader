shader_type spatial;
// Gotas y bultos de tinta: tiemblan un poco y llevan un reflejo de borde duro. Sirve para MultiMesh.
render_mode unshaded, shadows_disabled;
#include "res://sombreadores/tinta_liquida.gdshaderinc"

uniform float tiembla = 0.05;    // parte del tamano

void vertex() {
	float o = TIME * 9.0 + float(INSTANCE_ID) * 1.7;
	VERTEX *= 1.0 + tiembla * (sin(VERTEX.y * 5.0 + o) + sin(VERTEX.x * 4.0 - o * 0.8));
}

void fragment() {
	ALBEDO = mojada(normalize(NORMAL), VIEW, 0.0);
}
