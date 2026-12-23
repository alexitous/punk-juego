shader_type spatial;
// Trazos de viento dibujados a tinta: salen de las manos, se abren en cono, se curvan y acaban en un rizo. Todos en una sola malla.
// CUSTOM0: angulo a los lados, angulo hacia arriba, retraso y rizo (su signo dice hacia donde gira). UV: a lo largo y lado. UV2.x: capa.
render_mode unshaded, cull_disabled, shadows_disabled, world_vertex_coords;
#include "res://sombreadores/nimbo_cinta.gdshaderinc"

uniform float reloj = 0.0;          // segundos desde que empezo
uniform float corte = 1e6;          // cuando se solto: los trazos que ya han salido terminan su camino
uniform float ritmo = 1.45;         // trazos por segundo
uniform float alcance = 7.5;
uniform float ancho = 0.145;
uniform vec3 aire : source_color = vec3(0.90, 0.94, 0.98);
uniform vec3 nube : source_color = vec3(0.60, 0.68, 0.84);

const float RECTA = 0.58;           // parte del trazo antes del rizo
const float LARGO = 0.62;           // lo que ocupa el trazo visible

varying float v_capa;
varying float v_tono;

struct Trazo {
	vec3 o;
	vec3 d;
	vec3 e1;
	vec3 e2;
	float largo;
	float radio;
	float azar;
};

vec3 camino(float u, Trazo z) {
	float a = clamp(u / RECTA, 0.0, 1.0);
	vec3 p = z.o + z.d * z.largo * a + z.e2 * sin(a * 4.2 + z.azar * 6.28) * 0.20 * a * (1.0 - a) * 4.0 * z.radio;
	if (u > RECTA) {
		float v = (u - RECTA) / (1.0 - RECTA);
		float r = z.radio * (1.0 - 0.70 * v);
		float g = v * 7.6;
		p += z.e2 * z.radio + z.e1 * r * sin(g) - z.e2 * r * cos(g);
	}
	return p;
}

void vertex() {
	float capa = UV2.x;
	float e = length(MODEL_MATRIX[0].xyz);
	float vuelta = reloj * ritmo * (0.85 + 0.3 * azar(CUSTOM0.z * 7.0)) - CUSTOM0.z;
	float ciclo = floor(vuelta);
	float fase = vuelta - ciclo;
	float sale = (ciclo + CUSTOM0.z) / (ritmo * (0.85 + 0.3 * azar(CUSTOM0.z * 7.0)));
	float hay = step(0.0, ciclo) * step(sale, corte);
	Trazo z;
	z.azar = azar(CUSTOM0.z * 31.0 + ciclo * 3.7);
	float lado = CUSTOM0.x + (z.azar - 0.5) * 0.12;
	z.d = (MODEL_MATRIX[2].xyz * cos(lado) + MODEL_MATRIX[0].xyz * sin(lado)) / e * cos(CUSTOM0.y) + MODEL_MATRIX[1].xyz / e * sin(CUSTOM0.y);
	z.o = MODEL_MATRIX[3].xyz + z.d * 0.15 * e;
	z.largo = alcance * (0.62 + 0.26 * z.azar) * e;
	z.radio = abs(CUSTOM0.w) * e;
	vec3 fin = z.o + z.d * z.largo;
	vec3 mira = normalize(CAMERA_POSITION_WORLD - fin);
	z.e1 = normalize(z.d - mira * dot(z.d, mira) + INV_VIEW_MATRIX[1].xyz * 0.08);
	z.e2 = normalize(cross(mira, z.e1)) * sign(CUSTOM0.w);
	float cabeza = fase * (1.0 + LARGO);
	float u = clamp(cabeza - LARGO * (1.0 - UV.x), 0.0, 1.0);
	vec3 p = camino(u, z);
	float paso = 0.012;
	vec3 d1 = normalize(p - camino(max(u - paso, 0.0), z) + z.d * 1e-5);
	vec3 d2 = normalize(camino(min(u + paso, 1.0), z) - p + d1 * 1e-5);
	float lejos = distance(CAMERA_POSITION_WORLD, p);
	vec3 vista = (CAMERA_POSITION_WORLD - p) / max(lejos, 1e-4);
	// fino en las puntas y al salir de la mano; en el rizo se va cerrando
	float w = ancho * 0.5 * e * pow(max(sin(UV.x * PI), 0.0), 0.65) * mix(0.16, 1.0, smoothstep(0.0, 0.5, u)) * (1.0 - 0.55 * smoothstep(0.8, 1.0, u));
	w *= 1.0 - smoothstep(0.86, 1.0, fase);
	w = capa < 0.5 ? w + grueso_tinta(lejos) * e * 0.85 * smoothstep(0.0, 0.02, w / e) : w;
	p += costado(d1, d2, vista) * UV.y * w + vista * delante(capa, lejos, ancho) * e;
	VERTEX = hay > 0.5 ? p : MODEL_MATRIX[3].xyz;
	v_capa = capa;
	v_tono = step(0.62, fract(CUSTOM0.z * 13.0));
}

void fragment() {
	ALBEDO = v_capa < 0.5 ? tinta : mix(aire, nube, v_tono);
}
