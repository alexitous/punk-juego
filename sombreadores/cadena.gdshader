shader_type spatial;
// Cadena: acero a dos tonos y contorno de tinta en la misma malla (UV.x = 1, con las caras al reves): una sola llamada de dibujo.
// Los eslabones recien salidos del canon arden y se enfrian al alejarse.
render_mode unshaded, shadows_disabled;

uniform vec3 tinte : source_color = vec3(0.40, 0.41, 0.49);
uniform vec3 color_sombra : source_color = vec3(0.52, 0.49, 0.66);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform float grosor = 0.0030;
uniform vec3 boca = vec3(0.0);        // donde esta la boca del arma, en el mundo
uniform float calor = 0.0;            // 0..1: lo que arde junto a la boca
uniform float enfria = 2.6;           // metros que tarda en enfriarse
uniform vec3 hacia_luz = vec3(-0.42, 0.58, 0.70);
varying float ardor;

void vertex() {
	ardor = calor * (1.0 - smoothstep(0.1, enfria, distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, boca)));
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += NORMAL * grosor * clamp(d / 3.6, 0.55, 2.6) * UV.x;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 l = normalize(hacia_luz);
	vec3 c = mix(tinte * color_sombra, tinte, smoothstep(0.03, 0.12, dot(n, l)));
	c = mix(c, vec3(0.80, 0.80, 0.84), smoothstep(0.86, 0.90, dot(n, normalize(l + VIEW))));
	float canto = 1.0 - abs(dot(n, VIEW));
	vec3 fuego = mix(vec3(1.0, 0.62, 0.14), vec3(0.86, 0.17, 0.05), smoothstep(0.25, 0.75, canto + 0.6 - ardor * 0.6));
	c = mix(c, fuego, smoothstep(0.12, 0.5, ardor));
	ALBEDO = UV.x > 0.5 ? tinta : c;
}
