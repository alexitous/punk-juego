shader_type spatial;
// Chorro de lava de la Mirada: cinta gorda que siempre da la cara a la camara, a tres tonos y con borde de tinta. Se comba un poco y le
// corren bultos hacia abajo. Cada instancia va del origen a su +Y y se aparta de la recta, a mitad de camino, lo que diga su +X.
// INSTANCE_CUSTOM: x medio ancho, y desfase, z largo en metros.
render_mode unshaded, shadows_disabled, cull_disabled;

uniform vec3 fuera : source_color = vec3(0.80, 0.20, 0.06);
uniform vec3 lava : source_color = vec3(1.0, 0.47, 0.10);
uniform vec3 dentro : source_color = vec3(1.0, 0.88, 0.40);
uniform vec3 tinta : source_color = vec3(0.05, 0.033, 0.045);
uniform float borde = 0.050;    // metros
uniform float reloj = 0.0;

varying float v_medio;
varying float v_d;
varying float v_fase;

// se abre nada mas salir y llega recto abajo
vec3 punto(vec3 a, vec3 b, float u, vec3 comba) {
	float k = pow(u, 0.62);
	return mix(a, b, u) + comba * 4.0 * k * (1.0 - k);
}

void vertex() {
	vec3 a = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 b = (MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 1.0)).xyz;
	vec3 comba = MODEL_MATRIX[0].xyz;
	float u = VERTEX.y;
	vec3 p = (VIEW_MATRIX * vec4(punto(a, b, u, comba), 1.0)).xyz;
	vec3 q = (VIEW_MATRIX * vec4(punto(a, b, u + 0.02, comba), 1.0)).xyz;
	vec3 lado = cross(q - p, p);
	lado /= max(length(lado), 1e-4);
	float d = u * INSTANCE_CUSTOM.z;
	float bulto = sin(d * 2.3 - reloj * 17.0 + INSTANCE_CUSTOM.y * 6.0);
	float m = INSTANCE_CUSTOM.x * (0.62 + 0.38 * smoothstep(0.0, 0.25, u) + 0.35 * smoothstep(0.75, 1.0, u)) * (1.0 + 0.17 * bulto);
	// sale por el ojo que se ve y pasa por delante de la cara: se acerca a la camara sin moverse en la pantalla
	float lejos = length(p);
	float hacia_aqui = min(2.3, lejos * 0.6) * (1.0 - smoothstep(0.45, 0.85, u));
	v_medio = m;
	v_d = d;
	v_fase = INSTANCE_CUSTOM.y;
	p += lado * VERTEX.x * 2.0 * (m + borde * step(0.002, INSTANCE_CUSTOM.x));
	POSITION = PROJECTION_MATRIX * vec4(p * (1.0 - hacia_aqui / lejos), 1.0);
}

void fragment() {
	float lejos = UV.x * 2.0 - 1.0;
	float x = abs(lejos) * (v_medio + borde);
	float f = fwidth(x) + 0.0005;
	float onda = sin(v_d * 3.1 - reloj * 26.0 + v_fase * 5.0 + lejos * 1.4);
	vec3 c = mix(lava, fuera, smoothstep(v_medio * 0.70 - f, v_medio * 0.70 + f, x + onda * v_medio * 0.10));
	c = mix(c, dentro, 1.0 - smoothstep(v_medio * 0.34 - f, v_medio * 0.34 + f, x - onda * v_medio * 0.13));
	ALBEDO = mix(c, tinta, smoothstep(v_medio - f, v_medio + f, x));
}
