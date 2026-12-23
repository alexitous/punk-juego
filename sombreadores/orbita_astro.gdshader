shader_type spatial;
// Lunas y rocas de la fruta Orbita: dos tonos con la luz pegada a la camara, crateres dibujados y el contorno de tinta dentro de la
// misma malla (COLOR.a = 0): un grupo entero, una llamada. Color de cada copia: r naranja, g cobalto; sin nada, crema; b, tono de la cara.
// INSTANCE_CUSTOM.x: destello.
render_mode unshaded, shadows_disabled;

uniform vec3 crema : source_color = vec3(0.96, 0.89, 0.72);
uniform vec3 naranja : source_color = vec3(0.96, 0.50, 0.13);
uniform vec3 cobalto : source_color = vec3(0.25, 0.40, 0.84);
uniform vec3 sombra : source_color = vec3(0.52, 0.47, 0.76);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform vec3 hacia_luz = vec3(-0.42, 0.58, 0.70);
uniform float grosor = 0.0040;
uniform float crateres = 1.0;     // 1 luna, 0 roca

varying flat float v_tinta;
varying flat float v_destello;
varying flat vec3 v_base;
varying flat vec3 v_luz;
varying vec3 v_local;

// donde esta cada crater (sobre una bola de radio 1) y lo ancho que es
const vec4 CRATER[9] = {
	vec4(0.55, 0.35, 0.758, 0.46), vec4(-0.52, 0.10, 0.848, 0.30), vec4(0.05, -0.62, 0.783, 0.34),
	vec4(-0.70, 0.62, -0.353, 0.40), vec4(0.20, 0.93, 0.309, 0.27), vec4(0.86, -0.40, -0.316, 0.42),
	vec4(-0.30, -0.45, -0.841, 0.48), vec4(0.45, 0.50, -0.740, 0.30), vec4(-0.92, -0.35, 0.177, 0.33)
};

void vertex() {
	v_local = VERTEX;
	v_tinta = 1.0 - step(0.5, COLOR.a);
	v_destello = INSTANCE_CUSTOM.x;
	v_base = mix(mix(crema, naranja, COLOR.r), cobalto, COLOR.g) * (0.80 + 0.24 * COLOR.b);
	vec4 ojo = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 h = normalize(mat3(MODELVIEW_MATRIX) * CUSTOM0.xyz + vec3(1e-5));
	ojo.xyz += h * v_tinta * grosor * clamp(-ojo.z / 3.6, 0.55, 2.8);
	POSITION = PROJECTION_MATRIX * ojo;
	v_luz = normalize(hacia_luz * mat3(MODELVIEW_MATRIX));
}

void fragment() {
	float d = dot(normalize(NORMAL), normalize(hacia_luz));
	float luz = smoothstep(0.02, 0.07, d);
	vec3 base = v_base;
	vec3 p = normalize(v_local);
	float px = length(fwidth(v_local)) + 0.002;
	if (crateres > 0.5) {
		float linea = 0.0;
		float fondo = 0.0;
		for (int i = 0; i < 9; i++) {
			vec4 k = CRATER[i];
			float f = px / k.w;
			float r = length(p - k.xyz) / k.w;
			float dentro = 1.0 - smoothstep(1.0 - f, 1.0, r);
			// la pared del lado de la luz queda en sombra: una media luna
			float lejos = length(p - k.xyz + v_luz * k.w * 0.40) / k.w;
			luz = min(luz, 1.0 - dentro * smoothstep(0.90, 0.90 + f, lejos));
			fondo = max(fondo, dentro);
			linea = max(linea, 1.0 - smoothstep(0.07, 0.07 + f, abs(r - 1.0)));
		}
		base = mix(base, v_base * vec3(0.82, 0.79, 0.86), fondo);
		luz *= 1.0 - linea;
	}
	vec3 c = mix(base * sombra, base, luz);
	c = mix(c, base + (1.0 - base) * 0.30, luz * smoothstep(0.80, 0.83, d) * (1.0 - crateres * 0.4));
	c = mix(c, vec3(1.0, 0.97, 0.86), v_destello);
	ALBEDO = mix(c, tinta, v_tinta);
}
