shader_type spatial;
// Suelo de cada barrio: dos texturas (empedrado, hierba, losas o tierra) con la sombra de las casas horneada y, encima, la de los personajes en tiempo real.
render_mode ambient_light_disabled, specular_disabled, fog_disabled;

uniform sampler2D suelo_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D suelo_b : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 metros = vec2(12.0, 8.0);                   // lo que mide cada una
uniform sampler2D luz : filter_linear, repeat_disable, hint_default_white;   // r sol, g oclusion, b cual de las dos
uniform vec4 zona = vec4(-36.0, -64.0, 64.0, 128.0);
uniform vec3 sombra = vec3(0.82, 0.83, 0.95);
uniform vec3 hueco = vec3(0.68, 0.69, 0.86);
uniform vec3 solea = vec3(1.0);                     // el color del sol: blanco en Nácar
uniform vec3 tinte = vec3(1.0);                     // de la primera textura: la hierba de Modorra es salvia
uniform vec3 aire_calle = vec3(0.74, 0.88, 0.97);
uniform vec3 aire_bosque = vec3(0.90, 0.98, 0.88);
uniform float mojada = 0.0;                              // 1 en las islas: de 0.62 a 1, la b dice lo mojada que esta la arena de la orilla
varying vec2 mundo;
varying float sol;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec3 l = texture(luz, (mundo - zona.xy) / zona.zw).rgb;
	vec3 c = mix(texture(suelo_a, mundo / metros.x).rgb * tinte, texture(suelo_b, mundo / metros.y).rgb, smoothstep(0.42, 0.58, l.b));
	c *= mix(vec3(1.0), vec3(0.80, 0.78, 0.80), mojada * smoothstep(0.74, 0.90, l.b));
	c *= mix(hueco, vec3(1.0), smoothstep(0.05, 0.95, l.g));
	sol = smoothstep(0.40, 0.60, l.r);
	float d = length(VERTEX);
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
