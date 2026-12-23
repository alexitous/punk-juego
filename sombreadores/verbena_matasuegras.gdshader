shader_type spatial;
// Matasuegras: tubo de papel a rayas que se desenrolla de golpe. Lo que falta por salir va en espiral en la punta.
// UV.x: parte del largo. UV.y: parte de la vuelta. UV2.x: 0 tubo (VERTEX.xy, circulo de radio 1), 1 fleco de la punta (VERTEX en metros), 2 boquilla (sin deformar).
// COLOR.a = 0: contorno de tinta.
render_mode unshaded, shadows_disabled;

uniform float largo = 2.6;
uniform float fuera = 1.0;         // 0 enrollado, 1 estirado
uniform float ancho = 0.095;       // radio lleno de aire
uniform float vuelta = 0.052;      // metros entre vueltas de la espiral
uniform float tiembla = 0.0;
uniform float arco = 0.60;         // metros que sube a mitad de camino: asi asoma por encima de la cabeza de quien sopla y le cae en la suya al otro
uniform float grosor = 0.0036;
uniform vec3 raya_a : source_color = vec3(0.86, 0.15, 0.47);
uniform vec3 raya_b : source_color = vec3(1.0, 0.82, 0.22);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform vec3 color_sombra : source_color = vec3(0.74, 0.60, 0.78);
uniform vec3 hacia_luz = vec3(-0.42, 0.58, 0.70);
const float OJO = 0.045;

void vertex() {
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	if (UV2.x < 1.5) {
		float s0 = largo * fuera;
		float s = UV.x * largo;
		float r0 = sqrt(OJO * OJO + (largo - s0) * vuelta / PI);
		float c0 = min(s, s0) / largo;
		float alza = arco * min(1.0, fuera * 1.7);   // enrollado, delante de la cara y no encima
		vec3 p = vec3(-0.45 * alza * sin(c0 * PI), 4.0 * alza * c0 * (1.0 - c0), min(s, s0));
		vec3 t = normalize(vec3(0.0, 4.0 * alza * (1.0 - 2.0 * c0) / largo, 1.0));
		vec3 m = vec3(0.0, t.z, -t.y);
		float lleno = 1.0 - smoothstep(s0 - 0.34, s0, s) * step(fuera, 0.995);
		if (s > s0) {
			float q = s - s0;
			float r = sqrt(max(r0 * r0 - q * vuelta / PI, OJO * OJO * 0.3));
			float a = TAU * (r0 - r) / vuelta;
			p += m * (r0 - r * cos(a)) + t * (r * sin(a));
			vec3 t0 = t;
			t = t0 * cos(a) + m * sin(a);
			m = m * cos(a) - t0 * sin(a);
			lleno = 0.0;
		}
		// lleno de aire vibra, mas cuanto mas lejos de la boca
		p.y += sin(s * 5.0 - TIME * 60.0) * 0.022 * s * tiembla * lleno;
		p.x += cos(s * 4.0 - TIME * 47.0) * 0.016 * s * tiembla * lleno;
		if (UV2.x < 0.5) {
			float rx = mix(ancho * 1.35, ancho * (0.82 + 0.18 * UV.x), lleno);
			float ry = mix(0.012, ancho * (0.82 + 0.18 * UV.x), lleno);
			n = normalize(vec3(v.x / rx, 0.0, 0.0) + m * v.y / ry);
			v = p + vec3(v.x * rx, 0.0, 0.0) + m * v.y * ry;
		} else {   // el fleco solo asoma cuando esta casi estirado
			float sale = smoothstep(0.55, 0.95, fuera);
			n = normalize(vec3(n.x, 0.0, 0.0) + m * n.y + t * n.z);
			v = p + (vec3(v.x, 0.0, 0.0) + m * v.y + t * v.z) * sale;
		}
	}
	if (COLOR.a < 0.5) {
		float d = length((MODELVIEW_MATRIX * vec4(v, 1.0)).xyz);
		v += n * grosor * clamp(d / 3.6, 0.55, 2.8);
	}
	VERTEX = v;
	NORMAL = n;
}

void fragment() {
	vec3 base = COLOR.rgb;
	if (UV2.x < 0.5) {
		base = fract(UV.x * 8.0 + UV.y) < 0.5 ? raya_a : raya_b;
	}
	float d = dot(normalize(NORMAL), normalize(hacia_luz));
	vec3 c = mix(base * color_sombra, base, smoothstep(0.02, 0.08, d));
	c = mix(c, min(c * 1.12 + 0.06, vec3(1.0)), smoothstep(0.66, 0.71, d));
	if (UV2.x > 0.5 && UV2.x < 1.5) {
		c = base;   // el fleco es papel plano: sin sombra
	}
	ALBEDO = COLOR.a < 0.5 ? tinta : c;
}
