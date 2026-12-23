shader_type spatial;
// Huella de la explosion en el suelo: onda de polvo que llega justo hasta donde alcanza el dano, y mancha quemada que se borra.
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix;

uniform float edad = 0.0;
uniform float radio = 3.0;
uniform float lado = 9.0;        // lo que mide el plano
uniform float azar = 0.0;
uniform float dura = 1.7;
uniform vec3 tinta : source_color = vec3(0.10, 0.075, 0.07);
uniform vec3 polvo : source_color = vec3(0.71, 0.52, 0.36);
uniform vec3 brasa : source_color = vec3(0.90, 0.33, 0.08);

void fragment() {
	vec2 q = (UV - 0.5) * lado;
	float d = length(q);
	float w = fwidth(d);
	float a = atan(q.y, q.x) + azar;
	// quemado con puas hacia fuera
	float pua = 0.5 + 0.5 * sin(a * 9.0 + 1.6 * sin(a * 4.0));
	float hasta = radio * (0.36 + 0.30 * pua * pua) * smoothstep(0.0, 0.10, edad);
	float mancha = smoothstep(hasta + w, hasta - w, d);
	float viva = 1.0 - smoothstep(0.10, 0.45, edad);
	vec3 c = mix(tinta, brasa, viva * smoothstep(hasta * 0.55 - w, hasta * 0.55 + w, d));
	float alfa = mancha * 0.72 * (1.0 - smoothstep(dura * 0.55, dura, edad));
	// onda
	float s = clamp(edad / 0.36, 0.0, 1.0);
	float frente = radio * (1.0 - pow(1.0 - s, 2.4)) * (1.0 + 0.025 * sin(a * 11.0));
	float ancho = mix(0.75, 0.16, s) + w;
	float anillo = smoothstep(frente + w, frente, d) * smoothstep(frente - ancho - w, frente - ancho, d);
	float raya = max(smoothstep(0.05 + w * 1.5, 0.05, abs(d - frente)), smoothstep(0.03 + w * 1.5, 0.03, abs(d - frente + ancho)));
	float queda = 1.0 - smoothstep(0.30, 0.62, edad);
	c = mix(c, mix(polvo, tinta, raya), max(anillo, raya) * queda);
	alfa = max(alfa, max(anillo * 0.85, raya * 0.9) * queda);
	ALBEDO = c;
	ALPHA = alfa * step(d, lado * 0.5);
}
