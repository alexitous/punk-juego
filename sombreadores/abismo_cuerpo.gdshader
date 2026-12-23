shader_type spatial;
// Bichos de la fruta Abismo (AbismoMalla): cuerpos barridos que se doblan aqui, con tres tonos planos y su contorno de tinta en la misma malla.
// CUSTOM0: parte del largo (x), 1 si es tinta (y), pieza (z), lo que aletea o se encoge (w). COLOR.a: lleva el dibujo de la piel.
render_mode unshaded, cull_back, shadows_disabled;

uniform int forma = 0;             // 0 tentaculo, 1 medusa, 2 ballena
uniform float largo = 4.4;         // metros
uniform float grosor = 0.012;      // de la tinta, a 3,6 m de la camara
uniform vec3 puntos[12];           // ballena: la curva del espinazo, del morro a la cola
uniform vec3 lados[12];            // y hacia donde mira su costado
uniform float aleteo = 0.0;        // ballena: metros que suben las puntas de las aletas
uniform float brilla = 0.0;        // 0..1: se encienden las luces
uniform float clarea = 0.0;        // 0..1: se deshace en trama, para no tapar la pantalla si la camara queda dentro
uniform vec3 tinta : source_color = vec3(0.015, 0.055, 0.075);
uniform vec3 vientre : source_color = vec3(0.66, 0.86, 0.76);
uniform vec3 luz : source_color = vec3(0.55, 0.98, 0.80);
uniform vec3 hacia_luz = vec3(-0.42, 0.58, 0.70);

varying flat float v_tinta;
varying flat float v_dibujo;
varying vec3 v_color;
varying vec2 v_sitio;
varying float v_luz;
varying float v_lejos;

// ---- tentaculo. d: lo que ha salido (x), tumbado en la base (y) y en la punta (z), y su fase (w). Tumbado: 0 de pie, 1 en el suelo, menos de 0 cogiendo impulso
float angulo(float s, vec4 d) {
	float f = d.w * 6.2831853;
	float vivo = 0.20 * sin(TIME * 2.2 + f - s * 4.0) * s;
	float de_pie = -0.34 + 0.95 * s * s + vivo + (1.9 + 0.35 * sin(TIME * 2.9 + f)) * smoothstep(0.60, 1.0, s);
	float caido = mix(0.62, 1.83, smoothstep(0.0, 0.17, s)) - 0.22 * smoothstep(0.38, 0.80, s);
	return mix(de_pie, caido, mix(d.y, d.z, s));
}

void tentaculo(inout vec3 v, inout vec3 n, float s, vec4 d) {
	vec2 c = vec2(0.0);
	float ds = s / 9.0;
	for (int i = 0; i < 9; i++) {
		float a = angulo((float(i) + 0.5) * ds, d);
		c += vec2(sin(a), cos(a)) * ds * largo;
	}
	float a = angulo(s, d);
	c.y = max(c.y, mix(0.30, 0.10, s) * smoothstep(0.05, 0.2, s));      // no se hunde en el suelo al azotarlo
	vec3 t = vec3(0.0, cos(a), sin(a));
	vec3 l = vec3(-1.0, 0.0, 0.0);
	vec3 b = cross(l, t);
	float gordo = smoothstep(0.0, 0.12, d.x);
	v = vec3(0.0, c.y, c.x) + (l * v.x + t * v.y + b * v.z) * gordo;
	v.y -= (1.0 - d.x) * largo * 1.02;
	n = l * n.x + t * n.y + b * n.z;
}

// ---- medusa. d: talla (x), encogida (y), fase (z), rota (w)
void medusa(inout vec3 v, inout vec3 n, vec4 q, vec4 d) {
	float f = d.z * 6.2831853;
	if (q.z < 0.5) {
		v.xz *= 1.0 - 0.27 * d.y * q.w + 0.9 * d.w;
		v.y = v.y * (1.0 + 0.24 * d.y - 0.7 * d.w) + 0.05 * d.y;
	} else {
		float s = q.x;
		vec2 o = vec2(sin(TIME * 3.0 - s * 4.6 + q.z * 1.9 + f), cos(TIME * 2.5 - s * 4.1 + q.z * 2.3 + f));
		v.xz *= 1.0 - 0.22 * d.y * (1.0 - s);
		v.xz += o * 0.10 * s;
		v.y *= 1.0 + 0.20 * d.y;
		v.xyz *= 1.0 - d.w;
	}
	v *= d.x;
}

