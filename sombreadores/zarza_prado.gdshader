shader_type spatial;
// Hierba del Jardin: corro opaco de borde irregular que recibe la sombra de los personajes igual que el suelo.
render_mode ambient_light_disabled, specular_disabled, fog_disabled;

uniform float radio = 3.2;
uniform float lado = 7.4;          // metros que mide el plano
uniform float abre = 1.0;
uniform float seca = 0.0;
uniform vec3 clara : source_color = vec3(0.60, 0.72, 0.34);
uniform vec3 oscura : source_color = vec3(0.47, 0.63, 0.27);
uniform vec3 rastrojo : source_color = vec3(0.70, 0.60, 0.42);
uniform vec3 sombra : source_color = vec3(0.62, 0.62, 0.72);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);

void fragment() {
	vec2 p = (UV - 0.5) * lado;
	float r = length(p);
	float a = atan(p.y, p.x);
	float borde = radio * abre * (1.0 + 0.030 * sin(a * 13.0) + 0.022 * sin(a * 29.0 + 1.0) + 0.014 * sin(a * 53.0));
	if (r > borde) {
		discard;
	}
	float w = fwidth(r);
	float mancha = sin(p.x * 2.1 + sin(p.y * 1.7) * 1.5) * sin(p.y * 2.3 + sin(p.x * 1.4) * 1.3);
	vec3 c = mix(clara, oscura, smoothstep(0.10, 0.10 + w * 3.0, mancha));
	float filo = borde - r;
	c = mix(c * 0.72, c, smoothstep(0.30, 0.30 + w, filo + 0.10 * sin(a * 71.0)));
	c = mix(c, rastrojo * (0.85 + 0.15 * step(0.1, mancha)), seca);
	ALBEDO = mix(tinta, c, smoothstep(0.045, 0.045 + w, filo));
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += mix(sombra, vec3(1.0), smoothstep(0.30, 0.70, ATTENUATION)) * LIGHT_COLOR / PI;
}
