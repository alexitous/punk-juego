// Madera torneada de la fruta Gambito: ebano o marfil a dos tonos, con el brillo duro de lo pulido, filo granate y el contorno de tinta en la misma malla.
// COLOR: r filo granate, g la madera contraria, a 0 = cara del contorno. CUSTOM0: hacia donde crece el contorno.
// En un MultiMesh, INSTANCE_CUSTOM.x es lo claro de cada trozo e INSTANCE_CUSTOM.y si va de granate.
uniform vec3 ebano : source_color = vec3(0.27, 0.185, 0.20);
uniform vec3 ebano_sombra : source_color = vec3(0.155, 0.10, 0.125);
uniform vec3 ebano_brillo : source_color = vec3(0.66, 0.53, 0.53);
uniform vec3 marfil : source_color = vec3(0.975, 0.915, 0.765);
uniform vec3 marfil_sombra : source_color = vec3(0.79, 0.665, 0.54);
uniform vec3 marfil_brillo : source_color = vec3(1.0, 0.995, 0.95);
uniform vec3 granate : source_color = vec3(0.70, 0.11, 0.18);
uniform vec3 granate_sombra : source_color = vec3(0.44, 0.055, 0.12);
uniform vec3 granate_brillo : source_color = vec3(0.96, 0.52, 0.50);
uniform vec3 tinta : source_color = vec3(0.05, 0.03, 0.04);
uniform vec3 hacia_luz = vec3(-0.42, 0.58, 0.70);
uniform float claro = 0.0;         // 0 ebano, 1 marfil
uniform float grosor = 0.0065;     // contorno, en metros a 3,6 m de la camara
uniform float destello = 0.0;      // 0..1: fogonazo
#ifdef CLAREA
uniform float clarea = 0.0;        // 0..1: se vuelve una reja de puntos para que se vea al personaje que queda detras
#endif

varying flat float v_tinta;
varying flat vec2 v_color;
varying flat float v_claro;

void vertex() {
	v_tinta = 1.0 - step(0.5, COLOR.a);
	v_color = vec2(max(COLOR.r, INSTANCE_CUSTOM.y), COLOR.g);
	v_claro = clamp(claro + INSTANCE_CUSTOM.x, 0.0, 1.0);
	vec4 ojo = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 h = normalize(mat3(MODELVIEW_MATRIX) * CUSTOM0.xyz + vec3(1e-5));
	ojo.xyz += h * v_tinta * grosor * clamp(-ojo.z / 3.6, 0.55, 2.8);
	POSITION = PROJECTION_MATRIX * ojo;
}

void fragment() {
#ifdef CLAREA
	ivec2 px = ivec2(FRAGCOORD.xy);
	if (float((px.x + px.y * 2) % 5) < clarea * 4.0) {
		discard;
	}
#endif
	vec3 n = normalize(NORMAL);
	vec3 l = normalize(hacia_luz);
	float luz = smoothstep(0.03, 0.09, dot(n, l));
	float nh = dot(n, normalize(l + VIEW));
	float brillo = smoothstep(0.945, 0.957, nh);
	float c1 = mix(v_claro, 1.0 - v_claro, v_color.y);
	vec3 base = mix(ebano, marfil, c1);
	vec3 sombra = mix(ebano_sombra, marfil_sombra, c1);
	vec3 vivo = mix(ebano_brillo, marfil_brillo, c1);
	base = mix(base, granate, v_color.x);
	sombra = mix(sombra, granate_sombra, v_color.x);
	vivo = mix(vivo, granate_brillo, v_color.x);
	vec3 c = mix(mix(sombra, base, luz), vivo, brillo * luz);
	// el canto que da la espalda a la luz se enciende de granate: separa el ebano de su propia tinta
	float canto = smoothstep(0.66, 0.70, 1.0 - max(dot(n, VIEW), 0.0)) * (1.0 - luz);
	c = mix(c, mix(granate, marfil_sombra * 0.8, c1), canto * (1.0 - v_color.x) * 0.85);
	c = mix(c, vec3(1.0, 0.90, 0.80), destello * 0.75);
	ALBEDO = mix(c, tinta, v_tinta);
}