// ---- ballena: el eje pasa por `puntos`
void ballena(inout vec3 v, inout vec3 n, vec4 q) {
	float s = clamp(q.x, 0.0, 0.9999) * 11.0;
	int i = int(s);
	float f = s - float(i);
	vec3 p1 = puntos[i];
	vec3 p2 = puntos[i + 1];
	vec3 p0 = i > 0 ? puntos[i - 1] : p1 * 2.0 - p2;
	vec3 p3 = i < 10 ? puntos[i + 2] : p2 * 2.0 - p1;
	vec3 m1 = (p2 - p0) * 0.5;
	vec3 m2 = (p3 - p1) * 0.5;
	float f2 = f * f;
	float f3 = f2 * f;
	vec3 c = p1 * (2.0 * f3 - 3.0 * f2 + 1.0) + m1 * (f3 - 2.0 * f2 + f) + p2 * (3.0 * f2 - 2.0 * f3) + m2 * (f3 - f2);
	vec3 t = p1 * (6.0 * f2 - 6.0 * f) + m1 * (3.0 * f2 - 4.0 * f + 1.0) + p2 * (6.0 * f - 6.0 * f2) + m2 * (3.0 * f2 - 2.0 * f);
	t = normalize(t + vec3(0.0, 1e-5, 0.0));
	vec3 l = mix(lados[i], lados[i + 1], f);
	l = normalize(l - t * dot(l, t) + vec3(1e-6, 0.0, 0.0));
	vec3 b = cross(l, t);
	v.z += aleteo * abs(q.w) * abs(q.w);
	v = c + l * v.x + t * v.y + b * v.z;
	n = l * n.x + t * n.y + b * n.z;
}

void vertex() {
	v_tinta = CUSTOM0.y;
	v_dibujo = COLOR.a;
	v_color = COLOR.rgb;
	v_sitio = UV;
	v_luz = 1.0;
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	if (forma == 0) {
		tentaculo(v, n, CUSTOM0.x, INSTANCE_CUSTOM);
		v_luz = 0.6 + 0.4 * sin(TIME * 3.0 + INSTANCE_CUSTOM.w * 20.0 - UV.y * 2.0);
	} else if (forma == 1) {
		medusa(v, n, CUSTOM0, INSTANCE_CUSTOM);
		v_luz = INSTANCE_CUSTOM.y;
	} else {
		ballena(v, n, CUSTOM0);
	}
	n = normalize(n);
	v_lejos = length((MODELVIEW_MATRIX * vec4(v, 1.0)).xyz);
	if (CUSTOM0.y > 0.5) {
		v += n * grosor * clamp(v_lejos / 3.6, 0.6, 5.0);
	}
	VERTEX = v;
	NORMAL = n;
}

float raya(float x, float ancho) {
	float w = fwidth(x) + 1e-4;
	return 1.0 - smoothstep(ancho - w * 0.5, ancho + w * 0.5, abs(x));
}

float punto(vec2 p, float r) {
	float d = length(p);
	float w = fwidth(d) + 1e-4;
	return 1.0 - smoothstep(r - w * 0.5, r + w * 0.5, d);
}

