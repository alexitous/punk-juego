shader_type spatial;
// Basalto del Idolo: caras planas a tres tonos fijos, remates de oro, lava viva en las vetas y contorno de tinta en la misma malla.
// COLOR: r materia (0 piedra, 0.25 hueco, 0.5 oro, 1 lava), g brillo propio, a 0 = cara del contorno.
// En un MultiMesh, INSTANCE_CUSTOM: x lo cerrada que esta la mano, y lo deshecha, z calor.
render_mode unshaded, shadows_disabled;
#include "res://sombreadores/idolo_mano.gdshaderinc"

uniform vec3 claro : source_color = vec3(0.52, 0.45, 0.48);
uniform vec3 medio : source_color = vec3(0.345, 0.285, 0.325);
uniform vec3 oscuro : source_color = vec3(0.20, 0.155, 0.205);
uniform vec3 hueco : source_color = vec3(0.115, 0.075, 0.105);
uniform vec3 oro_claro : source_color = vec3(1.0, 0.87, 0.47);
uniform vec3 oro_medio : source_color = vec3(0.90, 0.63, 0.19);
uniform vec3 oro_oscuro : source_color = vec3(0.58, 0.34, 0.11);
uniform vec3 lava_clara : source_color = vec3(1.0, 0.84, 0.32);
uniform vec3 lava : source_color = vec3(1.0, 0.47, 0.10);
uniform vec3 lava_oscura : source_color = vec3(0.76, 0.19, 0.06);
uniform vec3 tinta : source_color = vec3(0.05, 0.033, 0.045);
uniform vec3 hacia_luz = vec3(-0.42, 0.58, 0.70);
uniform float grosor = 0.0062;      // contorno, en metros a 3,6 m de la camara
uniform float calor = 0.4;          // 0 lava apagada, 1 al blanco
uniform float destello = 0.0;       // 0..1: fogonazo
uniform float parpado = 0.0;        // mascara: 0 ojos cerrados, 1 abiertos
uniform float boca = 0.0;           // mascara: 0 cerrada, 1 abierta

varying flat vec3 v_cara;
varying flat float v_lava;
varying flat float v_tinta;
varying vec3 v_local;

void vertex() {
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	vec3 h = CUSTOM0.xyz;
	v_local = p;
	// cada bloque se suelta a su tiempo: encoge hacia su centro mientras cae
	float s = clamp((suelta + INSTANCE_CUSTOM.y) * 1.8 - CUSTOM2.w * 0.8, 0.0, 1.0);
	p = mix(p, CUSTOM2.xyz, s * s);
	if (UV.x > 4.5) {
		// piezas moviles de la mascara: CUSTOM1.xyz es lo que se apartan al abrir. 5 parpados, 6 mandibula
		p += CUSTOM1.xyz * (UV.x > 5.5 ? boca : parpado);
	} else {
		dobla(p, n, h, UV, CUSTOM1, INSTANCE_CUSTOM.x);
	}
	vec3 m = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	float talla = length(MODEL_MATRIX[1].xyz);
	float giro = CUSTOM2.w * 61.0;
	m += vec3(sin(giro) * 0.55, 0.35 - 1.5 * s, cos(giro) * 0.55) * s * talla;
	vec4 ojo = VIEW_MATRIX * vec4(m, 1.0);
	v_tinta = 1.0 - step(0.5, COLOR.a);
	vec3 hv = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * h + vec3(1e-5));
	ojo.xyz += hv * v_tinta * grosor * (1.0 - s) * clamp(-ojo.z / 3.6, 0.55, 3.2);
	POSITION = PROJECTION_MATRIX * ojo;
	// un tono por cara, segun hacia donde mira
	vec3 nv = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * n + vec3(1e-5));
	float d = dot(nv, normalize(hacia_luz)) + CUSTOM0.w;
	float alto = step(0.66, d);
	float bajo = 1.0 - step(0.14, d);
	float oro = step(0.4, COLOR.r) * step(COLOR.r, 0.6);
	vec3 c = mix(mix(mix(medio, claro, alto), oscuro, bajo), mix(mix(oro_medio, oro_claro, alto), oro_oscuro, bajo), oro);
	c = mix(c, hueco, step(0.1, COLOR.r) * step(COLOR.r, 0.4));
	v_lava = step(0.8, COLOR.r);
	v_cara = mix(c, vec3(1.0, 0.80, 0.52), destello * 0.7);
	v_cara = mix(v_cara, tinta, v_tinta);
	v_lava *= 1.0 - v_tinta;
	NORMAL = n;
}

void fragment() {
	vec3 c = v_cara;
	if (v_lava > 0.5) {
		// manchas claras que suben despacio
		float b = sin(v_local.y * 8.0 - TIME * 2.6 + sin(v_local.x * 11.0 + v_local.z * 9.0) * 1.6);
		float q = clamp(calor, 0.0, 1.0);
		c = mix(mix(lava_oscura, lava, smoothstep(0.0, 0.25, q)), lava_clara, smoothstep(0.75 - q * 1.4, 0.85 - q * 1.4, b) * smoothstep(0.1, 0.4, q));
		c = mix(c, vec3(1.0, 0.96, 0.78), destello * 0.8);
	}
	ALBEDO = c;
}
