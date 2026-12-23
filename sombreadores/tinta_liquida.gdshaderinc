// Tinta viva: negro azulado, indigo donde da la luz y un reflejo lila de borde duro que la hace parecer mojada.
uniform vec3 negro : source_color = vec3(0.07, 0.07, 0.13);
uniform vec3 indigo : source_color = vec3(0.22, 0.20, 0.46);
uniform vec3 lila : source_color = vec3(0.66, 0.64, 0.96);
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable, hint_default_black;

// n y v en espacio de vista. veta: de -0.5 a 0.5, para que los cortes de luz sigan la pincelada
vec3 mojada(vec3 n, vec3 v, float veta) {
	vec3 l = normalize(vec3(-0.42, 0.58, 0.70));
	vec3 c = mix(negro, indigo, smoothstep(0.52, 0.56, dot(n, l) + veta * 0.95));
	float nh = dot(n, normalize(l + v));
	return mix(c, lila, smoothstep(0.955, 0.966, nh + veta * 0.10));
}

// ruido estirado a contraste completo
float contraste(float a) {
	return smoothstep(0.22, 0.78, a);
}
