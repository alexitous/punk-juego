// Articulaciones de las piezas del Idolo: dobla los dedos por sus nudillos y suelta los bloques. Lo usan la piedra y la huella.
// UV: dedo (0 indice .. 3 menique, 4 pulgar, -1 fijo) y falange. CUSTOM1: x del dedo y altura de sus tres articulaciones; en el pulgar, x es el lado de la mano.

uniform vec4 dedos = vec4(0.0);     // 0 abierto, 1 cerrado: del indice al menique
uniform float pulgar = 0.0;         // 0 separado, 1 cruzado sobre los dedos
uniform float garra = 0.0;          // curva los dedos sin cerrar los nudillos: 0,5 cuenco, 1 zarpa
uniform float abre = 0.5;           // los separa en abanico
uniform float suelta = 0.0;         // 0 entera, 1 deshecha en bloques

const vec4 PULGAR_ABIERTO = vec4(-0.0479, -0.2617, -0.3556, 0.896);
const vec4 PULGAR_CERRADO = vec4(0.1718, -0.7055, -0.3294, 0.6035);

vec3 con_giro(vec4 q, vec3 v) {
	return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v);
}

vec2 en_plano(vec2 v, float a) {
	float s = sin(a);
	float c = cos(a);
	return vec2(v.x * c - v.y * s, v.x * s + v.y * c);
}

// p en la mano; n y h son direcciones y solo giran. extra: lo cerrada que viene en un MultiMesh
void dobla(inout vec3 p, inout vec3 n, inout vec3 h, vec2 hueso, vec4 juntas, float extra) {
	if (hueso.x < -0.5) {
		return;
	}
	bool es_pulgar = hueso.x > 3.5;
	float k = clamp((es_pulgar ? pulgar : dedos[int(hueso.x)]) + extra, -0.2, 1.0);
	float a1 = es_pulgar ? mix(0.20, 1.05, k) + garra * 0.25 : k * 1.42 + garra * 0.22;
	float a2 = es_pulgar ? mix(0.12, 0.50, k) + garra * 0.25 : k * 1.72 + garra * 0.62;
	float a3 = es_pulgar ? 0.0 : k * 0.95 + garra * 0.55;
	float total = 0.0;
	// de la punta a la base, como una cadena
	if (hueso.y > 2.5) {
		p.yz = en_plano(p.yz - vec2(juntas.w, 0.0), a3) + vec2(juntas.w, 0.0);
		total += a3;
	}
	if (hueso.y > 1.5) {
		p.yz = en_plano(p.yz - vec2(juntas.z, 0.0), a2) + vec2(juntas.z, 0.0);
		total += a2;
	}
	if (hueso.y > 0.5) {
		p.yz = en_plano(p.yz - vec2(juntas.y, 0.0), a1) + vec2(juntas.y, 0.0);
		total += a1;
	}
	n.yz = en_plano(n.yz, total);
	h.yz = en_plano(h.yz, total);
	if (es_pulgar) {
		float l = juntas.x;
		vec4 q = normalize(mix(PULGAR_ABIERTO, PULGAR_CERRADO, k));
		q.yz *= l;
		p = con_giro(q, p) + vec3(mix(0.36, 0.40, k) * l, mix(0.22, 0.26, k), mix(0.05, 0.16, k));
		n = con_giro(q, n);
		h = con_giro(q, h);
	} else if (hueso.y > 0.5) {
		// abanico, que se pierde al cerrar el puno
		float g = (juntas.x * 0.62 + sign(juntas.x) * 0.02) * abre * (1.0 - k);
		p.xy = en_plano(p.xy - juntas.xy, -g) + juntas.xy;
		n.xy = en_plano(n.xy, -g);
		h.xy = en_plano(h.xy, -g);
	}
}
