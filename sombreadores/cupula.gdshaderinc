// Cupula de vidrio liso, de radio 1. CUSTOM0: centro del trozo y numero al azar. UV: sitio dentro del trozo.
uniform float nace = 1.0;      // 0..1: sube desde el suelo
uniform float aprieta = 0.0;   // 0..1: se calienta, de turquesa a brasa
uniform float cierra = 0.0;    // 0..1: se vuelve opaca
uniform float rompe = 0.0;     // 0..1: se deshace en trozos cuadrados
uniform float vuelo = 0.42;    // hasta donde llegan los trozos, en radios
uniform float caida = 0.30;    // lo que caen, en radios
uniform float trozo = 1.0;     // talla de los trozos mientras vuelan
uniform vec4 golpes[4];        // direccion del impacto y segundos desde entonces
uniform float fuerzas[4];
uniform vec3 vidrio : source_color = vec3(0.30, 0.80, 0.72);
uniform vec3 canto : source_color = vec3(0.80, 0.97, 0.42);
uniform vec3 ambar : source_color = vec3(1.0, 0.69, 0.14);
uniform vec3 brasa : source_color = vec3(0.93, 0.32, 0.07);
uniform vec3 tinta : source_color = vec3(0.03, 0.21, 0.22);
uniform vec3 quemado : source_color = vec3(0.27, 0.06, 0.04);

varying vec3 v_dir;            // antes de romperse
varying float v_hay;

vec3 gira(vec3 p, vec3 eje, float a) {
	return p * cos(a) + cross(eje, p) * sin(a) + eje * dot(eje, p) * (1.0 - cos(a));
}

float franja(float x, float a, float b, float w) {
	return smoothstep(a - w, a, x) * (1.0 - smoothstep(b, b + w, x));
}

void vertex() {
	v_dir = VERTEX;
	v_hay = 1.0;
	if (rompe > 0.0) {
		float azar = CUSTOM0.w;
		vec3 c = normalize(CUSTOM0.xyz);
		float sale = 1.0 - pow(max(0.0, 1.0 - rompe), 2.2);
		float queda = 1.0 - smoothstep(0.50, 1.0, rompe + (azar - 0.5) * 0.3);
		vec3 eje = normalize(vec3(azar - 0.5, fract(azar * 7.3) - 0.5, fract(azar * 13.7) - 0.45));
		float giro = rompe * (2.5 + 7.0 * azar);
		VERTEX = c * (1.0 + sale * vuelo * (0.55 + 0.75 * azar)) + gira(VERTEX - c, eje, giro) * mix(1.0, trozo, sale) * queda;
		VERTEX.y -= rompe * rompe * caida;
		NORMAL = gira(NORMAL, eje, giro);
		v_hay = step(0.02, queda);
	}
}

// cara: 1 la de delante; menos, la del fondo
vec4 pinta(vec3 n, vec3 v, vec2 uv, float cara) {
	float alto = mix(-0.22, 1.03, nace);
	if (v_hay < 0.5 || v_dir.y > alto) {
		return vec4(0.0);
	}
	float cf = abs(dot(n, v));
	float fres = pow(clamp(1.0 - cf, 0.0, 1.0), 2.4);
	float calor = clamp(aprieta * 1.3 - max(0.0, v_dir.y) * 0.3, 0.0, 1.0);   // de abajo arriba
	vec3 vivo = mix(mix(canto, ambar, smoothstep(0.0, 0.42, calor)), brasa, smoothstep(0.38, 0.95, calor));
	vec3 col = mix(vidrio, mix(ambar, brasa, smoothstep(0.45, 1.0, calor)), calor * 0.85);
	col = mix(col, vec3(0.92, 1.0, 0.97), 0.35 * fres * (1.0 - calor));
	float a = 0.18 + 0.32 * fres + 0.12 * calor + 0.42 * cierra;
	// un solo reflejo, arriba a la izquierda, como en una burbuja
	if (cara > 0.9 && rompe <= 0.0) {
		float r = length(n.xy);
		float g = atan(dot(n.xy, vec2(0.77, 0.64)), dot(n.xy, vec2(-0.64, 0.77)));
		float wr = fwidth(r) + 0.0005;
		float wg = fwidth(g) + 0.0005;
		float brillo = franja(r, 0.70, 0.79, wr) * (franja(g, -0.55, 0.30, wg) + franja(g, 0.42, 0.55, wg)) * (1.0 - calor * 0.7);
		col = mix(col, vec3(0.96, 1.0, 0.99), brillo * 0.80);
		a = max(a, brillo * 0.62);
	}
	// filo de color y tinta en la silueta
	float aro = 1.0 - smoothstep(0.27, 0.36, cf);
	col = mix(col, vivo, aro * 0.85);
	a = max(a, aro * 0.66);
	float silueta = 1.0 - smoothstep(0.10, 0.17, cf);
	col = mix(col, mix(tinta, quemado, calor), silueta);
	a = max(a, silueta * 0.86);
	// al subir, el borde va encendido
	float filo = (1.0 - smoothstep(0.0, 0.09, alto - v_dir.y)) * step(nace, 0.999);
	col = mix(col, vec3(1.0, 0.96, 0.55), filo);
	a = max(a, filo * 0.92);
	if (rompe > 0.0) {
		float e = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
		float raya = 1.0 - smoothstep(0.055, 0.080, e);
		col = mix(col, mix(tinta, quemado, calor), raya);
		a = max(max(a, 0.40), raya * 0.90);
	}
	// impactos: fogonazo y una onda oscura que recorre la cupula
	float onda = 0.0;
	float foco = 0.0;
	for (int i = 0; i < 4; i++) {
		float t = golpes[i].w;
		if (t < 0.8) {
			float d = distance(normalize(v_dir), golpes[i].xyz);
			float q = (d - t * 2.9) / 0.13;
			onda += exp(-q * q) * (1.0 - t / 0.8) * fuerzas[i];
			foco += exp(-d * d / 0.055) * exp(-t * 5.0) * fuerzas[i] * 1.4;
		}
	}
	onda = clamp(onda, 0.0, 1.0);
	foco = clamp(foco, 0.0, 1.0);
	col = mix(col, vec3(0.03, 0.46, 0.44), onda * 0.80 * (1.0 - calor));
	a = max(a, onda * 0.70);
	col = mix(col, vec3(1.0, 0.88, 0.22), foco);
	a = clamp(max(a, foco * 0.95), 0.0, 0.97);
	// los golpes en la cara del fondo se ven igual de fuertes que los de delante
	return vec4(col, a * max(cara, max(foco, onda * 0.8)));
}
