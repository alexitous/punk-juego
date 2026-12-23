shader_type spatial;
// Casas, torres y arboles de la villa: acuarela por color de vertice, dos tonos de sombra horneados y linea fina de color.
// UV: textura. UV2: mapa de luz (r: 1 al sol, 0.5 de espaldas a el, 0 en la sombra de otra cosa; g: oclusion). CUSTOM0: xy distancia a los cantos de la cara (0 y 1 en el borde), z capa, w fuerza de la linea.
render_mode unshaded, shadows_disabled, fog_disabled;

uniform sampler2DArray capas : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D luz : filter_linear, repeat_disable;
uniform vec3 sombra = vec3(0.80, 0.80, 0.93);      // la que echa otra cosa
uniform vec3 contraluz = vec3(0.90, 0.905, 0.98);   // la cara que no mira al sol
uniform vec3 hueco = vec3(0.70, 0.70, 0.87);
uniform vec3 tinta = vec3(0.42, 0.42, 0.60);
uniform vec3 aire_calle = vec3(0.74, 0.88, 0.97);
uniform vec3 aire_bosque = vec3(0.90, 0.98, 0.88);
varying flat vec2 capa;
varying vec2 canto;
varying vec3 aire;
varying float lejos;
varying float niebla;

void vertex() {
	capa = CUSTOM0.zw;
	canto = CUSTOM0.xy;
	vec3 d = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
	lejos = length(d);
	float bosque = smoothstep(-0.2, 0.5, d.z / lejos);
	aire = mix(aire_calle, aire_bosque, max(bosque, smoothstep(24.0, 40.0, d.y)));
	// en la arboleda la luz se come lo lejano y lo alto
	niebla = min(max(lejos - mix(24.0, 17.0, bosque), 0.0) * mix(0.006, 0.010, bosque), mix(0.45, 0.66, bosque));
	niebla = max(niebla, smoothstep(9.0, 46.0, d.y) * smoothstep(-0.7, 0.1, d.z / lejos));
}

void fragment() {
	vec3 c = texture(capas, vec3(UV, capa.x)).rgb * COLOR.rgb;
	vec2 l = texture(luz, UV2).rg;
	c *= mix(sombra, mix(contraluz, vec3(1.0), smoothstep(0.66, 0.84, l.r)), smoothstep(0.16, 0.34, l.r)) * mix(hueco, vec3(1.0), smoothstep(0.05, 0.95, l.g));
	// linea a mano: grosor casi fijo en pantalla y mas suave cuanto mas lejos
	vec2 b = min(canto, 1.0 - canto) / max(fwidth(canto), vec2(1e-5));
	float g = clamp(7.0 / lejos, 0.35, 1.3);
	c = mix(c, c * tinta, (1.0 - smoothstep(g - 0.3, g + 0.8, min(b.x, b.y))) * capa.y * clamp(1.25 - lejos * 0.016, 0.0, 1.0));
	ALBEDO = mix(c, aire, niebla);
}
