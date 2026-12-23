shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, blend_mix;
#include "res://sombreadores/muro.gdshaderinc"

void fragment() {
	if (v_hay < 0.01) {
		discard;
	}
	vec4 q = pinta(normalize(NORMAL), VIEW, UV, UV2, 0.42);
	ALBEDO = q.rgb;
	// se aclara cuando la camara lo atraviesa
	ALPHA = q.a * v_hay * smoothstep(0.30, 1.30, length(VERTEX));
}
