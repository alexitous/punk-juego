shader_type spatial;
// Rayo del Prisma: cinta gruesa que siempre da la cara a la camara, a dos tonos y con borde de tinta; no brilla ni se transparenta.
// Cada instancia va del origen a su +Y. INSTANCE_CUSTOM: x medio ancho en metros, y desfase, z largo en metros, w 1 si acaba en punta.
render_mode unshaded, shadows_disabled, cull_disabled;

uniform vec3 fuera : source_color = vec3(0.90, 0.35, 0.72);
uniform vec3 faceta : source_color = vec3(0.62, 0.20, 0.66);
uniform vec3 dentro : source_color = vec3(1.0, 0.80, 0.94);
uniform vec3 tinta : source_color = vec3(0.05, 0.03, 0.06);
uniform float borde = 0.030;    // metros
uniform float reloj = 0.0;

varying float v_medio;
varying float v_fase;
varying float v_largo;

void vertex() {
	float largo = INSTANCE_CUSTOM.z;
	vec3 a = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 b = (MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 1.0)).xyz;
	vec3 p = mix(a, b, VERTEX.y);
	vec3 lado = cross(b - a, p);
	lado /= max(length(lado), 1e-4);
	// el filo va a tramos rectos que corren hacia el blanco, como un cristal que no para de crecer
	float d = VERTEX.y * largo;
	float onda = abs(fract(d * 0.31 - reloj * 4.0 + INSTANCE_CUSTOM.y) - 0.5) * 2.0;
	float m = INSTANCE_CUSTOM.x * (0.88 + 0.18 * onda);
	m *= mix(1.0, 1.0 - smoothstep(0.55, 1.0, VERTEX.y), INSTANCE_CUSTOM.w);
	m *= smoothstep(-0.10, 0.16, d);
	v_medio = m;
	v_largo = d;
	v_fase = INSTANCE_CUSTOM.y;
	p += lado * VERTEX.x * 2.0 * (m + borde * step(0.002, INSTANCE_CUSTOM.x));
	POSITION = PROJECTION_MATRIX * vec4(p, 1.0);
}

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0) * (v_medio + borde);   // metros desde el eje
	float f = fwidth(x) + 0.0005;
	// facetas inclinadas que corren
	float s = fract(v_largo * 1.5 - reloj * 9.0 + v_fase - x / max(v_medio, 0.01) * 0.42);
	vec3 c = mix(fuera, faceta, step(0.58, s));
	c = mix(c, dentro, 1.0 - smoothstep(v_medio * 0.42 - f, v_medio * 0.42 + f, x + (s > 0.58 ? v_medio * 0.16 : 0.0)));
	ALBEDO = mix(c, tinta, smoothstep(v_medio - f, v_medio + f, x));
}
