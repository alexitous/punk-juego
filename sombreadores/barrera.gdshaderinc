// Barrera de celdas de vidrio. UV.x: 0 centro de la celda, 1 borde. CUSTOM0: centro de la celda y numero al azar.
uniform float forma = 1.0;     // 0..1: las celdas brotan desde la mano hacia atras
uniform float rompe = 0.0;     // 0..1: se deshace en trozos
uniform vec3 frente = vec3(0.0, 0.0, 1.0);
uniform vec4 golpes[6];        // direccion del impacto y segundos desde entonces
uniform float fuerzas[6];
uniform vec3 vidrio : source_color = vec3(0.33, 0.83, 0.74);
uniform vec3 canto : source_color = vec3(0.86, 1.0, 0.52);
uniform vec3 tinta : source_color = vec3(0.03, 0.25, 0.25);

varying float v_luz;
varying float v_onda;
varying float v_hay;
varying vec3 v_dir;

// pow() con base negativa no esta definido: en algunos moviles sale basura
float cuadrado(float x) {
	return x * x;
}

void vertex() {
	vec3 c = normalize(CUSTOM0.xyz);
	float azar = CUSTOM0.w;
	float lejos = acos(clamp(dot(c, normalize(frente + vec3(0.0, 0.35, 0.0))), -1.0, 1.0)) / PI;
	float t = clamp((forma * 1.45 - lejos - azar * 0.12) / 0.30, 0.0, 1.0);
	float talla = 1.0 - pow(1.0 - t, 3.0) + 0.22 * sin(t * PI);
	float roto = clamp((rompe * 1.5 - azar * 0.5) / 1.0, 0.0, 1.0);
	talla *= 1.0 - roto;
	float luz = 0.0;
	float aro = 0.0;
	float hunde = 0.0;
	for (int i = 0; i < 6; i++) {
		float s = golpes[i].w;
		if (s < 0.8) {
			float ang = acos(clamp(dot(c, golpes[i].xyz), -1.0, 1.0));
			float onda = exp(-cuadrado((ang - s * 3.2) / 0.20)) * (1.0 - s / 0.8);
			float foco = exp(-cuadrado(ang / 0.30)) * exp(-s * 4.5);
			luz += foco * 1.5 * fuerzas[i];
			aro += onda * fuerzas[i];
			hunde += (onda * 0.035 + foco * 0.06) * fuerzas[i];
		}
	}
	v_luz = luz + (1.0 - smoothstep(0.55, 1.0, t)) * 0.9;
	v_onda = aro;
	v_hay = step(0.001, t) * (1.0 - roto * roto);
	v_dir = c;
	VERTEX = c * (1.0 - hunde + roto * 0.42) + (VERTEX - c) * talla * 0.985;
	VERTEX.y -= roto * roto * 0.25;
}

vec4 pinta(vec3 n, vec3 v, float borde_uv, float azar, float cara) {
	float canto_f = abs(dot(n, v));
	float fres = pow(max(0.0, 1.0 - canto_f), 2.4);
	float w = fwidth(borde_uv);
	float borde = smoothstep(0.885 - w, 0.885 + w, borde_uv);
	vec3 col = mix(vidrio, vec3(0.92, 1.0, 0.97), 0.35 * fres);
	float a = 0.13 + 0.30 * fres + (azar - 0.5) * 0.05;
	// reflejo de cristal: dos franjas inclinadas que se deslizan despacio
	float f = fract(dot(v_dir, vec3(0.52, 0.50, 0.42)) * 1.15 + dot(v, vec3(0.30, 0.45, 0.0)) - TIME * 0.05);
	float brillo = step(0.80, f) * step(f, 0.88) + step(0.905, f) * step(f, 0.925);
	col = mix(col, vec3(1.0), brillo * 0.75);
	a = max(a, brillo * 0.42);
	col = mix(col, canto, borde);
	a = mix(a, 0.66 + 0.25 * fres, borde);
	// contorno de tinta en la silueta
	float silueta = smoothstep(0.16, 0.10, canto_f);
	col = mix(col, tinta, silueta);
	a = max(a, silueta * 0.80);
	// impacto: las celdas tocadas se encienden y una onda recorre el domo (sobre fondo claro, lo oscuro es lo que destaca)
	float onda = clamp(v_onda, 0.0, 1.0);
	col = mix(col, vec3(0.05, 0.62, 0.56), onda * 0.70);
	a = max(a, onda * 0.62);
	float luz = clamp(v_luz, 0.0, 1.0);
	col = mix(col, mix(vec3(1.0, 0.90, 0.25), vec3(1.0, 1.0, 0.86), borde), luz);
	a = clamp(max(a, luz * 0.92), 0.0, 0.95);
	// los golpes en la cara del fondo se ven igual de fuertes que los de delante
	return vec4(col, a * max(cara, max(luz, onda * 0.8)));
}
