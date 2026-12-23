shader_type spatial;
// Trazos de velocidad de un manotazo: arcos alrededor del personaje que van de la cola a la cabeza y se afilan en las dos puntas.
// UV: x de la cola (0) a la cabeza (1), y -1..1 a lo ancho. COLOR: r radio / 6, g altura / 4, b medio ancho / 0.4, a 0 tinta y 1 lava.
render_mode unshaded, shadows_disabled, cull_disabled;

uniform float cabeza = 0.0;     // radianes desde el frente
uniform float cola = 1.0;
uniform float lado = 1.0;       // 1 sale por la derecha del personaje
uniform vec3 tinta : source_color = vec3(0.17, 0.115, 0.15);
uniform vec3 lava : source_color = vec3(1.0, 0.47, 0.10);

varying flat float v_lava;

void vertex() {
	float u = UV.x;
	float a = mix(cola + (COLOR.b - 0.3) * 0.5, cabeza, u);
	float r = COLOR.r * 6.0;
	float ancho = COLOR.b * 0.4 * sin(3.1416 * pow(u, 1.7)) * smoothstep(0.02, 0.30, abs(cola - cabeza));
	// el mismo columpio que lleva la mano: baja al pasar por delante
	float alto = COLOR.g * 4.0 - 0.75 + 0.63 * a * a;
	VERTEX = vec3(-sin(a) * r * lado, max(0.05, alto + UV.y * ancho), cos(a) * r);
	v_lava = COLOR.a;
}

void fragment() {
	ALBEDO = v_lava > 0.5 ? lava : tinta;
}
