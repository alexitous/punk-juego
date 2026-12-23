shader_type spatial;
// Lanza de luz de Eclipse: huso recto de borde duro con anillos que se abren a su paso, un disco negro en la mano y un sol donde da.
// Los anillos se ven enteros aunque la lanza se aleje recta de la camara. Todo se calcula aqui.
// MODEL_MATRIX: [0] del principio al final; [1] ancho, gruesa (0 o 1; 2: el sol es una estrella de cuatro puntas) y radio del sol;
// [2] radio del disco de la mano y cuanto se ven los anillos; [3] principio.
// INSTANCE_CUSTOM: cuando nace, cuanto dura y semilla. UV: punto y lado. UV2: capa (tinta, carmesi, oro, centro) y parte (huso, 1-3 anillos, 4 sol, 5 disco).
// Va con las transparencias, sin escribir la profundidad: cada capa tapa a la anterior y brilla tambien en la Totalidad.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, world_vertex_coords;

uniform float reloj = 0.0;
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform vec3 carmesi : source_color = vec3(0.82, 0.12, 0.13);
uniform vec3 oro : source_color = vec3(1.0, 0.70, 0.12);
uniform vec3 claro : source_color = vec3(1.0, 0.96, 0.74);
uniform vec3 negro : source_color = vec3(0.075, 0.055, 0.12);

varying flat vec3 v_color;

