shader_type spatial;
// Casillas que se encienden en el suelo: cada una salta de su centro, aguanta y se cierra. Opacas y con borde de tinta.
// INSTANCE_CUSTOM: x segundo en que sale, y segundo en que se va, z 0 ebano, 1 marfil, 2 granate (la amenazada), 3 hueca (al apuntar).
render_mode unshaded, shadows_disabled, cull_disabled;

uniform vec3 ebano : source_color = vec3(0.25, 0.17, 0.19);
uniform vec3 marfil : source_color = vec3(0.985, 0.94, 0.82);
uniform vec3 granate : source_color = vec3(0.76, 0.13, 0.20);
uniform vec3 tinta : source_color = vec3(0.05, 0.03, 0.04);
uniform float reloj = 0.0;
uniform float sale = 0.17;
uniform float hunde = 0.24;

varying flat vec3 v_fondo;
varying flat vec3 v_filo;
varying vec2 v_uv;
varying flat float v_medio;
varying flat float v_hueca;

void vertex() {
	float t = clamp((reloj - INSTANCE_CUSTOM.x) / sale, 0.0, 1.0);
	float b = clamp((reloj - INSTANCE_CUSTOM.y) / hunde, 0.0, 1.0);
	float q = 1.0 - t;
	float k = (1.0 - q * q * q + 0.14 * sin(t * 3.14159)) * (1.0 - b * b);
	VERTEX.xz *= max(k, 0.0) * step(0.001, t);
	v_uv = UV * 2.0 - 1.0;
	v_medio = length(MODEL_MATRIX[0].xyz) * 0.5;
	float z = INSTANCE_CUSTOM.z;
	v_hueca = step(2.5, z);
	vec3 fondo = mix(ebano, marfil, step(0.5, z));
	fondo = mix(fondo, granate, step(1.5, z));
	// recien encendida, un golpe de granate
	v_fondo = mix(fondo, granate, clamp(1.0 - (reloj - INSTANCE_CUSTOM.x) / 0.22, 0.0, 1.0) * 0.8);
	v_filo = mix(granate, marfil, step(1.5, z) - v_hueca);
}

void fragment() {
	// metros hasta el borde
	float d = (1.0 - max(abs(v_uv.x), abs(v_uv.y))) * v_medio;
	float f = fwidth(d) + 0.0005;
	float borde = 1.0 - smoothstep(0.035, 0.035 + f, d);
	float a = mix(0.055 + 0.035 * v_medio, 0.035, v_hueca);
	float raya = smoothstep(a, a + f, d) * (1.0 - smoothstep(a + 0.032, a + 0.032 + f, d));
	if (v_hueca > 0.5 && d > a + 0.075 + f) {
		discard;
	}
	raya = max(raya, v_hueca);
	vec3 c = mix(v_fondo, v_filo, raya * clamp(1.4 - f * 14.0, 0.0, 1.0));
	ALBEDO = mix(c, tinta, borde);
}
