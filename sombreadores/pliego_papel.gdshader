shader_type spatial;
// Papel doblado: cada cara plana lleva su tono segun hacia donde mira, los pliegues van marcados y el contorno de tinta sale de la misma malla.
// VERTEX: sitio de cada esquina con la figura hecha. CUSTOM0: su sitio en la hoja sin doblar y, en w, cuando le toca doblarse (0..1).
// CUSTOM1: hacia donde crece el contorno, en el plano de la cara, y, en w, la parte articulada (0: ninguna) o la varilla del abanico.
// COLOR: el del papel; con a 0, la copia de tinta. UV y UV2.x: metros a los tres lados que son pliegue. UV2.y: tono propio de la cara.
// En un MultiMesh, INSTANCE_CUSTOM: x lo que le falta por doblarse, y lo arrugado.
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float pliega = 1.0;          // 0 hoja lisa, 1 figura hecha
uniform float solapa = 0.6;          // cuanto se adelantan unas caras a otras
uniform float alza = 0.20;           // lo que se levantan del suelo mientras giran
uniform float arruga = 0.0;          // 0..1: se hace una bola
uniform vec3 centro = vec3(0.0);     // donde queda la bola
uniform float bola = 0.3;            // y su radio
uniform float desinfla = 0.0;        // 0..1: se queda sin aire y cae al suelo
uniform vec2 abre = vec2(9.0);       // abanico: angulo de la primera y de la ultima varilla. 9: no lo es
uniform int partes = 0;              // partes articuladas que tiene
uniform vec4 ejes[14];               // articulacion de cada una y, en w, de que otra cuelga
uniform vec4 giros[14];              // y su giro (cuaternion)
uniform float grosor = 0.0062;       // contorno, en metros a 3,6 m de la camara
uniform float linea = 0.011;         // pliegue
uniform vec3 tinta : source_color = vec3(0.07, 0.055, 0.08);
uniform vec3 reves : source_color = vec3(0.95, 0.88, 0.72);
uniform float usa_reves = 0.0;       // 1: el papel es de otro color por detras
uniform float destello = 0.0;
uniform vec3 hacia_luz = vec3(-0.42, 0.58, 0.70);

varying flat vec3 v_color;
varying flat float v_tono;
varying flat float v_tinta;
varying vec3 v_canto;

vec3 gira(vec4 q, vec3 p) {
	return p + 2.0 * cross(q.xyz, cross(q.xyz, p) + q.w * p);
}

void vertex() {
	vec3 p = VERTEX;
	vec3 d = CUSTOM1.xyz;
	vec3 azar = fract(sin(vec3(dot(p, vec3(12.7, 31.1, 7.4)), dot(p, vec3(26.9, 18.3, 24.6)), dot(p, vec3(11.3, 27.1, 12.4))) + 0.7) * 437.585);
	if (abre.x < 8.0) {
		float a = mix(abre.x, abre.y, CUSTOM1.w);
		mat2 m = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
		p.zx = m * p.zx;
		d.zx = m * d.zx;
	} else {
		if (partes > 0) {
			int i = int(CUSTOM1.w + 0.5);
			for (int k = 0; k < 2; k++) {
				if (i > 0) {
					p = gira(giros[i], p - ejes[i].xyz) + ejes[i].xyz;
					d = gira(giros[i], d);
					i = int(ejes[i].w + 0.5);
				}
			}
		}
		float t = clamp(pliega * (1.0 - INSTANCE_CUSTOM.x) * (1.0 + solapa) - CUSTOM0.w * solapa, 0.0, 1.0);
		float e = t * t * (3.0 - 2.0 * t);
		vec3 f = p - CUSTOM0.xyz;
		p = CUSTOM0.xyz + f * e;
		p.y += alza * length(f) * sin(3.14159 * e);
	}
	float ar = max(arruga, INSTANCE_CUSTOM.y);
	if (ar > 0.0) {
		vec3 sale = normalize(azar - 0.5 + 0.35 * normalize(VERTEX - centro + vec3(0.001)));
		p = mix(p, centro + sale * bola * (0.62 + 0.55 * azar.x), smoothstep(0.0, 1.0, ar));
	}
	if (desinfla > 0.0) {
		// pierde el aire a bandazos: lo alto cae lo ultimo y las caras se abomban hacia fuera
		float s = smoothstep(0.0, 1.0, desinfla);
		float queda = mix(1.0, 0.05 + 0.07 * azar.y, smoothstep(0.0, 1.0, desinfla * 1.35 - 0.35 * clamp(p.y / 2.6, 0.0, 1.0)));
		p.x += (0.55 * sign(p.x) * clamp(p.y, 0.0, 1.0) + (azar.x - 0.5) * 0.30) * s;
		p.z += (azar.z - 0.5) * 0.30 * s;
		p.y *= queda;
	}
	v_tinta = 1.0 - step(0.5, COLOR.a);
	v_color = COLOR.rgb;
	v_tono = UV2.y;
	v_canto = vec3(UV, UV2.x);
	VERTEX = p;
	vec4 ojo = MODELVIEW_MATRIX * vec4(p, 1.0);
	float lejos = length(ojo.xyz);
	float g = grosor * clamp(lejos / 3.6, 0.55, 3.0);
	// la copia de tinta asoma por los bordes de la cara y va un poco mas lejos: donde hay otra cara detras de un pliegue, no se ve
	ojo.xyz += mat3(MODELVIEW_MATRIX) * d / max(length(MODEL_MATRIX[0].xyz), 0.0001) * g * v_tinta;
	ojo.xyz *= 1.0 + v_tinta * (g * 1.7 + 0.004) / max(lejos, 0.1);
	POSITION = PROJECTION_MATRIX * ojo;
}

void fragment() {
	if (v_tinta > 0.5) {
		ALBEDO = tinta;
	} else {
		// la normal sale de la propia cara: vale igual a medio doblar
		vec3 n = cross(dFdx(VERTEX), dFdy(VERTEX));
		float largo = length(n);
		n = largo > 1e-13 ? n / largo : VIEW;
		n *= dot(n, VIEW) < 0.0 ? -1.0 : 1.0;
		float d = dot(n, normalize(hacia_luz)) + v_tono;
		vec3 c = FRONT_FACING ? v_color : mix(v_color, reves, usa_reves);
		// los colores oscuros casi no se aclaran: una raya negra tiene que seguir siendo negra
		float viva = smoothstep(0.20, 0.62, max(c.r, max(c.g, c.b)));
		vec3 cara = d > 0.80 ? mix(c, vec3(1.0, 0.97, 0.90), 0.05 + 0.19 * viva) : (d > 0.46 ? c : (d > 0.12 ? c * vec3(0.79, 0.71, 0.73) : c * vec3(0.60, 0.50, 0.55)));
		float borde = min(v_canto.x, min(v_canto.y, v_canto.z));
		float w = fwidth(borde) + 0.00001;
		float g = clamp(linea, w * 0.6, w * 1.7);
		float raya = 1.0 - smoothstep(g - w * 0.5, g + w * 0.5, borde);
		cara = mix(cara, cara * 0.50, raya * clamp(1.25 - w * 26.0, 0.25, 0.85));
		ALBEDO = mix(cara, vec3(1.0, 0.95, 0.84), destello);
	}
}
