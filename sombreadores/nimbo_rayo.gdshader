shader_type spatial;
// Rayo de dibujo: zigzag plano y grueso con borde de tinta, dos ramas y una estrella donde da. Cambia de forma tres veces y se apaga.
// Todo se calcula aqui. MODEL_MATRIX: [0] del principio al final, [1] ancho, fuerza y estrella, [3] principio.
// INSTANCE_CUSTOM: cuando nace, cuanto dura y semilla. UV: nudo y lado. UV2: capa (tinta, cuerpo, luz) y tira (tronco, ramas, estrella).
render_mode unshaded, cull_disabled, shadows_disabled, world_vertex_coords;
#include "res://sombreadores/nimbo_cinta.gdshaderinc"

const float NUDOS = 9.0;
const float PUNTAS = 16.0;

uniform float reloj = 0.0;
uniform vec3 amarillo : source_color = vec3(1.0, 0.80, 0.16);
uniform vec3 claro : source_color = vec3(1.0, 0.95, 0.60);
uniform vec3 cobalto : source_color = vec3(0.16, 0.34, 0.86);

varying float v_capa;
varying float v_fuerte;

// Quiebro k de n: los trazos largos avanzan y los cortos cruzan de lado
vec3 nudo(float k, float n, vec3 a, vec3 ab, vec3 lado, float sem, float vaiven) {
	k = clamp(k, 0.0, n);
	float suelto = step(0.5, k) * step(k, n - 0.5);      // los extremos no se mueven
	float s = mod(k, 2.0) < 0.5 ? 1.0 : -1.0;
	float u = (k + s * suelto * (0.20 + 0.16 * azar(sem + k * 7.7))) / n;
	return a + ab * u + lado * s * suelto * vaiven * (0.55 + 0.75 * azar(sem + k * 3.1));
}

