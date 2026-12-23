// Cristal de la fruta Geoda: caras planas a tres tonos fijos, canto claro y contorno de tinta en la misma malla.
// COLOR: r magenta, g roca, b desde que `encendido` se enciende, a 0 = cara del contorno. UV y UV2: metros hasta los cantos.
// Con `brota`, INSTANCE_CUSTOM.x es el segundo en que sale del suelo e INSTANCE_CUSTOM.y el segundo en que se hunde.

uniform vec3 claro : source_color = vec3(0.80, 0.60, 0.95);
uniform vec3 medio : source_color = vec3(0.52, 0.28, 0.73);
uniform vec3 oscuro : source_color = vec3(0.31, 0.14, 0.48);
uniform vec3 magenta_claro : source_color = vec3(0.99, 0.63, 0.87);
uniform vec3 magenta_medio : source_color = vec3(0.90, 0.35, 0.72);
uniform vec3 magenta_oscuro : source_color = vec3(0.56, 0.15, 0.50);
uniform vec3 roca_claro : source_color = vec3(0.53, 0.49, 0.53);
uniform vec3 roca_medio : source_color = vec3(0.36, 0.33, 0.36);
uniform vec3 roca_oscuro : source_color = vec3(0.22, 0.20, 0.24);
uniform vec3 vivo_claro : source_color = vec3(1.0, 0.86, 0.95);
uniform vec3 vivo_medio : source_color = vec3(1.0, 0.47, 0.80);
uniform vec3 vivo_oscuro : source_color = vec3(0.80, 0.18, 0.60);
uniform vec3 canto : source_color = vec3(0.97, 0.89, 1.0);
uniform vec3 tinta : source_color = vec3(0.05, 0.03, 0.06);
uniform vec3 hacia_luz = vec3(-0.42, 0.58, 0.70);

uniform float grosor = 0.0042;     // contorno, en metros a 3,6 m de la camara
uniform float linea = 0.009;       // canto claro, en metros
uniform float encendido = 0.0;     // 0..1
uniform float destello = 0.0;      // 0..1: fogonazo
uniform float grietas = 0.0;       // 0..1
uniform float vetas = 0.0;         // 1: franjas de reflejo en las caras grandes (Menhir)
#ifdef CLAREA
uniform float clarea = 0.0;        // 0..1: se vuelve una reja de puntos para que se vea al personaje que queda detras
#endif
uniform bool brota = false;
uniform float reloj = 0.0;
uniform float sale = 0.11;
uniform float hunde = 0.30;

varying flat vec3 v_cara;
varying flat vec3 v_canto;
varying flat vec3 v_brillo;
varying flat float v_tono;
varying flat float v_tinta;
varying vec4 v_lejos;
varying vec3 v_local;

void vertex() {
	vec3 p = VERTEX;
	if (brota) {
		float t = clamp((reloj - INSTANCE_CUSTOM.x) / sale, 0.0, 1.0);
		float q = 1.0 - t;
		float k = 1.0 - q * q * q + 0.13 * sin(t * 3.14159);
		float b = clamp((reloj - INSTANCE_CUSTOM.y) / hunde, 0.0, 1.0);
		k *= 1.0 - b * b;
		p.y -= (1.0 - k) * 1.08;
		p *= step(0.001, k);
	}
	v_local = p;
	vec4 ojo = MODELVIEW_MATRIX * vec4(p, 1.0);
	v_tinta = 1.0 - step(0.5, COLOR.a);
	vec3 h = normalize(mat3(MODELVIEW_MATRIX) * CUSTOM0.xyz + vec3(1e-5));
	ojo.xyz += h * v_tinta * grosor * clamp(-ojo.z / 3.6, 0.55, 2.8);
	POSITION = PROJECTION_MATRIX * ojo;
	// un tono por cara, segun hacia donde mira
	float d = dot(normalize(MODELVIEW_NORMAL_MATRIX * NORMAL), normalize(hacia_luz)) + CUSTOM0.w;
	float alto = step(0.70, d);
	float bajo = 1.0 - step(0.20, d);
	float e = clamp((encendido + INSTANCE_CUSTOM.z - COLOR.b) / 0.10, 0.0, 1.0);
	vec3 a = mix(mix(mix(medio, claro, alto), oscuro, bajo), mix(mix(magenta_medio, magenta_claro, alto), magenta_oscuro, bajo), COLOR.r);
	a = mix(a, mix(mix(roca_medio, roca_claro, alto), roca_oscuro, bajo), COLOR.g);
	a = mix(a, mix(mix(vivo_medio, vivo_claro, alto), vivo_oscuro, bajo), e);
	v_cara = mix(a, vec3(1.0, 0.90, 0.98), destello * 0.8);
	v_canto = mix(v_cara, canto, mix(0.92, 0.50, bajo) * mix(1.0, 0.45, COLOR.g));
	v_brillo = mix(a, mix(claro, magenta_claro, COLOR.r), 0.55 + 0.35 * alto);
	v_tono = CUSTOM0.w;
	float ancho = length(MODEL_MATRIX[0].xyz);
	float largo = length(MODEL_MATRIX[1].xyz);
	v_lejos = vec4(UV * ancho, UV2 * largo);
}

vec2 azar(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5);
}

void fragment() {
	vec3 c = v_cara;
	if (vetas > 0.0) {
		// franjas inclinadas, a distinta altura en cada cara: parece que el cristal tiene fondo
		float y = fract((v_local.y * 0.62 + v_lejos.x * 0.85) * 0.55 + v_tono * 7.0);
		c = mix(c, v_brillo, step(0.30, y) * step(y, 0.42) + step(0.46, y) * step(y, 0.49));
	}
	float d = min(min(v_lejos.x, v_lejos.y), min(v_lejos.z, v_lejos.w));
	float w = fwidth(d);
	float g = clamp(linea, w * 0.7, w * 1.9);
	float raya = 1.0 - smoothstep(g - w * 0.5, g + w * 0.5, d);
#ifdef CLAREA
	ivec2 px = ivec2(FRAGCOORD.xy);
	if (float((px.x + px.y * 2) % 5) < clarea * 4.0 && (raya < 0.5 || v_tinta > 0.5)) {
		discard;
	}
#endif
	// de lejos el canto se apaga: si no, un grupo de cristales se vuelve ruido
	c = mix(c, v_canto, raya * clamp(1.35 - w * 62.0, 0.30, 1.0));
	if (grietas > 0.0) {
		// rajas de tramos rectos: los bordes de unas celdas irregulares, que van apareciendo de una en una
		vec2 q = vec2(v_lejos.x + v_tono * 31.0, v_local.y * 0.8) * 1.75;
		vec2 i = floor(q);
		vec2 f = q - i;
		float d1 = 9.0;
		float d2 = 9.0;
		float suya = 1.0;
		for (int k = 0; k < 9; k++) {
			vec2 o = vec2(float(k % 3) - 1.0, float(k / 3) - 1.0);
			vec2 h = azar(i + o);
			vec2 r = o + h - f;
			float e = dot(r, r);
			if (e < d1) {
				d2 = d1;
				d1 = e;
				suya = h.x;
			} else if (e < d2) {
				d2 = e;
			}
		}
		float raja = sqrt(d2) - sqrt(d1);
		float f1 = fwidth(q.y) + 0.004;
		float ancho = 0.075 * grietas;
		c = mix(c, tinta, step(suya, grietas * 1.25) * (1.0 - smoothstep(ancho, ancho + f1 * 1.5, raja)));
	}
	ALBEDO = mix(c, tinta, v_tinta);
}
