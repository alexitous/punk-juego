shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, blend_mix;
#include "res://sombreadores/cupula.gdshaderinc"

void fragment() {
	vec4 q = pinta(normalize(NORMAL), VIEW, UV, 1.0);
	if (q.a < 0.004) {
		discard;
	}
	ALBEDO = q.rgb;
	ALPHA = q.a;
}
