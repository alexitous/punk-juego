shader_type spatial;
// Papelitos grandes: salen disparados, el aire los frena, caen aleteando, se quedan un rato en el suelo y encogen. Todo lo calcula la tarjeta.
// MODEL_MATRIX: [0] velocidad de salida; [1] talla, giro y caida; [2] suelo, retraso y rozamiento; [3] de donde salen.
// INSTANCE_CUSTOM: semilla, segundos que vive, forma (0 cuadrado, 1 redondo, 2 triangulo, 3 tira) y nada.
render_mode unshaded, shadows_disabled, cull_disabled;

uniform float reloj = 0.0;
uniform vec4 pared = vec4(0.0, 0.0, 0.0, 1000.0);   // hacia donde van y metros a los que los han parado
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
varying flat vec4 v_que;
varying flat vec3 v_color;
varying vec2 v_p;
varying float v_luz;

void vertex() {
	vec3 v0 = MODEL_MATRIX[0].xyz;
	vec3 dato = MODEL_MATRIX[1].xyz;
	vec3 otro = MODEL_MATRIX[2].xyz;
	float sem = INSTANCE_CUSTOM.x;
	float t = max(reloj - otro.y, 0.0);
	float k = otro.z;
	float va = (1.0 - exp(-k * t)) / max(k, 0.001);
	vec3 p = MODEL_MATRIX[3].xyz + v0 * va;
	p.y -= dato.z * (t - va);
	float libre = 1.0 - exp(-1.4 * t);
	p.x += sin(t * 4.3 + sem * 40.0) * 0.16 * libre;
	p.z += cos(t * 3.7 + sem * 57.0) * 0.16 * libre;
	p -= pared.xyz * max(0.0, dot(p - MODEL_MATRIX[3].xyz, pared.xyz) - pared.w * (0.75 + 0.25 * sem));
	float suelo = otro.x + 0.012 + 0.010 * sem;
	float tumba = 1.0 - smoothstep(0.0, 0.16, p.y - suelo);
	p.y = max(p.y, suelo);
	// gira alrededor de un eje suyo; en el suelo, plano
	float a = sem * 37.0 + t * dato.y;
	float b = sem * 91.0;
	vec3 e = normalize(vec3(sin(b), 0.6 * cos(b * 1.7), cos(b)));
	vec3 u = normalize(cross(e, vec3(0.0, 1.0, 0.13)));
	vec3 w = cross(e, u);
	vec3 y = u * cos(a) + w * sin(a);
	vec3 llano = vec3(sin(b), 0.0, cos(b));
	e = normalize(mix(e, vec3(cos(b), 0.0, -sin(b)), tumba));
	y = normalize(mix(y, llano, tumba));
	float vida = INSTANCE_CUSTOM.y;
	float talla = dato.x * smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(vida - 0.35, vida, t));
	talla *= step(0.0001, reloj - otro.y);
	vec2 q = VERTEX.xy * (INSTANCE_CUSTOM.z > 2.5 ? vec2(0.34, 1.9) : vec2(1.0));
	// la tira va rizada
	vec3 riza = INSTANCE_CUSTOM.z > 2.5 ? cross(e, y) * sin(q.y * 3.2) * 0.35 * (1.0 - tumba) : vec3(0.0);
	p += (e * q.x + y * q.y + riza) * talla;
	v_p = VERTEX.xy;
	v_que = INSTANCE_CUSTOM;
	v_color = COLOR.rgb;
	v_luz = 0.80 + 0.20 * abs(cross(e, y).y);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	float d;
	float ancho = 0.17;
	if (v_que.z < 0.5) {
		vec2 q = abs(v_p) - vec2(0.72, 0.92);
		d = max(q.x, q.y);
	} else if (v_que.z < 1.5) {
		d = length(v_p) - 0.92;
	} else if (v_que.z < 2.5) {
		d = max(abs(v_p.x) * 0.87 + v_p.y * 0.5, -v_p.y) - 0.50;
	} else {
		d = max((abs(v_p.x) - 0.96) * 0.34, (abs(v_p.y) - 0.97) * 1.9);
		ancho = 0.095;
	}
	if (d > 0.0) {
		discard;
	}
	ALBEDO = d > -ancho ? tinta : v_color * v_luz;
}
