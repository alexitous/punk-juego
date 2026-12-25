shader_type spatial;
// Linea de punteria de los marines: rayas que corren hacia el blanco; al fijarse, entera y encendida.
render_mode unshaded, cull_back, shadows_disabled, depth_draw_never, blend_mix;

uniform float largo = 8.0;     // metros
uniform float sale = 1.0;      // 0..1: hasta donde ha llegado
uniform float fija = 0.0;      // 0 sigue al blanco, 1 ya no se mueve
uniform vec3 busca = vec3(0.74, 0.08, 0.12);      // de que color mientras lo sigue, y cuando se fija
uniform vec3 clava = vec3(1.0, 0.30, 0.08);
varying float v_metros;

void vertex() {
	v_metros = (0.5 - VERTEX.z) * largo;   // de la boca del fusil al blanco
}

void fragment() {
	float raya = max(step(fract(v_metros * 1.7 - TIME * 2.4), 0.60), fija);
	ALBEDO = mix(busca, clava, fija);
	ALPHA = mix(0.62, 0.96, fija) * raya * step(v_metros, largo * sale);
}
