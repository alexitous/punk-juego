shader_type spatial;
// Metal de la fruta Forja: acero oscuro a dos tonos que nace al rojo y se enfria. calor: 1 recien forjado, 0 frio.
render_mode unshaded, shadows_disabled;

uniform vec3 tinte : source_color = vec3(0.30, 0.29, 0.35);
uniform vec3 color_sombra : source_color = vec3(0.62, 0.58, 0.72);
uniform float metal = 1.0;
uniform float calor = 0.0;
uniform float brasa = 0.0;     // 1: pieza siempre encendida (juntas, bocas de fuego)
uniform vec3 hacia_luz = vec3(-0.42, 0.58, 0.70);
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 l = normalize(hacia_luz);
	float d = dot(n, l);
	vec3 c = mix(tinte * color_sombra, tinte, smoothstep(0.03, 0.09, d));
	float nh = dot(n, normalize(l + VIEW));
	c = mix(c, tinte + 0.30, metal * smoothstep(0.86, 0.88, nh));
	c = mix(c, vec3(0.95, 0.94, 0.90), metal * smoothstep(0.965, 0.975, nh));
	// el rojo se retira en manchas, no de golpe
	float mancha = 0.5 + 0.5 * sin(local.x * 61.0 + sin(local.y * 43.0) * 1.7) * cos(local.y * 37.0 + local.z * 53.0);
	float q = clamp(max(calor * 1.5 - mancha * 0.5, brasa * (0.85 + 0.15 * sin(TIME * 7.0))), 0.0, 1.0);
	float canto = pow(1.0 - abs(dot(n, VIEW)), 1.6);
	vec3 fuego = mix(vec3(0.86, 0.17, 0.05), vec3(1.0, 0.56, 0.10), smoothstep(0.35, 0.8, q));
	fuego = mix(fuego, vec3(1.0, 0.86, 0.36), smoothstep(0.75, 1.0, q) * (1.0 - canto));
	ALBEDO = mix(c, fuego, smoothstep(0.08, 0.45, q));
}
