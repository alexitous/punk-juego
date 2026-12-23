shader_type spatial;
// Marcas de la fruta Siesta en el suelo. tipo 0: sombra redonda de algo que va por el aire. tipo 1: cuenta atras del despertador, una esfera de
// reloj que se va llenando hasta el borde de lo que alcanza el timbrazo. La malla mide 2x2 y su escala es el radio
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform int tipo = 0;
uniform float avance = 0.0;
uniform float radio = 3.0;
uniform vec3 color : source_color = vec3(0.24, 0.22, 0.42);
uniform vec3 claro : source_color = vec3(0.64, 0.56, 0.90);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float w = fwidth(r) + 0.0008;
	if (tipo == 0) {
		ALBEDO = color;
		ALPHA = 0.36 * (1.0 - smoothstep(0.94 - w, 0.94, r));
	} else {
		float m = 1.0 / radio;            // un metro
		float a = fract(atan(p.x, -p.y) / 6.2831853 + 1.0);
		float lejos = abs(r - 0.955);
		float aro = 1.0 - smoothstep(0.050 * m, 0.050 * m + w, lejos);
		float borde = 1.0 - smoothstep(0.090 * m, 0.090 * m + w, lejos);
		float hora = abs(fract(a * 12.0 + 0.5) - 0.5) / 12.0 * 6.2831853 * r;
		float marca = (1.0 - smoothstep(0.05 * m, 0.05 * m + w, hora)) * step(0.80, r) * step(r, 0.92);
		float lleno = step(a, avance) * step(r, 0.955);
		float solido = max(borde, marca);
		ALBEDO = mix(mix(claro, color, lleno), mix(tinta, claro, aro), solido);
		ALPHA = max(solido * 0.95, step(r, 0.955) * mix(0.16, 0.40, lleno));
	}
}
