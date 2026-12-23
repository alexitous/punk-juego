shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, blend_mix;
#include "res://sombreadores/barrera.gdshaderinc"

void fragment() {
	if (v_hay < 0.01) {
		discard;
	}
	vec4 q = pinta(normalize(NORMAL), VIEW, UV.x, UV.y, 1.0);
	ALBEDO = q.rgb;
	ALPHA = q.a * v_hay;
}
