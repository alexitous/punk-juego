shader_type spatial;
// Todo lo de la fruta Azar (dado, naipes, ruleta, tragaperras, monedas): dos tonos con la luz pegada a la camara, el color en los
// vertices (alfa: 1 si brilla, 0 si es mate) y el contorno de tinta en la misma malla, con las caras del reves (UV.x: -1).
// Una malla lleva dentro varias figuras y cada copia ensenna la suya. UV.x: palo al que pertenece el trozo (0: a todos). UV.y: figura
// (0: a todas; -1: a las cartas sin figura). INSTANCE_CUSTOM: x el palo y la figura que ensenna la copia, z el fogonazo, w lo que se
// apaga (2: es una sombra en el suelo, de un solo color)
render_mode unshaded, shadows_disabled;

uniform float grosor = 0.007;
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform vec3 color_sombra : source_color = vec3(0.62, 0.57, 0.72);
uniform vec3 rojo : source_color = vec3(0.79, 0.13, 0.14);
uniform vec3 negro : source_color = vec3(0.15, 0.12, 0.16);
uniform vec3 fogonazo : source_color = vec3(1.0, 0.92, 0.60);
uniform vec3 sombra : source_color = vec3(0.34, 0.30, 0.36);
uniform vec3 hacia_luz = vec3(-0.42, 0.58, 0.70);
varying vec3 v_luz;

void vertex() {
	float fuera = step(0.5, UV.x) * step(0.5, abs(UV.x - INSTANCE_CUSTOM.x));
	fuera = max(fuera, step(0.5, abs(UV.y)) * step(0.5, abs(max(UV.y, 0.0) - INSTANCE_CUSTOM.y)));
	VERTEX *= 1.0 - fuera;
	if (UV.y > 0.5) {
		COLOR.rgb = mix(rojo, negro, step(2.5, INSTANCE_CUSTOM.x));   // la figura va del color de su palo
	}
	float borde = step(UV.x, -0.5);
	float lejos = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += CUSTOM0.xyz * borde * grosor * clamp(lejos / 3.6, 0.55, 3.0);
	v_luz = vec3(INSTANCE_CUSTOM.zw, borde);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 l = normalize(hacia_luz);
	vec3 base = COLOR.rgb;
	vec3 c = mix(base * color_sombra, base, smoothstep(0.03, 0.09, dot(n, l)));
	float nh = dot(n, normalize(l + VIEW));
	c = mix(c, base + (1.0 - base) * 0.45, smoothstep(0.93, 0.95, nh) * COLOR.a);
	c = mix(c, c * vec3(0.42, 0.40, 0.46), min(v_luz.y, 1.0));
	c = mix(c, sombra, step(1.5, v_luz.y));
	c = mix(c, fogonazo, v_luz.x);
	ALBEDO = mix(c, tinta, step(0.5, v_luz.z));
}
