shader_type spatial;
// Baldosa hexagonal de vidrio. INSTANCE_CUSTOM: edad, rotura, aviso (0..1) y segundos desde la ultima pisada.
// Rotura: de 0 a 1 se cae a trozos; de 1 a 2 estalla contra el suelo.
// CUSTOM0: centro del trozo y numero al azar. UV: 1 en los costados, y altura (1 arriba).
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, blend_mix;

uniform vec3 vidrio : source_color = vec3(0.33, 0.83, 0.74);
uniform vec3 canto : source_color = vec3(0.86, 1.0, 0.52);
uniform vec3 tinta : source_color = vec3(0.03, 0.25, 0.25);
uniform vec3 alerta : source_color = vec3(1.0, 0.52, 0.10);

const float APOTEMA = 0.8660254;
const float NUCLEO = 0.46;

varying vec2 v_p;       // sitio en la baldosa entera, de radio 1
varying vec2 v_lado;
varying vec4 v_dato;
varying vec3 v_mundo;
varying float v_roto;

vec3 gira(vec3 p, vec3 eje, float a) {
	return p * cos(a) + cross(eje, p) * sin(a) + eje * dot(eje, p) * (1.0 - cos(a));
}

void vertex() {
	v_dato = INSTANCE_CUSTOM;
	v_p = VERTEX.xz;
	v_lado = UV;
	// nace con un rebote: se pasa de tamano y vuelve
	float talla = 1.0 - exp(-15.0 * v_dato.x) * cos(27.0 * v_dato.x);
	// rotura: cada trozo se separa, gira, cae y mengua
	float azar = CUSTOM0.w;
	vec3 c = CUSTOM0.xyz;
	vec3 eje = normalize(vec3(c.z + 0.15, 0.25, -c.x));
	float r = clamp(v_dato.y * 1.45 - azar * 0.45, 0.0, 1.0);
	if (v_dato.y >= 1.0) {
		r = v_dato.y - 1.0;
		vec3 q = gira(VERTEX - c, eje, r * (azar > 0.5 ? 7.0 : 5.0)) * (1.0 - r * r * r) * 0.9;
		VERTEX = c * (1.0 + (3.0 + 1.6 * azar) * r) + q;
		VERTEX.y += (5.2 + 2.4 * azar) * r - 6.4 * r * r;
		r *= r;
	} else {
		vec3 q = gira(VERTEX - c, eje, r * (azar > 0.5 ? 3.0 : -2.3)) * (1.0 - r * r);
		VERTEX = (c * (1.0 + 0.60 * r) + q) * talla;
		VERTEX.y -= r * r * 1.7;
	}
	v_roto = r;
	// cede un poco con el peso de la pisada
	VERTEX.y -= 0.075 * exp(-9.0 * v_dato.w) * sin(min(v_dato.w, 1.0) * 21.0) * (1.0 - r);
	v_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 a = abs(v_p);
	float d = max(a.x, a.x * 0.5 + a.y * APOTEMA) / APOTEMA;     // 1 en el borde
	float w = fwidth(d) * 1.1;
	float fuera = smoothstep(NUCLEO - w, NUCLEO + w, d);
	// cada faceta recibe la luz de una manera
	vec2 s = sign(v_p);
	vec2 n = a.x > a.x * 0.5 + a.y * APOTEMA ? vec2(s.x, 0.0) : vec2(s.x * 0.5, s.y * APOTEMA);
	float faceta = dot(n, vec2(-0.48, 0.88));
	vec3 col = vidrio * (1.0 + 0.15 * faceta * fuera);
	col = mix(col, vec3(0.80, 1.0, 0.93), 0.38 * (1.0 - fuera));
	float alfa = mix(0.54, 0.66, fuera);
	// reflejo de cristal: dos franjas inclinadas
	float f = fract(dot(v_mundo, vec3(0.80, 0.35, 0.62)) * 0.95 + dot(VIEW.xy, vec2(0.45, 0.60)));
	float brillo = step(0.72, f) * step(f, 0.86) + step(0.90, f) * step(f, 0.935);
	col = mix(col, vec3(0.97, 1.0, 0.98), brillo * 0.55);
	// juntas entre las facetas
	float junta = min(a.x, abs(a.x * 0.5 - a.y * APOTEMA));
	float linea = max(1.0 - smoothstep(0.020, 0.020 + w, abs(d - NUCLEO)), (1.0 - smoothstep(0.014, 0.014 + w, junta)) * fuera);
	col = mix(col, canto, linea * 0.85);
	alfa = max(alfa, linea * 0.85);
	// la pisada: fogonazo calido y una onda oscura que corre hasta el borde
	float t = v_dato.w;
	float o = (d - t * 4.6) / 0.17;
	float onda = exp(-o * o) * (1.0 - smoothstep(0.12, 0.30, t));
	col = mix(col, vec3(0.04, 0.50, 0.47), onda * 0.75);
	alfa = max(alfa, onda * 0.85);
	float luz = exp(-t * 11.0) * (1.0 - smoothstep(0.25, 0.85, d));
	col = mix(col, vec3(1.0, 0.95, 0.50), luz * 0.85);
	alfa = max(alfa, luz * 0.9);
	// canto lima y contorno de tinta
	float borde = smoothstep(0.835 - w, 0.835 + w, d);
	col = mix(col, canto, borde);
	alfa = mix(alfa, 0.96, borde);
	float raya = smoothstep(0.935 - w, 0.935 + w, d);
	col = mix(col, tinta, raya);
	// costados: vidrio oscuro con el filo de abajo en tinta
	vec3 costado = mix(tinta, vidrio * 0.62, smoothstep(0.22, 0.36, v_lado.y));
	costado = mix(costado, canto * 0.92, smoothstep(0.74, 0.80, v_lado.y) * (1.0 - smoothstep(0.90, 0.95, v_lado.y)));
	col = mix(col, costado, v_lado.x);
	alfa = mix(alfa, 0.94, v_lado.x);
	// se acaba el tiempo: naranja
	float av = v_dato.z;
	vec3 calido = mix(alerta, vec3(0.62, 0.16, 0.02), max(raya, v_lado.x * 0.6));
	calido = mix(calido, vec3(1.0, 0.86, 0.42), borde * (1.0 - raya) * (1.0 - v_lado.x));
	col = mix(col, calido, av * 0.92);
	alfa = max(alfa, av * 0.86);
	ALBEDO = col;
	ALPHA = alfa * (1.0 - v_roto * v_roto);
}
