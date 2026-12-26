shader_type spatial;
// Lo que las frutas de los moldes dibujan en el suelo. Uno para todas. La malla mide 1 x 1 y su escala son los metros.
// tipo 0: charco. Cada copia va dos veces, primero la tinta (capa 0) y luego el liquido (capa 1): asi los que se tocan se funden en una sola mancha.
// 1: marca de algo que cae, que se va llenando. 2: carril por el que va a pasar algo, con sus flechas. 3: sombra. 4: grietas. 5: hoyo con su aro.
// INSTANCE_CUSTOM: abre, seca, semilla y capa. Suelta, en uniformes
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform int tipo = 1;
uniform float abre = 0.0;
uniform float seca = 0.0;
uniform float semilla = 0.0;
uniform float capa = 0.0;
uniform float avance = 0.0;          // 0..1
uniform vec2 lado = vec2(2.0, 2.0);  // metros que mide
uniform vec3 color : source_color = vec3(0.72, 0.86, 0.44);
uniform vec3 oscuro : source_color = vec3(0.50, 0.68, 0.26);
uniform vec3 claro : source_color = vec3(0.92, 0.98, 0.74);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);

varying flat vec4 v_que;
varying vec2 v_mundo;

void vertex() {
	v_que = vec4(abre, seca, semilla, capa) + INSTANCE_CUSTOM;
	v_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float azar(float x) {
	return fract(sin(x * 12.9898) * 43758.5453);
}

float borde_de(float a, float s) {       // orilla de un charco: lobulos gordos y suaves
	return 0.86 + 0.075 * sin(a * 3.0 + s * 17.0) + 0.05 * sin(a * 5.0 - s * 31.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float w = fwidth(r) + 0.001;
	vec3 c = color;
	float alfa = 0.0;
	if (tipo == 0) {
		float metros = lado.x * 0.5;
		float d = r - borde_de(a, v_que.z) * clamp(v_que.x, 0.0, 1.0) * (1.0 - 0.85 * v_que.y);
		if (v_que.w < 0.5) {
			c = tinta;
			alfa = 1.0 - smoothstep(0.0, w, d - 0.045 / max(metros, 0.3));
		} else {
			alfa = 1.0 - smoothstep(-w, 0.0, d);
			// hondo por dentro, y reflejos largos que salen del sitio: no se cortan de un charco a otro
			float o = sin(v_mundo.x * 2.3 + sin(v_mundo.y * 1.9) * 1.4) * sin(v_mundo.y * 2.7 + 0.8);
			float wo = fwidth(o) + 0.01;
			c = mix(color, oscuro, smoothstep(0.42 - wo, 0.42 + wo, o));
			c = mix(c, claro, smoothstep(0.62 - wo, 0.62 + wo, sin(v_mundo.x * 1.7 - v_mundo.y * 3.1 + 2.0 * sin(v_mundo.y * 0.9)) * 0.5 + 0.5 * sin(v_mundo.y * 5.3 + v_mundo.x)));
		}
	} else if (tipo == 1) {
		float m = 2.0 / lado.x;             // un metro
		float cinta = 1.0 - smoothstep(0.055 * m, 0.055 * m + w, abs(r - 0.93));
		float raya = 1.0 - smoothstep(0.10 * m, 0.10 * m + w, abs(r - 0.93));
		float lleno = 1.0 - smoothstep(0.93 * avance - w, 0.93 * avance, r);
		// cuatro muescas hacia dentro
		float cruz = min(abs(p.x), abs(p.y));
		float muesca = (1.0 - smoothstep(0.05 * m, 0.05 * m + w, cruz)) * step(0.70, r) * step(r, 0.93);
		float solido = max(raya, muesca);
		c = mix(mix(color, oscuro, lleno), mix(tinta, claro, cinta), solido);
		alfa = max(solido * 0.96, (1.0 - smoothstep(0.93 - w, 0.93, r)) * mix(0.18, 0.50, lleno));
		alfa *= 1.0 - v_que.y;
	} else if (tipo == 2) {
		vec2 q = p * lado * 0.5;            // metros; avanza hacia -y
		vec2 b = lado * 0.5 - abs(q);
		float fw = fwidth(q.x) + fwidth(q.y) + 0.002;
		float orilla = min(b.x, b.y);
		float dentro = smoothstep(0.0, fw, orilla);
		float filo = 1.0 - smoothstep(0.07, 0.07 + fw, orilla);
		float flecha = fract((q.y + abs(q.x) * 0.9) * 0.55 + TIME * 1.1);
		float wf = fwidth((q.y + abs(q.x) * 0.9) * 0.55) + 0.01;
		float punta = smoothstep(0.0, wf, flecha) * (1.0 - smoothstep(0.42, 0.42 + wf, flecha));
		float hecho = step(0.5 - q.y / lado.y, avance);
		c = mix(mix(color, oscuro, punta), tinta, filo);
		alfa = dentro * max(filo * 0.9, mix(0.26, 0.55, max(punta, hecho))) * (1.0 - v_que.y);
	} else if (tipo == 3) {
		c = tinta;
		alfa = 0.34 * (1.0 - smoothstep(0.90 - w, 0.96, r)) * (1.0 - v_que.y);
	} else if (tipo == 4) {
		// siete grietas en zigzag que salen del centro
		float n = 7.0;
		float g = (a / 6.2831853 + 0.5) * n + v_que.z * 3.0;
		float cual = floor(g);
		float hondo = r / max(v_que.x, 0.01);
		float x = (fract(g) - 0.5 + 0.30 * (azar(floor(hondo * 5.0) + cual * 7.0 + v_que.z) - 0.5) * smoothstep(0.1, 0.3, hondo)) * 6.2831853 / n * r;
		float ancho = 0.050 * (1.0 - hondo) + 0.004;
		float largo = 0.62 + 0.38 * azar(cual + 3.0 + v_que.z);
		float raja = (1.0 - smoothstep(ancho, ancho + w, abs(x))) * step(hondo, largo);
		float centro = 1.0 - smoothstep(0.10 * v_que.x, 0.10 * v_que.x + w, r);
		c = tinta;
		alfa = max(raja, centro) * 0.9 * (1.0 - v_que.y);
	} else {
		float m = 2.0 / lado.x;
		float R = 0.90 * v_que.x;
		float hoyo = 1.0 - smoothstep(R - 0.13 * m - w, R - 0.13 * m, r);
		float aro = (1.0 - smoothstep(R - w, R, r)) * (1.0 - hoyo);
		float todo = 1.0 - smoothstep(R + 0.04 * m, R + 0.04 * m + w, r);
		// el fondo se ve hondo: tres aros cada vez mas negros, corridos hacia abajo
		float h = length(p + vec2(0.0, 0.10)) / max(R, 0.01);
		vec3 fondo = mix(oscuro, tinta, step(h, 0.86) * 0.35 + step(h, 0.62) * 0.35 + step(h, 0.38) * 0.3);
		c = mix(tinta, color, aro);
		c = mix(c, claro, aro * step(0.62, sin(a * 1.0 + 0.9)));
		c = mix(c, fondo, hoyo);
		alfa = todo;
	}
	if (alfa < 0.004) {
		discard;
	}
	ALBEDO = c;
	ALPHA = clamp(alfa, 0.0, 1.0);
}
