shader_type spatial;
// Cristal de la fruta Geoda: caras planas a tres tonos fijos, canto claro y contorno de tinta en la misma malla.
// COLOR: r magenta, g roca, b desde que `encendido` se enciende, a 0 = cara del contorno. UV y UV2: metros hasta los cantos.
// Con `brota`, INSTANCE_CUSTOM.x es el segundo en que sale del suelo e INSTANCE_CUSTOM.y el segundo en que se hunde.
render_mode unshaded, shadows_disabled;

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
uniform bool brota = false;
uniform float reloj = 0.0;
uniform float sale = 0.11;
uniform float hunde = 0.30;

varying flat vec3 v_cara;
varying flat vec3 v_canto;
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
	float ancho = length(MODEL_MATRIX[0].xyz);
	float largo = length(MODEL_MATRIX[1].xyz);
	v_lejos = vec4(UV * ancho, UV2 * largo);
}

float azar(float x) {
	return fract(sin(x * 91.7) * 4371.3);
}

void fragment() {
	vec3 c = v_cara;
	float d = min(min(v_lejos.x, v_lejos.y), min(v_lejos.z, v_lejos.w));
	float w = fwidth(d);
	float g = clamp(linea, w * 0.7, w * 1.9);
	// de lejos el canto se apaga: si no, un grupo de cristales se vuelve ruido
	c = mix(c, v_canto, (1.0 - smoothstep(g - w * 0.5, g + w * 0.5, d)) * clamp(1.35 - w * 62.0, 0.30, 1.0));
	if (grietas > 0.0) {
		// rajas en zigzag que cruzan las caras: primero unas pocas, luego todas
		float y = v_local.y * 2.6 + (v_local.x - v_local.z) * 0.9;
		float x = v_local.x * 1.1 + v_local.z * 1.3;
		float z = abs(fract(x * 1.9) - 0.5) * 0.9 + abs(fract(x * 4.3 + 0.3) - 0.5) * 0.35;
		float n = floor(y + z);
		float r = abs(fract(y + z) - 0.5);
		float f = fwidth(y + z);
		float hay = step(azar(n), grietas * 1.15);
		c = mix(c, tinta, hay * (1.0 - smoothstep(0.030 * grietas + f * 0.5, 0.030 * grietas + f * 1.3, r)));
		float y2 = v_local.y * 1.3 - (v_local.x + v_local.z) * 1.7;
		float x2 = v_local.y * 1.7 + v_local.x;
		float r2 = abs(fract(y2 + abs(fract(x2 * 1.7) - 0.5) * 0.8) - 0.5);
		float f2 = fwidth(y2);
		c = mix(c, tinta, step(0.45, grietas) * (1.0 - smoothstep(0.022 * grietas + f2 * 0.5, 0.022 * grietas + f2 * 1.3, r2)));
	}
	ALBEDO = mix(c, tinta, v_tinta);
}
