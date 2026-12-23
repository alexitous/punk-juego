shader_type spatial;
// Cuenta atras en el suelo: aro fino y doce rayas que se apagan una a una. INSTANCE_CUSTOM.x: lo que falta, de 1 a 0; .y: fuerza
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform vec3 aro : source_color = vec3(0.70, 0.53, 0.22);
uniform vec3 raya : source_color = vec3(0.25, 0.42, 0.66);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
varying vec2 v_cuenta;

void vertex() {
	v_cuenta = INSTANCE_CUSTOM.xy;
}

void fragment() {
	vec2 q = (UV * 2.0 - 1.0) * 1.1;
	float r = length(q);
	float f = fwidth(r) + 1e-5;
	float t = fract(atan(q.x, -q.y) / 6.2831853 + 1.0);
	float linea = abs(r - 0.95);
	float borde = smoothstep(0.052 + f, 0.052, linea);
	float cinta = smoothstep(0.026 + f, 0.026, linea);
	float k = fract(t * 12.0) - 0.5;
	float lado = abs(k / 12.0 * 6.2831853 * r);
	float viva = step((floor(t * 12.0) + 0.5) / 12.0, v_cuenta.x);
	float marca = smoothstep(0.075 + f, 0.075, lado) * smoothstep(0.13 + f, 0.13, abs(r - 0.70));
	float dentro = smoothstep(0.95, 0.95 - f, r);
	vec3 c = mix(raya, mix(tinta, aro, cinta), max(borde, 0.0));
	ALBEDO = c;
	ALPHA = max(max(borde, marca * viva), dentro * 0.10) * v_cuenta.y;
}
