shader_type spatial;
// Lo que la voluntad dibuja en el suelo, todo en un cuadro de -1 a 1. modo 0: el sello de lacre, con el latido estampado; 1: la onda del Mandato;
// 2: las marcas que avisan de por donde viene un golpe; 3: el aire que empuja un punnetazo.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform float modo = 0.0;
uniform float t = 0.0;                                   // cuanto ha crecido
uniform float vivo = 1.0;                                // se apaga
uniform float azar = 0.0;
uniform float trazo = 0.050;                             // grueso del latido estampado: en el grande, fino, que en el suelo se tienen que ver los ataques de otros
uniform float denso = 0.42;                              // cuanto tapa el lacre: al cargar, casi del todo; el que se queda deja ver el suelo
uniform vec3 color : source_color = vec3(0.64, 0.13, 0.18);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform vec3 aviso : source_color = vec3(0.10, 0.42, 0.39);
uniform vec4 golpes[4];                                  // coseno y seno de por donde viene, lo cerca que esta (0..1) y si se ve

// el borde del lacre aplastado: nunca sale redondo
float onda(float a) {
	return 0.030 * sin(a * 5.0 + azar * 6.28) + 0.022 * sin(a * 9.0 - azar * 11.0) + 0.013 * sin(a * 17.0 + azar * 5.0);
}

float raya(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}

// el latido: una linea que salta
float latido(vec2 p) {
	float d = raya(p, vec2(-0.56, 0.05), vec2(-0.27, 0.05));
	d = min(d, raya(p, vec2(-0.27, 0.05), vec2(-0.15, 0.22)));
	d = min(d, raya(p, vec2(-0.15, 0.22), vec2(0.00, -0.40)));
	d = min(d, raya(p, vec2(0.00, -0.40), vec2(0.15, 0.36)));
	d = min(d, raya(p, vec2(0.15, 0.36), vec2(0.26, 0.05)));
	return min(d, raya(p, vec2(0.26, 0.05), vec2(0.56, 0.05)));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float f = max(fwidth(r), 0.0008);
	vec3 c = color;
	float alfa = 0.0;
	if (modo < 0.5) {
		float fuera = 0.90 + onda(a);
		float dentro = step(r, fuera);
		float canto = smoothstep(fuera - 0.075, fuera - 0.075 + f, r);                 // el reborde que se levanta
		float aro = smoothstep(trazo * 0.6, trazo * 0.6 - f, abs(r - 0.70));
		float marca = smoothstep(trazo, trazo - f, latido(p * 1.02));
		c = mix(color * 0.86, color * 1.28, canto);
		c = mix(c, color * 0.42, max(aro, marca));
		float linea = smoothstep(fuera + 0.026 + f, fuera + 0.026, r);
		c = mix(tinta, c, smoothstep(fuera + f, fuera, r));
		alfa = linea * mix(denso + 0.14 * canto, mix(0.62, 0.95, step(0.04, trazo)), max(max(aro, marca), 1.0 - dentro));
		alfa = max(alfa, dentro * canto * 0.85);
		alfa *= vivo;
	} else if (modo < 1.5) {
		float fuera = max(0.04, t) * (0.955 + onda(a) * 0.9);
		float grosor = 0.05 + 0.16 * (1.0 - t);
		float filo = 0.016 * clamp(t * 2.2, 0.18, 1.0);              // la tinta crece con ella: recien nacida seria un aro negro mas gordo que la propia onda
		float banda = smoothstep(fuera, fuera - f, r) * smoothstep(fuera - grosor - f, fuera - grosor, r);
		float borde = smoothstep(fuera + filo + f, fuera + filo, r) * smoothstep(fuera - grosor - filo - f, fuera - grosor - filo, r);
		// lo que va dejando detras: goterones que apuntan hacia fuera
		float rayo = smoothstep(0.55, 0.75, sin(a * 11.0 + azar * 9.0) * 0.5 + 0.5) * smoothstep(fuera - grosor * 3.4, fuera - grosor, r) * step(r, fuera - grosor);
		c = mix(tinta, mix(color * 0.9, color * 1.25, step(fuera - grosor * 0.35, r)), max(banda, rayo));
		alfa = max(borde * 0.95, rayo * 0.75) * vivo;
	} else if (modo < 2.5) {
		for (int i = 0; i < 4; i++) {
			if (golpes[i].w <= 0.01) {
				continue;
			}
			vec2 va = golpes[i].xy;
			float cerca = golpes[i].z;
			float lado = abs(dot(p, vec2(-va.y, va.x)));
			float hondo = dot(p, va);
			// una punta de flecha hacia el personaje: mas grande y mas roja cuanto menos falta
			float pone = mix(0.86, 0.72, cerca);
			float grueso = mix(0.075, 0.150, cerca);
			float ancho = mix(0.22, 0.42, cerca);
			float d = hondo - pone - lado * 0.45;
			float todo = smoothstep(-grueso - 0.03 - f, -grueso - 0.03, d) * smoothstep(0.03 + f, 0.03, d) * smoothstep(ancho + 0.03 + f, ancho + 0.03, lado);
			float trozo = smoothstep(-grueso - f, -grueso, d) * smoothstep(f, 0.0, d) * smoothstep(ancho + f, ancho, lado);
			c = mix(c, mix(tinta, mix(aviso, vec3(0.80, 0.10, 0.10), smoothstep(0.45, 0.80, cerca)), trozo), step(0.01, todo));
			alfa = max(alfa, todo * golpes[i].w * mix(0.70, 0.98, cerca));
		}
	} else {
		float z = mix(-0.85, 0.92, t);
		float x = abs(p.x);
		float d = p.y - z + p.x * p.x * 0.34;
		float grueso = 0.30 * (1.0 - x * x);
		float todo = smoothstep(-grueso - 0.03, -grueso, d) * smoothstep(0.035, 0.0, d) * step(x, 0.95);
		float trozo = smoothstep(-grueso + 0.02, -grueso + 0.05, d) * smoothstep(0.0, -0.03, d) * step(x, 0.90);
		c = mix(tinta, mix(color * 1.35, color, clamp(-d / max(grueso, 0.01), 0.0, 1.0)), trozo);
		alfa = todo * (1.0 - smoothstep(0.65, 1.0, t)) * 0.85;
	}
	if (alfa < 0.004) {
		discard;
	}
	ALBEDO = c;
	ALPHA = alfa;
}