void vertex() {
	float capa = UV2.x;
	float tira = UV2.y;
	vec3 a = MODEL_MATRIX[3].xyz;
	vec3 ab = MODEL_MATRIX[0].xyz;
	float ancho = MODEL_MATRIX[1].x;
	float t = reloj - INSTANCE_CUSTOM.x;
	float u = t / max(INSTANCE_CUSTOM.y, 0.001);
	float viva = step(-0.0001, t) * step(u, 1.0);
	float largo = max(length(ab), 1e-5);
	vec3 eje = ab / largo;
	vec3 ojo = CAMERA_POSITION_WORLD - a - ab * 0.5;
	vec3 lado = normalize(cross(eje, ojo) + vec3(1e-6));
	float escorzo = abs(dot(eje, normalize(ojo)));       // 1: se aleja recto de la camara, detras del personaje
	float forma = floor(clamp(u, 0.0, 0.999) * 3.0);
	float sem = INSTANCE_CUSTOM.z * 91.0 + forma * 13.7;
	float n = clamp(floor(largo * mix(1.0, 0.42, smoothstep(0.7, 1.0, escorzo)) / max(0.62, ancho * 1.9) + 0.5), 3.0, NUDOS);
	float vaiven = min(ancho * mix(1.4, 2.2, smoothstep(0.75, 1.0, escorzo)), largo * 0.13);
	float vivo = (1.0 + 0.5 * exp(-t * 45.0)) * (forma > 0.5 && forma < 1.5 ? 0.74 : 1.0) * (1.0 - smoothstep(0.66, 1.0, u));
	float llega = clamp(t / 0.034, 0.0, 1.0);             // sale de la mano y llega en dos fotogramas
	float cabe = min(1.0, largo * 20.0);                 // en la muestra diminuta la tinta tampoco se ve
	vec3 p;
	if (tira > 2.5) {
		// estrella del impacto, de cara a la camara y por delante del cuerpo
		vec3 b = a + ab;
		float lejos = distance(CAMERA_POSITION_WORLD, b);
		float i = mod(UV.x, PUNTAS);
		float ang = i / PUNTAS * TAU + azar(sem) * TAU;
		float punta = (mod(i, 2.0) < 0.5 ? 0.42 : 1.0) * (0.72 + 0.56 * azar(sem + i * 5.3));
		float r = MODEL_MATRIX[1].z * punta * (1.0 - 0.75 * smoothstep(0.45, 1.0, u)) * step(0.999, llega);
		r = capa < 0.5 ? r + grueso_tinta(lejos) * 2.0 * cabe * step(0.001, r) : r * (capa < 1.5 ? 1.0 : 0.55);
		p = b + (INV_VIEW_MATRIX[0].xyz * cos(ang) + INV_VIEW_MATRIX[1].xyz * sin(ang)) * r * UV.y;
		vec3 vista = normalize(CAMERA_POSITION_WORLD - p);
		p += vista * (MODEL_MATRIX[1].z * 0.9 + delante(capa, lejos, ancho));
	} else {
		vec3 q0;
		vec3 q1;
		vec3 q2;
		float k;
		float fin;
		float perfil;
		if (tira < 0.5) {
			k = min(UV.x, n);
			fin = n;
			q0 = nudo(k - 1.0, n, a, ab * llega, lado, sem, vaiven);
			q1 = nudo(k, n, a, ab * llega, lado, sem, vaiven);
			q2 = nudo(k + 1.0, n, a, ab * llega, lado, sem, vaiven);
			perfil = mix(0.62, 1.0, smoothstep(0.0, 0.25, k / n)) * (1.0 - 0.72 * smoothstep(0.72, 1.0, k / n));
		} else {
			// rama: sale hacia fuera desde un quiebro
			float kb = tira < 1.5 ? 1.0 + floor(n * 0.22) : 1.0 + floor(n * 0.55);
			float s = mod(kb, 2.0) < 0.5 ? 1.0 : -1.0;
			vec3 base = nudo(kb, n, a, ab * llega, lado, sem, vaiven);
			vec3 dir = normalize(eje * 0.80 + lado * s * (0.45 + 0.35 * azar(sem + kb)));
			vec3 perp = lado * 0.80 - eje * s * 0.60;
			float l = clamp(largo * 0.19, ancho * 1.6, ancho * 6.0) * (0.65 + 0.7 * azar(sem + tira * 9.1)) * step(kb, n - 1.5);
			k = min(UV.x, 2.0);
			fin = 2.0;
			q0 = base + dir * l * (k - 1.0) * 0.5 - perp * s * l * 0.16 * (k > 1.5 ? 1.0 : 0.0);
			q1 = base + dir * l * k * 0.5 - perp * s * l * 0.16 * (k > 0.5 && k < 1.5 ? 1.0 : 0.0);
			q2 = base + dir * l * (k + 1.0) * 0.5 - perp * s * l * 0.16 * (k < 0.5 ? 1.0 : 0.0);
			perfil = 0.60 * (1.0 - 0.42 * k) * step(0.001, l);
		}
		float lejos = distance(CAMERA_POSITION_WORLD, q1);
		vec3 vista = (CAMERA_POSITION_WORLD - q1) / max(lejos, 1e-4);
		vec3 d1 = k > 0.5 ? normalize(q1 - q0 + eje * 1e-5) : normalize(q2 - q1 + eje * 1e-5);
		vec3 d2 = k < fin - 0.5 ? normalize(q2 - q1 + eje * 1e-5) : d1;
		float w = ancho * 0.5 * perfil * vivo;
		float g = grueso_tinta(lejos) * cabe * step(0.001, vivo) * step(1e-6, perfil);
		w = capa < 0.5 ? w + g : (capa < 1.5 ? w : w * 0.42);
		p = q1 + costado(d1, d2, vista) * UV.y * w;
		p += capa < 0.5 ? (k < 0.5 ? -d1 : (k > fin - 0.5 ? d1 : vec3(0.0))) * g : vec3(0.0);
		p += vista * delante(capa, lejos, ancho);
	}
	VERTEX = viva > 0.5 ? p : a;
	v_capa = capa;
	v_fuerte = MODEL_MATRIX[1].y;
}

void fragment() {
	vec3 cuerpo = mix(amarillo, cobalto, step(0.5, v_fuerte));
	vec3 luz = mix(claro, amarillo, step(0.5, v_fuerte));
	ALBEDO = v_capa < 0.5 ? tinta : (v_capa < 1.5 ? cuerpo : luz);
}
