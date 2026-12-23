shader_type spatial;
// Salpicadura: cada gota vuela sola (CUSTOM0: direccion y rapidez; UV2: talla y turno), se estira al volar y se aplasta en el suelo.
render_mode unshaded, shadows_disabled;
#include "res://sombreadores/tinta_liquida.gdshaderinc"

uniform float t = 0.0;           // segundos
uniform float dura = 0.7;
uniform float fuerza = 4.0;      // m/s
uniform float talla = 1.0;
uniform float abre = 0.8;        // 0: todas hacia el mismo lado
uniform float cuantas = 1.0;     // parte de las gotas que salen
uniform vec3 hacia = vec3(0.0, 1.0, 0.0);
uniform float suelo = -1.0;      // altura del suelo respecto al origen
const float G = 13.0;

void vertex() {
	vec3 v0 = normalize(hacia + CUSTOM0.xyz * abre) * fuerza * CUSTOM0.w;
	float cae = (v0.y + sqrt(max(v0.y * v0.y - 2.0 * G * suelo, 0.0))) / G;
	float s = min(t, cae);
	vec3 c = v0 * s - vec3(0.0, 0.5 * G * s * s, 0.0);
	vec3 vel = v0 - vec3(0.0, G * s, 0.0);
	float posada = smoothstep(cae, cae + 0.05, t);
	float r = UV2.x * talla * smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.6, 1.0, t / dura)) * step(UV2.y, cuantas);
	vec3 y = -normalize(vel + vec3(0.0001, 0.0, 0.0));
	vec3 x = normalize(cross(y, vec3(0.31, 0.12, 0.94)));
	vec3 z = cross(x, y);
	float largo = 0.75 + min(length(vel) * 0.12, 0.9);
	vec3 n = NORMAL;
	vec3 p = VERTEX;
	vec3 vuela = (x * p.x + y * p.y * largo + z * p.z) * r / sqrt(largo);
	vec3 plana = vec3(p.x * 1.6, (p.y + 1.0) * 0.06, p.z * 1.6) * r;
	VERTEX = c + mix(vuela, plana, posada);
	NORMAL = normalize(mix(x * n.x + y * n.y + z * n.z, vec3(n.x * 0.5, 1.0, n.z * 0.5), posada));
}

void fragment() {
	ALBEDO = mojada(normalize(NORMAL), VIEW, 0.0);
}
