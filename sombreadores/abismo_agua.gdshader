shader_type spatial;
// Esfera de agua de la fruta Abismo: la gota y la prision de Presion, y la burbuja. Silueta de tinta, un filo de luz y corrientes por dentro.
render_mode unshaded, shadows_disabled, depth_draw_never, cull_back, blend_mix;

uniform vec3 agua : source_color = vec3(0.035, 0.22, 0.27);
uniform vec3 filo : source_color = vec3(0.55, 0.98, 0.80);
uniform vec3 tinta : source_color = vec3(0.015, 0.055, 0.075);
uniform float espesa = 0.62;       // lo que tapa en el centro
uniform float corrientes = 1.0;    // 0: sin ellas
uniform float tiembla = 0.04;      // parte del radio que ondula la piel
uniform float deprisa = 1.0;
uniform float rompe = 0.0;         // 0..1: se agujerea y se abre
uniform float golpe = 0.0;         // 0..1: un golpe la enciende

varying vec3 v_dir;

float ruido(vec3 p) {
	return sin(p.x * 5.1 + 1.3 * sin(p.y * 3.7)) * sin(p.y * 4.7 + 1.7 * sin(p.z * 3.1)) * 0.5 + 0.5 * sin(p.z * 5.7 + 1.1 * sin(p.x * 4.3));
}

void vertex() {
	v_dir = normalize(VERTEX);
	float t = TIME * deprisa;
	float o = sin(v_dir.y * 4.2 + t * 4.3) * sin(v_dir.x * 3.6 - t * 3.1) + 0.6 * sin(v_dir.z * 6.0 + v_dir.y * 3.0 + t * 5.2);
	VERTEX *= 1.0 + tiembla * o * 0.6 + rompe * 0.12;
	NORMAL = normalize(NORMAL + tiembla * vec3(cos(v_dir.x * 3.6 - t * 3.1), cos(v_dir.y * 4.2 + t * 4.3), cos(v_dir.z * 6.0 + t * 5.2)) * 1.6);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float cf = clamp(dot(n, VIEW), 0.0, 1.0);
	float w = fwidth(cf) + 1e-4;
	vec3 c = agua;
	float a = espesa * (0.72 + 0.28 * (1.0 - cf));
	// corrientes: cintas claras y oscuras que giran
	float g = atan(v_dir.z, v_dir.x);
	float cinta = fract(v_dir.y * 2.1 + 0.30 * sin(g * 2.0 + TIME * 1.7) - TIME * 0.55 * deprisa);
	float wc = fwidth(v_dir.y * 2.1) + 0.02;
	float clara = smoothstep(0.62, 0.62 + wc, cinta) * (1.0 - smoothstep(0.80, 0.80 + wc, cinta));
	c = mix(c, mix(agua, filo, 0.42), clara * corrientes);
	a = max(a, clara * corrientes * (espesa * 0.55 + 0.30));
	// filo de luz por dentro de la silueta y tinta en el borde
	float banda = (1.0 - smoothstep(0.46 - w, 0.46, cf));
	c = mix(c, filo, banda * 0.88);
	a = max(a, banda * 0.80);
	float borde = 1.0 - smoothstep(0.27 - w, 0.27, cf);
	c = mix(c, tinta, borde);
	a = max(a, borde * 0.95);
	// un reflejo arriba a la izquierda
	vec2 r = n.xy - vec2(-0.40, 0.50);
	r = vec2(r.x * 0.78 + r.y * 0.62, -r.x * 0.62 + r.y * 0.78);
	float brillo = 1.0 - smoothstep(0.95, 1.05, length(r / vec2(0.21, 0.085)));
	vec2 r2 = n.xy - vec2(-0.60, 0.26);
	brillo = max(brillo, 1.0 - smoothstep(0.95, 1.05, length(r2 / 0.055)));
	c = mix(c, vec3(0.90, 1.0, 0.95), brillo);
	a = max(a, brillo * 0.95);
	c = mix(c, vec3(0.86, 1.0, 0.92), golpe * 0.75 * (1.0 - borde));
	a = max(a, golpe * 0.72);
	if (rompe > 0.0) {   // se abre en agujeros que crecen y deja jirones
		float h = ruido(v_dir * 2.3) * 0.42 + 0.5;
		float corte = 0.12 + rompe * 0.95;
		if (h < corte) {
			discard;
		}
		c = mix(c, tinta, 1.0 - smoothstep(0.035, 0.055, h - corte));
		c = mix(c, filo, step(0.055, h - corte) * 0.55);
		a = max(a, 0.92);
	}
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0);
}
