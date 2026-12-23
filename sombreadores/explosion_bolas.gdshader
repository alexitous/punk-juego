shader_type spatial;
// Bolas de fuego de la explosion, hechas de copos: nacen encendidas, se apagan en humo oscuro y al final se rompen por las juntas.
// UV.y: 1 en la copia del reves de la malla, que hinchada hace de contorno: cuerpo y tinta en una sola llamada de dibujo.
// Las mueve el sombreador. COLOR: velocidad de salida y talla. INSTANCE_CUSTOM: cuando nace, cuanto dura, azar y parte de su vida en que arde.
render_mode unshaded, cull_back, shadows_disabled;

uniform float reloj = 0.0;
uniform float freno = 3.0;       // lo que frena el aire, por segundo
uniform float sube = 0.5;        // metros por segundo
uniform float grosor = 0.022;
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform vec3 crema : source_color = vec3(1.0, 0.86, 0.40);
uniform vec3 naranja : source_color = vec3(0.99, 0.50, 0.09);
uniform vec3 rojo : source_color = vec3(0.80, 0.17, 0.06);
uniform vec3 humo : source_color = vec3(0.39, 0.36, 0.38);
uniform vec3 humo_sombra : source_color = vec3(0.24, 0.22, 0.25);
uniform vec3 hacia_luz = vec3(-0.42, 0.58, 0.70);

varying vec3 v_dir;      // direccion desde el centro, en los ejes de los copos
varying vec3 v_luz;      // hacia la luz, en los mismos ejes
varying vec3 v_ojo;      // hacia la camara
varying vec4 v_que;      // vida gastada, calor, azar, contorno

// Centro del copo que toca en esa direccion: catorce repartidos (las caras y las esquinas de un cubo)
vec3 copo(vec3 d) {
	vec3 a = abs(d);
	float cara = max(a.x, max(a.y, a.z));
	float esquina = (a.x + a.y + a.z) * 0.57735;
	return cara > esquina ? sign(d) * step(vec3(cara - 1e-5), a) : sign(d) * 0.57735;
}

// Radio de la bola en esa direccion: cada copo es otra bola que asoma
float bulto(vec3 d) {
	float c = clamp(dot(d, copo(d)), 0.0, 1.0);
	return 0.58 * c + sqrt(max(0.0, 0.2304 - 0.3364 * (1.0 - c * c)));
}

void vertex() {
	float t = reloj - INSTANCE_CUSTOM.x;
	float u = t / max(INSTANCE_CUSTOM.y, 0.001);
	float azar = INSTANCE_CUSTOM.z;
	float viva = step(0.0, t) * step(u, 1.0);
	float d = length((MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz);
	float a = azar * 6.283 + t * 0.7;
	float b = azar * 37.0;
	mat3 gira = mat3(vec3(cos(a), 0.0, -sin(a)), vec3(0.0, 1.0, 0.0), vec3(sin(a), 0.0, cos(a))) * mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(b), sin(b)), vec3(0.0, -sin(b), cos(b)));
	float crece = mix(0.30, 1.0, 1.0 - exp(-t * 13.0)) * (1.0 + 0.25 * u);
	float talla = COLOR.a * crece * (1.0 - 0.35 * smoothstep(0.55, 1.0, u));
	// torcida un poco: con las juntas rectas pareceria una piedra
	v_dir = gira * NORMAL;
	v_dir = normalize(v_dir + 0.16 * sin(v_dir.yzx * 5.0 + azar * 50.0 + t * 1.2));
	v_luz = gira * (INV_VIEW_MATRIX * vec4(normalize(hacia_luz), 0.0)).xyz;
	vec3 p = NORMAL * (talla * bulto(v_dir) + UV.y * min(grosor * clamp(d / 3.6, 0.6, 4.0), talla * 0.11));
	p += COLOR.xyz * (1.0 - exp(-freno * t)) / freno + vec3(0.0, sube * t, 0.0);
	v_ojo = gira * (CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(p, 1.0)).xyz);
	VERTEX = p * viva;
	v_que = vec4(u, INSTANCE_CUSTOM.w > 0.0 ? 1.0 - u / INSTANCE_CUSTOM.w : -1.0, azar, UV.y);
}

void fragment() {
	vec3 d = normalize(v_dir);
	vec3 c = copo(d);
	vec3 n = normalize(d * bulto(d) - c * 0.58);      // la normal del copo, no la de la bola
	float cual = fract(dot(c, vec3(3.7, 5.3, 7.9)) * 1.31 + v_que.z * 7.0);      // un numero al azar por copo
	// se rompe por las juntas y cada copo se encoge a su tiempo
	float rompe = smoothstep(0.50, 1.0, v_que.x);
	float queda = dot(d, c) - mix(0.80, 1.0, clamp(rompe * 1.6 - cual * 0.6, 0.0, 1.0));
	if (v_que.x > 0.50 && queda < 0.0) {
		discard;
	}
	float mira = dot(n, normalize(v_ojo));
	// el humo va casi plano: una media luna de sombra para toda la bola y un trazo corto entre copos. Con mas facetas parece piedra
	float luz = dot(d, normalize(v_luz)) + 0.22 * dot(n - d, normalize(v_luz));
	vec3 a = abs(d);
	float junta = abs(max(a.x, max(a.y, a.z)) - (a.x + a.y + a.z) * 0.57735);
	vec3 h = mix(humo_sombra, humo, smoothstep(-0.02, 0.03, luz));
	h = mix(h, humo_sombra * 0.55, step(junta, 0.010) * step(luz, 0.42) * step(-0.30, luz));
	// fuego por capas: el centro de cada copo, lo mas claro; al enfriarse las capas se encogen hacia dentro
	float q = clamp(v_que.y, -1.0, 1.0) * 1.35 + mira * 0.62 + (cual - 0.5) * 0.45 - 0.62;
	h = mix(h, rojo, smoothstep(0.02, 0.07, q));
	h = mix(h, naranja, smoothstep(0.42, 0.47, q));
	h = mix(h, crema, smoothstep(0.95, 1.0, q));
	float filo = v_que.x > 0.50 ? max(step(queda, 0.012), step(mira, 0.22)) : 0.0;
	ALBEDO = mix(h, tinta, max(step(0.5, v_que.w), filo));
}
