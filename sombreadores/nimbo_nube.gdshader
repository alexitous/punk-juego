shader_type spatial;
// Nube de tormenta: bolas de dibujo con borde de tinta y la panza plana. Cuerpo y contorno van en una sola llamada:
// la malla lleva una copia del reves de cada bola (UV.y = 1) que se hincha y hace de tinta.
// CUSTOM0: centro y radio de la bola. UV.x: numero al azar de la bola, para que broten y se deshagan de una en una.
render_mode unshaded, cull_back, shadows_disabled;

uniform float forma = 1.0;        // 0..1: brota
uniform float rompe = 0.0;        // 0..1: se deshace
uniform float grosor = 0.013;
uniform float respira = 0.05;
uniform float aprieta = 0.0;      // se encoge un poco antes de soltar el rayo
uniform float destello = 0.0;     // 0..1: relampago por dentro
uniform vec4 foco = vec4(0.0);    // relampago solo cerca de ese punto del mundo; w: cuanto
uniform float aparta = 0.0;       // 1: se encogen las bolas que quedan mas cerca de la camara que `cuerpo`
uniform vec3 cuerpo = vec3(0.0);
uniform vec3 clara : source_color = vec3(0.62, 0.68, 0.80);
uniform vec3 oscura : source_color = vec3(0.27, 0.32, 0.45);
uniform vec3 panza : source_color = vec3(0.17, 0.20, 0.31);
uniform vec3 amarillo : source_color = vec3(1.0, 0.80, 0.16);
uniform vec3 claro : source_color = vec3(1.0, 0.95, 0.60);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);

varying float v_abajo;
varying float v_tinta;
varying float v_luz;

void vertex() {
	vec3 c = CUSTOM0.xyz;
	float r = CUSTOM0.w;
	float e = max(length(MODEL_MATRIX[0].xyz), 1e-5);
	float t = clamp(forma * 1.6 - UV.x * 0.6, 0.0, 1.0);
	float talla = (1.0 - pow(1.0 - t, 3.0)) * (1.0 + 0.30 * sin(t * PI));
	float u = clamp(rompe * 1.6 - UV.x * 0.6, 0.0, 1.0);
	talla *= (1.0 - u * u) * (1.0 + respira * sin(TIME * 2.6 + UV.x * 40.0)) * (1.0 - 0.14 * aprieta);
	vec3 cm = (MODEL_MATRIX * vec4(c, 1.0)).xyz;
	if (aparta > 0.5) {
		vec3 d = cuerpo - CAMERA_POSITION_WORLD;
		float k = dot(cm - CAMERA_POSITION_WORLD, d) / max(dot(d, d), 0.001);      // 0 en la camara, 1 a la altura del personaje
		float hueco = distance(cm, CAMERA_POSITION_WORLD + d * clamp(k, 0.0, 1.0)) - r * 1.1;
		talla *= smoothstep(0.35, 1.5, hueco) * smoothstep(0.50, 0.75, k);
	}
	float g = UV.y * grosor * clamp(distance(CAMERA_POSITION_WORLD, cm) / 3.6, 0.6, 3.6) * step(0.02, talla) * min(1.0, r * e * 20.0) / e;
	vec3 p = c + NORMAL * (r * talla + g);
	vec3 n = NORMAL;
	if (p.y < -g) {
		p.y = -g;
		n = normalize(vec3(n.x * 0.2, -1.0, n.z * 0.2));
	}
	VERTEX = p;
	NORMAL = n;
	v_abajo = -n.y;
	v_tinta = UV.y;
	v_luz = max(destello, foco.w * (1.0 - smoothstep(1.6, 3.4, distance(cm, foco.xyz))));
}

void fragment() {
	float luz = dot(normalize(NORMAL), normalize(vec3(-0.42, 0.58, 0.70)));
	vec3 c = mix(oscura, mix(oscura, clara, 0.42), smoothstep(0.08, 0.13, luz));
	c = mix(c, clara, smoothstep(0.64, 0.69, luz));
	c = mix(c, panza, smoothstep(0.70, 0.76, v_abajo));
	vec3 f = mix(amarillo, claro, smoothstep(0.02, 0.07, luz));
	ALBEDO = v_tinta > 0.5 ? tinta : mix(c, f, v_luz);
}
