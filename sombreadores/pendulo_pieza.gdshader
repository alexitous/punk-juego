shader_type spatial;
// Piezas de reloj: dos tonos con la luz pegada a la camara, como el personaje, pero con el color en los vertices.
// frio: 0 laton y acero, 1 parado en el tiempo (celeste). En un MultiMesh va en INSTANCE_CUSTOM.x, y el destello en .y
render_mode unshaded, shadows_disabled;

uniform vec3 color_sombra : source_color = vec3(0.62, 0.57, 0.72);
uniform vec3 celeste : source_color = vec3(0.62, 0.80, 0.96);
uniform float frio = 0.0;
uniform float destello = 0.0;
uniform vec3 hacia_luz = vec3(-0.42, 0.58, 0.70);
varying vec2 v_estado;

void vertex() {
	v_estado = vec2(max(frio, INSTANCE_CUSTOM.x), max(destello, INSTANCE_CUSTOM.y));
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 l = normalize(hacia_luz);
	vec3 base = mix(COLOR.rgb, celeste, v_estado.x * 0.88);
	vec3 c = mix(base * color_sombra, base, smoothstep(0.03, 0.09, dot(n, l)));
	float nh = dot(n, normalize(l + VIEW));
	c = mix(c, base + (1.0 - base) * 0.55, smoothstep(0.90, 0.92, nh));
	ALBEDO = mix(c, vec3(1.0, 0.93, 0.72), v_estado.y);
}