void fragment() {
	// pegado a la camara se deshace en una trama
	float cerca = max(clarea, 1.0 - smoothstep(0.50, 1.30, v_lejos));
	if (cerca > 0.0 && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) < cerca) {
		discard;
	}
	if (v_tinta > 0.5) {
		ALBEDO = tinta;
	} else {
		vec3 c = v_color;
		vec3 n = normalize(NORMAL);
		float enciende = 0.0;
		if (v_dibujo > 0.5) {
			float a = abs(v_sitio.x);          // 0 en el vientre, 1 en el lomo
			float y = v_sitio.y;
			if (forma == 0) {
				float limite = 0.30 + 0.03 * sin(y * 9.0);
				c = mix(vientre * vec3(0.72, 0.80, 0.78), c, step(limite, a));
				c = mix(c, tinta, raya(a - limite, 0.018) * 0.8);
				// luces en el lomo, cada vez mas pequenas
				float r = 0.115 * (1.0 - y / largo * 0.62);
				vec2 p = vec2((1.0 - a) * 3.1416 * mix(0.40, 0.14, y / largo), (fract(y * 2.1) - 0.5) / 2.1);
				float anillo = punto(p, r);
				enciende = punto(p, r * 0.66) * step(0.35, y) * step(y, largo * 0.93);
				c = mix(c, tinta, anillo * step(0.35, y) * step(y, largo * 0.93));
			} else if (forma == 1) {
				// campana: ocho gajos y una corona de luces
				float g = v_sitio.x * 4.0;
				c = mix(c, c * 0.58, raya(fract(g) - 0.5, 0.045) * step(0.18, y));
				float filo = smoothstep(0.80, 0.82, y);
				c = mix(c, vientre, filo);
				c = mix(c, tinta, raya(y - 0.79, 0.022));
				vec2 p = vec2((fract(g + 0.5) - 0.5) * 0.62, y - 0.50);
				c = mix(c, tinta, punto(p, 0.165));
				enciende = max(punto(p, 0.115), punto(vec2(y, 0.0), 0.13));
			} else {
				float s = y / largo;
				float boca = 0.50 - 0.055 * sin(clamp(s / 0.215, 0.0, 1.0) * 3.1416) - 0.05 * smoothstep(0.12, 0.215, s);
				float limite = mix(boca, 0.40, smoothstep(0.20, 0.34, s)) - 0.17 * smoothstep(0.45, 0.95, s) + 0.018 * sin(y * 4.1) * smoothstep(0.2, 0.4, s);
				float claro = step(a, limite);
				vec3 panza = vientre;
				// pliegues de la garganta
				float hasta = 0.60 - 0.12 * a;
				float surco = abs(fract(v_sitio.x * 13.0 + 0.5) - 0.5) / 13.0;
				float w = fwidth(v_sitio.x) + 1e-4;
				float pliegue = (1.0 - smoothstep(0.0085, 0.0085 + w, surco)) * step(s, hasta) * step(a, limite - 0.045) * smoothstep(0.0, 0.02, s);
				panza = mix(panza, vec3(0.16, 0.40, 0.41), pliegue * 0.92);
				c = mix(c, panza, claro);
				float en_boca = step(s, 0.215);
				c = mix(c, tinta, raya(a - limite, mix(0.010, 0.020, en_boca)));
				// ojo
				vec2 o = vec2((a - 0.555) * 3.4, y - 2.02);
				c = mix(c, tinta, punto(o * vec2(1.25, 1.0), 0.205));
				c = mix(c, vientre * 1.1, punto(o * vec2(1.25, 1.0), 0.145));
				c = mix(c, tinta, punto(o + vec2(0.015, 0.02), 0.082));
				// luces: una hilera grande por el costado y otra pequena por el lomo
				float r1 = 0.165 * (1.0 - 0.60 * s);
				float ancho = 3.4 * (1.0 - smoothstep(0.35, 0.95, s) * 0.78);
				float hay = step(0.27, s) * step(s, 0.95);
				vec2 p1 = vec2((a - (limite + 0.13)) * ancho, (fract(y * 1.45) - 0.5) / 1.45);
				vec2 p2 = vec2((a - (limite + 0.27)) * ancho, (fract(y * 1.45 + 0.5) - 0.5) / 1.45);
				c = mix(c, tinta, max(punto(p1, r1 * 1.45), punto(p2, r1 * 0.95)) * hay);
				enciende = max(punto(p1, r1), punto(p2, r1 * 0.55)) * hay;
				// verrugas del morro
				vec2 p3 = vec2((a - 0.74) * 2.6, (fract(y * 2.6) - 0.5) / 2.6);
				c = mix(c, c * 0.55, punto(p3, 0.085) * step(s, 0.17));
			}
		}
		float d = dot(n, normalize(hacia_luz));
		vec3 t = mix(c * vec3(0.60, 0.66, 0.72), c, smoothstep(0.02, 0.07, d));
		t = mix(t, c * 1.18 + vec3(0.02, 0.075, 0.07), smoothstep(0.62, 0.66, d));
		// un reflejo mojado
		float nh = dot(n, normalize(normalize(hacia_luz) + VIEW));
		t = mix(t, luz, smoothstep(0.972, 0.980, nh) * 0.55 * step(0.5, v_dibujo));
		ALBEDO = mix(t, mix(luz * 0.80, vec3(0.86, 1.0, 0.92), clamp(v_luz * 0.5 + brilla, 0.0, 1.0)), enciende);
	}
}
