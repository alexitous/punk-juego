shader_type spatial;
// Cupula finisima de tiempo lento: solo se nota en la silueta (linea de tinta) y en doce meridianos, uno por hora.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform vec3 color : source_color = vec3(0.62, 0.80, 0.96);
uniform vec3 linea : source_color = vec3(0.25, 0.42, 0.66);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform float forma = 1.0;     // 0..1: sube desde el suelo
uniform float rompe = 0.0;     // 0..1: se abre y se va
varying vec3 v_sitio;

void vertex() {
	v_sitio = VERTEX;
	VERTEX *= 1.0 + rompe * 0.10;
}

void fragment() {
	float alto = clamp(v_sitio.y, 0.0, 1.0);
	float cara = abs(dot(normalize(NORMAL), VIEW));
	float fuera = 1.0 - cara;
	float velo = 0.07 + 0.34 * fuera * fuera * fuera;
	// meridianos, que se pierden hacia lo alto
	float g = atan(v_sitio.x, v_sitio.z) / 6.2831853 * 12.0;
	float m = abs(fract(g + 0.5) - 0.5) / 12.0 * 6.2831853 * sqrt(max(1.0 - alto * alto, 0.0));
	float f = fwidth(m) + 1e-5;
	float raya = smoothstep(0.008 + f, 0.008, m) * (1.0 - smoothstep(0.30, 0.92, alto)) * 0.55;
	// una onda que baja muy despacio
	float onda = smoothstep(0.045, 0.0, abs(alto - fract(-TIME * 0.05))) * 0.16;
	float borde = smoothstep(0.17, 0.11, cara);
	vec3 c = mix(mix(color, linea, max(raya, onda)), tinta, borde);
	float a = max(max(velo, max(raya, onda + velo)), borde * 0.85);
	a *= step(alto, forma * 1.02) * (1.0 - rompe);
	ALBEDO = c;
	ALPHA = a;
}
