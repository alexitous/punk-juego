shader_type spatial;
// Trozo de la villa con heridas: el mismo dibujo que villa.gdshader y, encima, las de villa_heridas.gdshaderinc. Solo lo llevan los trozos heridos,
// de Heridas.aparta_trozo() a devuelve_trozo(): `discard` y las cuentas de mas no las paga nadie mientras no haya nada roto.
// UV, UV2 y CUSTOM0, como en villa.gdshader; CUSTOM0.z: capa + 64 * numero de pieza (0 si no se rompe).
render_mode unshaded, shadows_disabled, fog_disabled;

uniform sampler2DArray capas : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D luz : filter_linear, repeat_disable;
uniform vec3 sombra = vec3(0.80, 0.80, 0.93);      // la que echa otra cosa
uniform vec3 contraluz = vec3(0.90, 0.905, 0.98);   // la cara que no mira al sol
uniform vec3 hueco = vec3(0.70, 0.70, 0.87);
uniform vec3 tinta = vec3(0.42, 0.42, 0.60);
uniform vec3 aire_calle = vec3(0.74, 0.88, 0.97);
uniform vec3 aire_bosque = vec3(0.90, 0.98, 0.88);
uniform vec4 pared = vec4(0.0);    // con la camara metida en una pared: normal hacia la calle y distancia al origen
uniform vec4 pegado = vec4(0.0);   // xyz: por donde; w: cuanto, de 0 a 1
varying flat vec2 capa;
varying flat float pieza;
varying vec2 canto;
varying vec3 aire;
varying vec3 sitio;                // en el mundo, ya aplastado
varying float lejos;
varying float niebla;

#include "villa_heridas.gdshaderinc"

void vertex() {
	pieza = floor(CUSTOM0.z / 64.0);
	capa = vec2(CUSTOM0.z - 64.0 * pieza, CUSTOM0.w);
	canto = CUSTOM0.xy;
	sitio = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 d = sitio - CAMERA_POSITION_WORLD;
	float sale = dot(pared.xyz, sitio) - pared.w;
	vec3 mueve = pared.xyz * sale * pegado.w * step(-0.25, sale) * step(sale, 0.45) * (1.0 - smoothstep(5.0, 8.0, distance(sitio, pegado.xyz)));
	VERTEX -= mueve;   // los trozos no estan girados ni a escala
	sitio -= mueve;
	lejos = length(d);
	float bosque = smoothstep(-0.2, 0.5, d.z / lejos);
	aire = mix(aire_calle, aire_bosque, max(bosque, smoothstep(24.0, 40.0, d.y)));
	// en la arboleda la luz se come lo lejano y lo alto
	niebla = min(max(lejos - mix(24.0, 17.0, bosque), 0.0) * mix(0.006, 0.010, bosque), mix(0.45, 0.66, bosque));
	niebla = max(niebla, smoothstep(9.0, 46.0, d.y) * smoothstep(-0.7, 0.1, d.z / lejos));
}

void fragment() {
	// --- la pared sana, igual que en villa.gdshader
	vec3 c = texture(capas, vec3(UV, capa.x)).rgb * COLOR.rgb;
	vec2 l = texture(luz, UV2).rg;
	vec3 bano = mix(sombra, mix(contraluz, vec3(1.0), smoothstep(0.66, 0.84, l.r)), smoothstep(0.16, 0.34, l.r)) * mix(hueco, vec3(1.0), smoothstep(0.05, 0.95, l.g));
	c *= bano;
	vec2 b = min(canto, 1.0 - canto) / max(fwidth(canto), vec2(1e-5));
	float g = clamp(7.0 / lejos, 0.35, 1.3);
	c = mix(c, c * tinta, (1.0 - smoothstep(g - 0.3, g + 0.8, min(b.x, b.y))) * capa.y * clamp(1.25 - lejos * 0.016, 0.0, 1.0));
	// --- las heridas. Las derivadas, fuera de los condicionales: dentro no valen en GLES 3
	vec3 px = dFdx(sitio);
	vec3 py = dFdy(sitio);
	float pixel = lejos * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	if (pieza < 0.5 && !hiere(c, bano, smoothstep(0.66, 0.84, l.r), sitio, px, py, pixel, CAMERA_POSITION_WORLD)) {
		discard;
	}
	ALBEDO = mix(c, aire, niebla);
}
