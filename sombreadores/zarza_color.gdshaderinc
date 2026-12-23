uniform vec3 hacia_luz = vec3(-0.42, 0.58, 0.70);
uniform vec3 color_sombra : source_color = vec3(0.66, 0.64, 0.74);
uniform float destello = 0.0;
varying vec3 v_color;

vec3 tonos(vec3 base, vec3 n, float claro) {
	float d = dot(n, normalize(hacia_luz));
	vec3 c = mix(base * color_sombra, base, smoothstep(0.04, 0.10, d));
	c = mix(c, base * 1.22 + 0.055, smoothstep(0.60, 0.65, d));
	return mix(c, vec3(1.0, 0.93, 0.70), claro * 0.75);
}
