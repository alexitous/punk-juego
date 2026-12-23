shader_type spatial;
// Tubos del canon giratorio: el mismo metal que forja, pero el calor del fuego entra por la boca y baja hacia el tambor.
render_mode unshaded, shadows_disabled;

uniform vec3 tinte : source_color = vec3(0.30, 0.29, 0.35);
uniform vec3 color_sombra : source_color = vec3(0.62, 0.58, 0.72);
uniform float metal = 1.0;
uniform float brasa = 0.0;
uniform float calor = 0.0;       // 1: recien forjado
uniform float fuego = 0.0;       // 1: a punto de recalentarse
uniform float prende = 1.0;      // lo que coge ese calor cada metal
uniform float largo = 0.54;
uniform vec3 rojo : source_color = vec3(0.80, 0.16, 0.06);
uniform vec3 naranja : source_color = vec3(1.0, 0.47, 0.08);
uniform vec3 crema : source_color = vec3(1.0, 0.86, 0.46);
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
	float mancha = 0.5 + 0.5 * sin(local.x * 61.0 + sin(local.y * 43.0) * 1.7) * cos(local.y * 37.0 + local.z * 53.0);
	float frente = clamp(local.y / largo, 0.0, 1.0) - 1.0 + fuego * 1.55;     // cuanto ha bajado el rojo por el tubo
	float q = clamp(max(calor * 1.5 - mancha * 0.5, min(frente, fuego * 1.1) * prende - mancha * 0.10), 0.0, 1.0);
	float canto = pow(1.0 - abs(dot(n, VIEW)), 1.6);
	vec3 f = mix(rojo, naranja, smoothstep(0.34, 0.62, q));
	f = mix(f, crema, smoothstep(0.80, 1.0, q) * smoothstep(0.35, 0.75, 1.0 - canto) * 0.8);
	f *= mix(vec3(0.74, 0.55, 0.50), vec3(1.0), smoothstep(0.03, 0.09, d));      // al rojo tambien se le ve el bulto
	ALBEDO = mix(c, f, smoothstep(0.06, 0.24, q));
}
