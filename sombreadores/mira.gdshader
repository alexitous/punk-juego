shader_type spatial;
// Aro del suelo donde va a caer la bola: mide lo que alcanza la explosion. cae: 0 apuntando, de 0 a 1 mientras la bola vuela.
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix;

uniform float radio = 3.0;
uniform float lado = 7.4;        // lo que mide el plano
uniform float nace = 1.0;
uniform float cae = 0.0;
uniform float borra = 0.0;
uniform vec3 tinta : source_color = vec3(0.12, 0.05, 0.045);
uniform vec3 rojo : source_color = vec3(0.86, 0.24, 0.07);
uniform vec3 naranja : source_color = vec3(0.98, 0.52, 0.12);

// trazo de medio ancho m con borde de tinta: x cuanto pinta, y cuanto es tinta. De canto se ensancha para no perderse
vec2 trazo(float fuera, float m, float w) {
	m = max(m, w * 1.1);
	float t = m + max(0.035, w * 1.1);
	return vec2(smoothstep(t + w, t, fuera), smoothstep(m, m + w, fuera));
}

void fragment() {
	vec2 q = (UV - 0.5) * lado;
	float d = length(q);
	float w = max(length(vec2(dFdx(d), dFdy(d))), 0.0005);
	float a = atan(q.y, q.x);
	float r = radio * mix(0.35, 1.0, 1.0 - pow(1.0 - nace, 3.0));
	float mueve = TIME * (cae > 0.0 ? 2.2 : 0.7);
	// aro partido en ocho arcos
	float hueco = abs(fract((a + mueve) / TAU * 8.0) - 0.5) * TAU / 8.0 * r;     // metros hasta el centro del arco
	vec2 aro = trazo(max(abs(d - r + 0.07), hueco - 0.5 * TAU / 8.0 * r + 0.17), 0.07, w);
	vec3 c = mix(rojo, tinta, aro.y);
	float alfa = aro.x;
	// cuatro puas que senalan el centro
	float b = (fract((a - mueve * 0.6) / TAU * 4.0) - 0.5) * TAU / 4.0;
	float x = d * cos(b);
	float y = abs(d * sin(b));
	float dentro = max(x - r + 0.34, (y - (x - r + 0.95) * 0.42) * 0.92);
	vec2 pua = trazo(dentro, 0.0, w);
	c = mix(c, mix(naranja, tinta, pua.y), pua.x * step(alfa, 0.5));
	alfa = max(alfa, pua.x);
	// centro
	vec2 punto = trazo(d, 0.13, w);
	c = mix(c, mix(rojo, tinta, punto.y), punto.x);
	alfa = max(alfa, punto.x);
	// cuenta atras: un aro que se cierra segun se acerca la bola
	if (cae > 0.0) {
		vec2 cierra = trazo(abs(d - mix(r - 0.2, 0.2, cae)), 0.05, w);
		c = mix(c, mix(naranja, tinta, cierra.y), cierra.x * step(alfa, 0.5));
		alfa = max(alfa, cierra.x);
	}
	float fondo = step(d, r) * (0.10 + 0.16 * cae);
	c = mix(rojo, c, clamp(alfa * 1.5, 0.0, 1.0));
	ALBEDO = c;
	ALPHA = max(alfa * 0.95, fondo) * (1.0 - borra) * smoothstep(0.0, 0.25, nace);
}