float azar(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void vertex() {
	float capa = UV2.x;
	float parte = UV2.y;
	vec3 a = MODEL_MATRIX[3].xyz;
	vec3 ab = MODEL_MATRIX[0].xyz;
	float ancho = MODEL_MATRIX[1].x;
	float gruesa = MODEL_MATRIX[1].y;
	float t = reloj - INSTANCE_CUSTOM.x;
	float u = t / max(INSTANCE_CUSTOM.y, 0.001);
	float viva = step(-0.0001, t) * step(u, 1.0);
	float largo = length(ab);
	vec3 eje = largo > 1e-4 ? ab / largo : vec3(0.0, 0.0, 1.0);
	float cabe = min(1.0, largo * 20.0 + MODEL_MATRIX[2].x * 20.0);   // en la muestra diminuta la tinta tampoco se ve
	float sale = clamp(t / 0.05, 0.0, 1.0);            // la punta llega en tres fotogramas
	float cola = smoothstep(0.50, 1.0, u);             // y al final la cola la alcanza
	vec3 p = a;
	if (parte < 0.5) {
		float s = UV.x;
		// empieza estrecha y engorda hasta un tercio del camino: de espaldas, lo cercano se ve enorme y taparia al rival
		float perfil = s < 0.07 ? 0.52 * sqrt(max(s, 0.0) / 0.07) : (s < 0.30 ? mix(0.52, 1.0, (s - 0.07) / 0.23) : mix(1.0, 0.55, (s - 0.30) / 0.70));
		perfil *= 1.0 - smoothstep(0.90, 1.0, s) ;
		vec3 q = a + ab * mix(cola * sale, sale, s);
		float lejos = distance(CAMERA_POSITION_WORLD, q);
		vec3 lado = normalize(cross(eje, CAMERA_POSITION_WORLD - q) + vec3(1e-6));
		float w = ancho * 0.5 * perfil * (1.0 + 0.55 * exp(-t * 32.0)) * (1.0 - 0.80 * smoothstep(0.30, 1.0, u));
		float g = 0.020 * clamp(lejos / 3.6, 0.6, 3.6) * cabe;
		w = capa < 0.5 ? w + g : w * (capa < 1.5 ? 1.0 : (capa < 2.5 ? 0.74 : mix(0.36, 0.44, min(gruesa, 1.0))));
		p = q + lado * UV.y * w * step(0.001, largo);
		p += capa < 0.5 ? eje * g * (s > 0.5 ? 2.0 : -1.0) * step(0.001, largo) : vec3(0.0);
	} else if (parte < 3.5) {
		// anillos de frente al que dispara: se abren cuando pasa la punta y se afinan
		float donde = parte < 1.5 ? 0.13 : (parte < 2.5 ? 0.36 : 0.64);
		float tt = clamp((t - 0.05 * donde) / (INSTANCE_CUSTOM.y * 0.92), 0.0, 1.0);
		float abre = 1.0 - pow(1.0 - tt, 2.4);
		float r = ancho * mix(0.7, 2.5 - 0.6 * gruesa, abre) * (parte < 1.5 ? 0.8 : 1.0);
		float w = min(ancho, 0.46) * 0.14 * (1.0 - tt) * step(0.001, t - 0.05 * donde) * MODEL_MATRIX[2].y;
		w *= abs(parte - 2.0) < 0.5 ? step(gruesa, 0.5) : step(0.5, gruesa);      // la fina, con uno; la gruesa, con dos: que se vea la lanza
		float lejos = distance(CAMERA_POSITION_WORLD, a + ab * donde);
		float g = 0.016 * clamp(lejos / 3.6, 0.6, 3.6) * cabe * step(0.0005, w);
		vec3 e1 = normalize(cross(eje, vec3(0.0, 1.0, 0.0)) + vec3(1e-6));
		vec3 e2 = cross(e1, eje);
		r += UV.y * (w + (capa < 0.5 ? g : 0.0));
		p = a + ab * donde + (e1 * cos(UV.x) + e2 * sin(UV.x)) * r * step(0.001, largo);
	} else if (parte < 4.5) {
		// sol del impacto, de cara a la camara y por delante del cuerpo
		float i = floor(UV.x + 0.5);
		float ang = i / 20.0 * TAU + INSTANCE_CUSTOM.z * TAU + t * 2.5;
		float punta = mod(i, 2.0) < 0.5 ? 0.50 : (mod(i, 4.0) < 1.5 ? 1.0 : 0.76);
		if (gruesa > 1.5) {     // el diamante: cuatro puntas finas, derechas
			float k = mod(i, 5.0);
			ang = i / 20.0 * TAU;
			punta = k < 0.5 ? (mod(i, 10.0) < 0.5 ? 1.0 : (i > 14.5 ? 0.52 : 0.80)) : (k < 1.5 || k > 3.5 ? 0.125 : 0.105);
		}
		float r = MODEL_MATRIX[1].z * punta * (0.55 + 0.45 * clamp(t / 0.06, 0.0, 1.0)) * (1.0 - smoothstep(0.40, 1.0, u)) * step(0.999, sale);
		vec3 b = a + ab;
		float lejos = distance(CAMERA_POSITION_WORLD, b);
		r = capa < 0.5 ? r + 0.032 * clamp(lejos / 3.6, 0.6, 3.6) * cabe * step(0.001, r) : r * (capa < 1.5 ? 1.0 : (capa < 2.5 ? 0.76 : 0.44));
		p = b + (INV_VIEW_MATRIX[0].xyz * cos(ang) + INV_VIEW_MATRIX[1].xyz * sin(ang)) * r * UV.y;
		p += normalize(CAMERA_POSITION_WORLD - b) * min(0.55, lejos * 0.2) * step(0.001, MODEL_MATRIX[1].z);
	} else {
		// el eclipse que se enciende sobre el hombro: tinta, oro y negro, con corona de puntas que se estira al soltar la lanza
		float r = MODEL_MATRIX[2].x * clamp(t / 0.05, 0.0, 1.0) * (1.0 - smoothstep(0.60, 1.0, u));
		float lejos = distance(CAMERA_POSITION_WORLD, a);
		float pico = mod(floor(UV.x / TAU * 22.0 + 0.5), 2.0) * step(capa, 2.5);
		float g = 0.018 * clamp(lejos / 3.6, 0.6, 3.6) * cabe * step(0.001, r);
		float suelta = smoothstep(0.08, 0.12, t) * (1.0 - smoothstep(0.12, 0.30, t));
		r = r * (capa < 2.5 ? 0.98 : 0.72) * (1.0 + pico * (0.55 + 0.75 * suelta)) + (capa < 0.5 ? g * (1.0 + 1.6 * pico) : 0.0);
		float ang = UV.x + t * 1.5;
		p = a + (INV_VIEW_MATRIX[0].xyz * cos(ang) + INV_VIEW_MATRIX[1].xyz * sin(ang)) * r * UV.y;
		p += normalize(CAMERA_POSITION_WORLD - a) * 0.12 * step(0.001, MODEL_MATRIX[2].x);
	}
	VERTEX = viva > 0.5 ? p : a;
	vec3 centro = parte > 4.5 ? negro : (parte > 3.5 ? claro : mix(claro, negro, min(gruesa, 1.0)));
	v_color = capa < 0.5 ? tinta : (capa < 1.5 ? carmesi : (capa < 2.5 ? oro : centro));
}

void fragment() {
	ALBEDO = v_color;
	ALPHA = 1.0;
}
