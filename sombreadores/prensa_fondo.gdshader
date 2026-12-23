shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, blend_mix;
#include "res://sombreadores/prensa.gdshaderinc"

void fragment() {
	if (v_hay < 0.01) {
		discard;
	}
	// al calentarse, el fondo tambien se cierra
	vec4 q = pinta(normalize(NORMAL), VIEW, UV.x, UV.y, 0.42 + 0.35 * cierra);
	ALBEDO = q.rgb;
	ALPHA = q.a;
}
