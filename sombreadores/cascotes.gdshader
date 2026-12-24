shader_type spatial;
// Cascotes: el mismo bloque de ocho picos deformado de mil maneras, con su contorno. Los mueve el sombreador con una formula cerrada: vuelo, dos botes y quieto.
// La matriz de cada uno no es una matriz: columna 0, velocidad de salida; columna 1, talla, cuando nace y cuanto dura; columna 2, azar; columna 3, de donde sale.
// COLOR: el suyo. INSTANCE_CUSTOM: cuatro numeros al azar. UV.y: 1 en la copia del reves, que hinchada hace de contorno.
render_mode unshaded, cull_back, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform float reloj = 0.0;
uniform float peso = 14.0;             // metros por segundo cada segundo, como Cascotes.PESO
uniform vec3 aire_calle = vec3(0.74, 0.88, 0.97);
uniform vec3 aire_bosque = vec3(0.90, 0.98, 0.88);
const vec3 AL_SOL = vec3(-0.3263, 0.8480, 0.4176);

varying vec3 v_sitio;
varying vec3 v_color;
varying vec2 v_que;      // contorno, niebla

mat3 gira(vec3 e, float a) {
	float c = cos(a);
	float s = sin(a);
	float t = 1.0 - c;
	return mat3(vec3(t * e.x * e.x + c, t * e.x * e.y + s * e.z, t * e.x * e.z - s * e.y), vec3(t * e.x * e.y - s * e.z, t * e.y * e.y + c, t * e.y * e.z + s * e.x), vec3(t * e.x * e.z + s * e.y, t * e.y * e.z - s * e.x, t * e.z * e.z + c));
}

void vertex() {
	vec3 v = MODEL_MATRIX[0].xyz;
	vec3 que = MODEL_MATRIX[1].xyz;
	vec3 de = MODEL_MATRIX[3].xyz;
	vec4 azar = INSTANCE_CUSTOM;
	float t = reloj - que.y;
	float talla = que.x * smoothstep(0.0, 0.05, t + 0.02) * (1.0 - smoothstep(que.z - 1.6 - azar.x, que.z - 0.2, t));
	// la forma: un ladrillo o un trozo de losa, con los picos corridos y alguno roto
	vec3 p = VERTEX;
	vec3 pico = fract(sin(vec3(dot(p, vec3(12.9898, 78.233, 37.719)), dot(p, vec3(39.346, 11.135, 83.155)), dot(p, vec3(73.156, 52.235, 9.151))) + azar.y * 91.0) * 437.585);
	p *= 1.0 - 0.30 * pico;
	p *= pico.x * pico.y > 0.42 ? 0.62 : 1.0;
	p *= vec3(1.0, 0.42 + 0.30 * azar.w, 0.58 + 0.34 * azar.z);
	// vuelo, bote, bote y quieto
	float suelo = que.x * (0.30 + 0.20 * azar.w);
	float alto = max(de.y - suelo, 0.0);
	float choca = sqrt(max(v.y * v.y + 2.0 * peso * alto, 0.0));
	float t0 = (v.y + choca) / peso;
	float v1 = choca * 0.34;
	float t1 = 2.0 * v1 / peso;
	float v2 = v1 * 0.36;
	float t2 = 2.0 * v2 / peso;
	float a = min(t, t0);
	float b = clamp(t - t0, 0.0, t1);
	float c = clamp(t - t0 - t1, 0.0, t2);
	float y = t < t0 ? alto + v.y * a - 0.5 * peso * a * a : (t < t0 + t1 ? v1 * b - 0.5 * peso * b * b : v2 * c - 0.5 * peso * c * c);
	vec3 centro = vec3(de.x, suelo + max(y, 0.0), de.z);
	centro.xz += v.xz * (a + 0.55 * b + 0.30 * c);
	// da vueltas enteras, y acaba tumbado
	float anda = clamp((a + 0.6 * b + 0.35 * c) / (t0 + 0.6 * t1 + 0.35 * t2), 0.0, 1.0);
	vec3 eje = normalize(vec3(azar.x - 0.5, 0.0, azar.w - 0.5) + vec3(1e-3, 0.0, 0.0));
	mat3 m = gira(eje, 6.28318 * floor(1.0 + (t0 + t1) * (1.6 + 1.6 * azar.y)) * (1.0 - anda)) * gira(vec3(0.0, 1.0, 0.0), azar.z * 6.28318);
	float lejos = distance(centro, CAMERA_POSITION_WORLD);
	float gordo = UV.y * min(0.0056 * clamp(lejos / 3.6, 0.7, 4.0), talla * 0.16) * step(0.001, talla);
	vec3 sitio = centro + m * (p * talla + NORMAL * gordo);
	v_sitio = sitio;
	VERTEX = (VIEW_MATRIX * vec4(sitio, 1.0)).xyz;
	vec3 d = sitio - CAMERA_POSITION_WORLD;
	float bosque = smoothstep(-0.2, 0.5, d.z / max(lejos, 0.01));
	v_color = COLOR.rgb;
	v_que = vec2(UV.y, min(max(lejos - 24.0, 0.0) * 0.006, 0.45));
}

void fragment() {
	// facetas: la normal sale de la propia cara
	vec3 n = normalize(cross(dFdy(v_sitio), dFdx(v_sitio)));
	vec3 mira = normalize(CAMERA_POSITION_WORLD - v_sitio);
	n = dot(n, mira) < 0.0 ? -n : n;
	float da = dot(n, AL_SOL);
	vec3 c = v_color * (da > 0.55 ? vec3(1.06, 1.05, 1.02) : (da > 0.0 ? vec3(0.88, 0.86, 0.93) : vec3(0.64, 0.60, 0.76)));
	c = mix(c, v_color * vec3(0.36, 0.32, 0.46), step(0.5, v_que.x));
	ALBEDO = mix(c, aire_calle, v_que.y);
}
