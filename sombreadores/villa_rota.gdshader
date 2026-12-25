shader_type spatial;
// Trozo del pueblo con algo roto: el mismo dibujo que villa.gdshader y, encima, las heridas de sus paredes (villa_heridas.gdshaderinc) y las piezas sueltas de
// los objetos rotos (villa_piezas.gdshaderinc). Solo lo llevan los trozos que lo necesitan, de Heridas.aparta_trozo() a devuelve_trozo(): `discard` y las
// cuentas de mas no las paga nadie mientras no haya nada roto.
// UV, UV2 y CUSTOM0, como en villa.gdshader; CUSTOM0.z: capa + 64 * numero de pieza (0 si no se rompe).
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;      // las piezas sueltas se ven por los dos lados; lo demas, no

uniform sampler2DArray capas : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D luz : filter_linear, repeat_disable;
uniform vec3 sombra = vec3(0.80, 0.80, 0.93);      // la que echa otra cosa
uniform vec3 contraluz = vec3(0.90, 0.905, 0.98);   // la cara que no mira al sol
uniform vec3 solea = vec3(1.0);                     // el color del sol: blanco en Nácar
uniform vec3 hueco = vec3(0.70, 0.70, 0.87);
uniform vec3 tinta = vec3(0.42, 0.42, 0.60);
uniform vec3 aire_calle = vec3(0.74, 0.88, 0.97);
uniform vec3 aire_bosque = vec3(0.90, 0.98, 0.88);
uniform vec4 pared = vec4(0.0);    // con la camara metida en una pared: normal hacia la calle y distancia al origen
uniform vec4 pegado = vec4(0.0);   // xyz: por donde; w: cuanto, de 0 a 1
varying flat vec2 capa;
varying flat float pieza;
varying flat float suelta;         // 1 en las piezas de algo roto
varying flat float herible;        // 1 en lo que puede tener grietas y boquetes: lo que no se rompe, y las casas hasta que llegan al suelo
varying vec3 propia;               // de una casa que cae: su sol, su oclusion y cuanto valen frente a los del mapa de luz
varying vec3 corrida;              // lo que se ha movido desde donde estaba
varying vec2 canto;
varying vec3 aire;
varying vec3 sitio;                // en el mundo, ya aplastado
varying float lejos;
varying float niebla;

#include "villa_heridas.gdshaderinc"
#include "villa_piezas.gdshaderinc"

void vertex() {
	pieza = floor(CUSTOM0.z / 64.0);
	capa = vec2(CUSTOM0.z - 64.0 * pieza, CUSTOM0.w);
	canto = CUSTOM0.xy;
	suelta = 0.0;
	sitio = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	highp vec3 p = sitio;
	propia = vec3(0.0);
	int como = pieza > 0.5 ? pieza_suelta(p, NORMAL, pieza - 1.0, propia) : 2;      // los trozos no estan girados: la normal ya es la del mundo
	suelta = como == 1 || como > 2 ? 1.0 : 0.0;
	herible = como == 2 || como == 3 ? 1.0 : 0.0;
	corrida = p - sitio;
	if (suelta < 0.5) {
		float sale = dot(pared.xyz, sitio) - pared.w;
		p -= pared.xyz * sale * pegado.w * step(-0.25, sale) * step(sale, 0.45) * (1.0 - smoothstep(5.0, 8.0, distance(sitio, pegado.xyz)));
	}
	vec3 d = sitio - CAMERA_POSITION_WORLD;
	VERTEX += p - sitio;   // los trozos no estan girados ni a escala
	sitio = p;
	lejos = length(d);
	float bosque = smoothstep(-0.2, 0.5, d.z / lejos);
	aire = mix(aire_calle, aire_bosque, max(bosque, smoothstep(24.0, 40.0, d.y)));
	// en la arboleda la luz se come lo lejano y lo alto
	niebla = min(max(lejos - mix(24.0, 17.0, bosque), 0.0) * mix(0.006, 0.010, bosque), mix(0.45, 0.66, bosque));
	niebla = max(niebla, smoothstep(9.0, 46.0, d.y) * smoothstep(-0.7, 0.1, d.z / lejos));
}

void fragment() {
	// --- lo sano, igual que en villa.gdshader
	vec3 c = texture(capas, vec3(UV, capa.x)).rgb * COLOR.rgb;
	vec2 l = mix(texture(luz, UV2).rg, propia.xy, propia.z);
	vec3 bano = mix(sombra, mix(contraluz, solea, smoothstep(0.66, 0.84, l.r)), smoothstep(0.16, 0.34, l.r)) * mix(hueco, vec3(1.0), smoothstep(0.05, 0.95, l.g));
	c *= bano;
	if (!FRONT_FACING) {
		c *= vec3(0.72, 0.70, 0.78);
	}
	vec2 b = min(canto, 1.0 - canto) / max(fwidth(canto), vec2(1e-5));
	float g = clamp(7.0 / lejos, 0.35, 1.3);
	c = mix(c, c * tinta, (1.0 - smoothstep(g - 0.3, g + 0.8, min(b.x, b.y))) * capa.y * clamp(1.25 - lejos * 0.016, 0.0, 1.0));
	// --- las heridas
	float pixel = lejos * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	bool queda = FRONT_FACING || suelta > 0.5;
	if (queda && herible > 0.5) {
		queda = hiere(c, bano, smoothstep(0.66, 0.84, l.r), sitio - corrida, CAMERA_POSITION_WORLD - corrida, INV_VIEW_MATRIX[0].xyz, INV_VIEW_MATRIX[1].xyz, pixel);
	}
	if (!queda) {
		discard;
	}
	ALBEDO = mix(c, aire, niebla);
}
