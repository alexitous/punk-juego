shader_type spatial;
// Plano vacio con cuadricula de 1 m y lineas marcadas cada 5 m, para que se note el movimiento.
render_mode ambient_light_disabled, specular_disabled, fog_disabled;

uniform vec3 papel : source_color = vec3(0.90, 0.875, 0.82);
uniform vec3 linea_fina : source_color = vec3(0.80, 0.77, 0.71);
uniform vec3 linea_gruesa : source_color = vec3(0.62, 0.60, 0.57);
uniform vec3 sombra : source_color = vec3(0.66, 0.62, 0.68);
uniform vec3 horizonte : source_color = vec3(0.93, 0.91, 0.86);
uniform float niebla_desde = 16.0;
uniform float niebla_hasta = 95.0;
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float rejilla(vec2 p, float paso, float ancho) {
	vec2 q = p / paso;
	vec2 d = max(fwidth(q), vec2(1e-5));
	vec2 g = abs(fract(q - 0.5) - 0.5);
	vec2 a = 1.0 - smoothstep(vec2(ancho * 0.5 / paso), vec2(ancho * 0.5 / paso) + d * 1.2, g);
	a *= clamp(1.6 - d * 3.0, 0.0, 1.0);
	return max(a.x, a.y);
}

void fragment() {
	vec3 c = mix(papel, linea_fina, rejilla(mundo.xz, 1.0, 0.014));
	c = mix(c, linea_gruesa, rejilla(mundo.xz, 5.0, 0.034));
	// la niebla va aqui: con sombras, el modo Compatibilidad dibuja el suelo en dos pasadas y la sumaria dos veces
	float n = smoothstep(niebla_desde, niebla_hasta, length(VERTEX));
	ALBEDO = c * (1.0 - n);
	EMISSION = horizonte * n;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += mix(sombra, vec3(1.0), smoothstep(0.30, 0.70, ATTENUATION)) * LIGHT_COLOR / PI;
}
