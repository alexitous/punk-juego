shader_type spatial;
// Camino de la Centella: una cinta en zigzag por puntos dados. De pie es el rayo en que se convierte; tumbada, la quemadura del suelo.
// UV: punto del camino y lado. UV2.x: capa. Solo se ve de `cola` a `cabeza`, contadas en puntos.
render_mode unshaded, cull_disabled, shadows_disabled, world_vertex_coords;
#include "res://sombreadores/nimbo_cinta.gdshaderinc"

uniform vec3 nudos[8];
uniform float ultimo = 6.0;
uniform float cabeza = 0.0;
uniform float cola = 0.0;
uniform float ancho = 0.46;
uniform float suelo = 0.0;           // 1: tumbada en el suelo
uniform float seca = 0.0;            // 0..1: la quemadura se enfria y se cierra
uniform vec3 cuerpo : source_color = vec3(1.0, 0.80, 0.16);
uniform vec3 luz : source_color = vec3(1.0, 0.95, 0.60);
uniform vec3 negro : source_color = vec3(0.17, 0.13, 0.15);
uniform vec3 brasa : source_color = vec3(0.96, 0.52, 0.10);

varying float v_capa;

vec3 en(float x) {
	x = clamp(x, 0.0, ultimo);
	float i = min(floor(x), ultimo - 1.0);
	return mix(nudos[int(i)], nudos[int(i) + 1], x - i);
}

void vertex() {
	float capa = UV2.x;
	float e = length(MODEL_MATRIX[0].xyz);
	float x = clamp(UV.x, cola, cabeza);
	vec3 p = (MODEL_MATRIX * vec4(en(x), 1.0)).xyz;
	vec3 d1 = normalize((MODEL_MATRIX * vec4(en(x) - en(x - 0.02) + (en(x + 0.01) - en(x)) * 0.01, 0.0)).xyz + vec3(1e-7));
	vec3 d2 = normalize((MODEL_MATRIX * vec4(en(x + 0.02) - en(x) + (en(x) - en(x - 0.01)) * 0.01, 0.0)).xyz + vec3(1e-7));
	float lejos = distance(CAMERA_POSITION_WORLD, p);
	vec3 vista = suelo > 0.5 ? vec3(0.0, 1.0, 0.0) : (CAMERA_POSITION_WORLD - p) / max(lejos, 1e-4);
	float rel = clamp((x - cola) / max(cabeza - cola, 0.001), 0.0, 1.0);
	float g = grueso_tinta(lejos) * e;
	float w = ancho * 0.5 * e;
	if (suelo > 0.5) {
		// los bordes se quedan negros; el centro arde y se apaga
		w *= smoothstep(0.0, 0.12, rel) * (1.0 - 0.75 * smoothstep(0.86, 1.0, rel)) * (0.80 + 0.4 * azar(UV.x * 3.3 + UV.y));
		w *= capa < 0.5 ? 1.0 - smoothstep(0.55, 1.0, seca) : (capa < 1.5 ? 0.62 : 0.30) * (1.0 - smoothstep(0.0, capa < 1.5 ? 0.75 : 0.45, seca));
		p.y += (0.014 + capa * 0.004) * e;
	} else {
		w *= mix(0.12, 1.0, smoothstep(0.0, 0.55, rel)) * step(0.001, cabeza - cola);
		w = capa < 0.5 ? w + g * step(0.0001, w) : (capa < 1.5 ? w : w * 0.45);
		p += vista * delante(capa, lejos, ancho) * e;
	}
	VERTEX = p + costado(d1, d2, vista) * UV.y * w;
	v_capa = capa;
}

void fragment() {
	vec3 de_pie = v_capa < 0.5 ? tinta : (v_capa < 1.5 ? cuerpo : luz);
	vec3 quemado = v_capa < 0.5 ? negro : (v_capa < 1.5 ? mix(brasa, negro, smoothstep(0.35, 0.75, seca)) : mix(cuerpo, brasa, smoothstep(0.1, 0.4, seca)));
	ALBEDO = mix(de_pie, quemado, step(0.5, suelo));
}
