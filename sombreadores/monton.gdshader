shader_type spatial;
// Los escombros de lo que se cae solo (Montones): el mismo dibujo que villa.gdshader, con la luz calculada en vez de horneada. Suben cuando las piezas llegan al suelo y se van
// al volver su casa. CUSTOM0: cantos, capa y linea. CUSTOM1: color; y de quien es ese color (0 suyo, 1 la pared de la casa, 2 su tejado) por 2, mas la oclusion.
// Por monton: color de la pared y, en a, su capa mas 16 veces el resto de dividir el objeto entre 128; color del tejado y, en a, el cociente.
render_mode unshaded, shadows_disabled, fog_disabled;

uniform sampler2DArray capas : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform highp sampler2D rotos : filter_nearest, repeat_disable;      // como en villa_piezas.gdshaderinc
uniform highp float reloj = 0.0;
uniform vec3 al_sol = vec3(-0.3263, 0.8480, 0.4176);
uniform vec3 contraluz = vec3(0.90, 0.905, 0.98);
uniform vec3 solea = vec3(1.0);
uniform vec3 hueco = vec3(0.70, 0.70, 0.87);
uniform vec3 tinta = vec3(0.42, 0.42, 0.60);
uniform vec3 aire_calle = vec3(0.74, 0.88, 0.97);
uniform vec3 aire_bosque = vec3(0.90, 0.98, 0.88);
varying flat vec2 capa;
varying vec2 canto;
varying vec2 luz;
varying vec3 color;
varying vec3 aire;
varying float lejos;
varying float niebla;

const int ROTOS_ANCHO = 512;
const int LADRI = 4;
const int CORT = 5;
const int HOJA = 6;
const int TABLA = 8;

void vertex() {
	int que = int(COLOR.a + 0.5);
	int suya = que % 16;
	bool en_pie = INSTANCE_CUSTOM.a > 99.0;      // Montones.EN_PIE: una casa de lejos, que no sube ni baja
	int o = en_pie ? 0 : (que / 16 + 128 * int(INSTANCE_CUSTOM.a + 0.5)) * 2;
	highp vec4 r = texelFetch(rotos, ivec2(o % ROTOS_ANCHO, o / ROTOS_ANCHO), 0);
	highp vec4 q = texelFetch(rotos, ivec2((o + 1) % ROTOS_ANCHO, (o + 1) / ROTOS_ANCHO), 0);
	highp float t = r.x > 0.0 ? reloj - r.x : 0.0;
	if (q.w > 0.0) {
		highp float w = clamp((reloj - q.w) / 1.8, 0.0, 1.0);
		t = 3.6 * (1.0 - w * w * (3.0 - 2.0 * w));
	}
	if (!en_pie) {
		VERTEX.y *= smoothstep(1.40, 2.35, t);
	}
	int de = int(CUSTOM1.a * 0.5);
	color = CUSTOM1.rgb * (de == 0 ? vec3(1.0) : de == 1 ? COLOR.rgb : INSTANCE_CUSTOM.rgb);
	int cual = int(CUSTOM0.z + 0.5);
	bool de_madera = suya == CORT || suya == HOJA || suya == TABLA;
	if (de == 1) {
		cual = suya == HOJA ? CORT : suya;
	} else if (cual == LADRI && de_madera) {
		cual = suya == TABLA ? TABLA : CORT;
	}
	capa = vec2(float(cual), CUSTOM0.w);
	canto = CUSTOM0.xy;
	mat3 m = mat3(MODEL_MATRIX);
	vec3 n = normalize(m * (NORMAL / max(vec3(dot(m[0], m[0]), dot(m[1], m[1]), dot(m[2], m[2])), vec3(1e-4))));
	luz = vec2(0.5 + 0.5 * clamp(0.42 + 2.6 * dot(n, al_sol), 0.0, 1.0), CUSTOM1.a - 2.0 * float(de));
	vec3 d = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
	lejos = length(d);
	float bosque = smoothstep(-0.2, 0.5, d.z / lejos);
	aire = mix(aire_calle, aire_bosque, bosque);
	niebla = min(max(lejos - mix(24.0, 17.0, bosque), 0.0) * mix(0.006, 0.010, bosque), mix(0.45, 0.66, bosque));
}

void fragment() {
	vec3 c = texture(capas, vec3(UV, capa.x)).rgb * color;
	c *= mix(contraluz, solea, smoothstep(0.66, 0.84, luz.x)) * mix(hueco, vec3(1.0), smoothstep(0.05, 0.95, luz.y));
	vec2 b = min(canto, 1.0 - canto) / max(fwidth(canto), vec2(1e-5));
	float g = clamp(7.0 / lejos, 0.35, 1.3);
	c = mix(c, c * tinta, (1.0 - smoothstep(g - 0.3, g + 0.8, min(b.x, b.y))) * capa.y * clamp(1.25 - lejos * 0.016, 0.0, 1.0));
	ALBEDO = mix(c, aire, niebla);
}
