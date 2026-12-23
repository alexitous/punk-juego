shader_type spatial;
// Todo lo de la fruta Azar (dado, naipes, ruleta, tragaperras, monedas): dos tonos con la luz pegada a la camara y el color en los vertices.
// Una malla lleva dentro varias figuras y cada copia ensenna la suya. UV.x: palo al que pertenece el trozo (0: a todos). UV.y: figura
// (0: a todas; -1: a las cartas sin figura). INSTANCE_CUSTOM: x el palo y la figura que ensenna la copia, z el fogonazo, w lo que se apaga
render_mode unshaded, shadows_disabled;

uniform vec3 color_sombra : source_color = vec3(0.62, 0.57, 0.72);
uniform vec3 rojo : source_color = vec3(0.79, 0.13, 0.14);
uniform vec3 negro : source_color = vec3(0.15, 0.12, 0.16);
uniform vec3 fogonazo : source_color = vec3(1.0, 0.92, 0.60);
uniform vec3 hacia_luz = vec3(-0.42, 0.58, 0.70);
varying vec2 v_luz;

void vertex() {
	float fuera = step(0.5, UV.x) * step(0.5, abs(UV.x - INSTANCE_CUSTOM.x));
	fuera = max(fuera, step(0.5, abs(UV.y)) * step(0.5, abs(max(UV.y, 0.0) - INSTANCE_CUSTOM.y)));
	VERTEX *= 1.0 - fuera;
	if (UV.y > 0.5) {
		COLOR.rgb = mix(rojo, negro, step(2.5, INSTANCE_CUSTOM.x));   // la figura va del color de su palo
	}
	v_luz = INSTANCE_CUSTOM.zw;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 l = normalize(hacia_luz);
	vec3 base = COLOR.rgb;
	vec3 c = mix(base * color_sombra, base, smoothstep(0.03, 0.09, dot(n, l)));
	float nh = dot(n, normalize(l + VIEW));
	c = mix(c, base + (1.0 - base) * 0.45, smoothstep(0.93, 0.95, nh));
	c = mix(c, c * vec3(0.42, 0.40, 0.46), v_luz.y);
	ALBEDO = mix(c, fogonazo, v_luz.x);
}
