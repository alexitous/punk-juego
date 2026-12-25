shader_type spatial;
// Suelo de un barrio con crateres: el mismo dibujo que villa_suelo.gdshader y, encima, lo de villa_crateres.gdshaderinc. Solo lo lleva mientras haya alguno
// (Heridas.aparta_trozo); sin ellos, el suelo de siempre no paga nada.
render_mode ambient_light_disabled, specular_disabled, fog_disabled;

uniform sampler2D suelo_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D suelo_b : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 metros = vec2(12.0, 8.0);                   // lo que mide cada una
uniform sampler2D luz : filter_linear, repeat_disable, hint_default_white;   // r sol, g oclusion, b cual de las dos
uniform vec4 zona = vec4(-36.0, -64.0, 64.0, 128.0);
uniform vec2 firme = vec2(1.0, 0.0);                     // 1 si esa textura es de piedra: sus crateres levantan losas
uniform vec3 sombra = vec3(0.82, 0.83, 0.95);
uniform vec3 hueco = vec3(0.68, 0.69, 0.86);
uniform vec3 solea = vec3(1.0);                     // el color del sol: blanco en Nácar
uniform vec3 tinte = vec3(1.0);                     // de la primera textura: la hierba de Modorra es salvia
uniform vec3 aire_calle = vec3(0.74, 0.88, 0.97);
uniform vec3 aire_bosque = vec3(0.90, 0.98, 0.88);
uniform float mojada = 0.0;                              // 1 en las islas: de 0.62 a 1, la b dice lo mojada que esta la arena de la orilla
varying vec2 mundo;
varying float sol;

#include "villa_crateres.gdshaderinc"

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float d = length(VERTEX);
	float pixel = d * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	// lo que se mueve ese punto del suelo al pasar al pixel de al lado y al de arriba. Con dFdx salian puntos negros al borde de los crateres
	vec3 mira = (vec3(mundo.x, 0.0, mundo.y) - CAMERA_POSITION_WORLD) / d;
	mira.y = min(mira.y, -0.01);
	vec2 dx = (INV_VIEW_MATRIX[0].xz - mira.xz * INV_VIEW_MATRIX[0].y / mira.y) * pixel;
	vec2 dy = (INV_VIEW_MATRIX[1].xz - mira.xz * INV_VIEW_MATRIX[1].y / mira.y) * pixel;
	float cual = smoothstep(0.42, 0.58, texture(luz, (mundo - zona.xy) / zona.zw).b);
	float piedra = mix(firme.x, firme.y, cual);
	Crater k = busca_crater(mundo, CAMERA_POSITION_WORLD, pixel * 1.6, piedra);
	vec3 l = texture(luz, (k.sitio - zona.xy) / zona.zw).rgb;
	vec3 c = mix(textureGrad(suelo_a, k.sitio / metros.x, dx / metros.x, dy / metros.x).rgb * tinte, textureGrad(suelo_b, k.sitio / metros.y, dx / metros.y, dy / metros.y).rgb, smoothstep(0.42, 0.58, l.b));
	c = pinta_crater(c, k, dx, dy, pixel, piedra);
	c *= mix(vec3(1.0), vec3(0.80, 0.78, 0.80), mojada * smoothstep(0.74, 0.90, l.b));
	c *= mix(hueco, vec3(1.0), smoothstep(0.05, 0.95, l.g));
	sol = smoothstep(0.40, 0.60, l.r);
	float bosque = smoothstep(18.0, 46.0, mundo.y);
	float n = min(max(d - 24.0, 0.0) * 0.006, 0.6);
	// la niebla va aqui: con sombras, el modo Compatibilidad dibuja el suelo en dos pasadas y la sumaria dos veces
	ALBEDO = c * (1.0 - n);
	EMISSION = mix(aire_calle, aire_bosque, bosque) * n;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += mix(sombra, solea, min(sol, smoothstep(0.30, 0.70, ATTENUATION))) * LIGHT_COLOR / PI;
}
