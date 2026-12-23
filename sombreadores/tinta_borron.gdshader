shader_type spatial;
// Mancha de tinta en el suelo: borde irregular, gotas sueltas alrededor, reflejos de borde duro y ondas. Se seca encogiendo por los bordes.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
#include "res://sombreadores/tinta_liquida.gdshaderinc"

uniform float radio = 3.0;       // metros
uniform float semilla = 0.0;
uniform float nace = 1.0;        // 0..1: se extiende
uniform float seca = 0.0;        // 0..1: se retira
uniform float ondas = 0.0;       // 0..1: anillos que salen del centro
const float MARGEN = 1.35;       // el plano es mayor que la mancha para que quepan las gotas
const float SUELTAS = 11.0;
varying vec2 v_lado;             // direccion en el mundo desde el centro

void vertex() {
	v_lado = (MODEL_MATRIX * vec4(VERTEX.x, 0.0, VERTEX.z, 0.0)).xz;
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * MARGEN;    // en radios
	float r = length(p);
	vec2 d = p / max(r, 0.0001);
	float f = fwidth(r) + 0.0005;
	float lobulo = texture(ruido, d * 0.13 + semilla).r - 0.5;
	float diente = texture(ruido, d * 0.40 + semilla * 2.3).r - 0.5;
	float entero = (0.92 + 0.42 * lobulo + 0.17 * diente) * (1.0 - (1.0 - nace) * (1.0 - nace));
	// cada trozo de borde se retira a su ritmo
	float borde = entero * (1.0 - seca) - (0.34 * diente + 0.22 * lobulo + 0.10) * seca;
	float dentro = borde - r;
	float tapa = smoothstep(-f, f, dentro);
	// gotas sueltas
	float ang = atan(p.y, p.x) / 6.2831853 * SUELTAS + semilla * 5.0;
	float azar = fract(sin(mod(floor(ang), SUELTAS) * 12.9898 + semilla * 78.2) * 43758.5);
	float otro = fract(azar * 57.31);
	vec2 q = vec2((fract(ang) - 0.5) * 6.2831853 / SUELTAS * r, r - (1.05 + 0.20 * azar) * nace);
	float gota = (0.028 + 0.050 * otro) * smoothstep(0.5, 1.0, nace) * (1.0 - smoothstep(0.0, 0.7, seca)) - length(q);
	tapa = max(tapa, smoothstep(-f, f, gota));

	// tres tonos: negro, indigo y lila, como agua dibujada
	vec2 m = p * radio;
	float agua = texture(ruido, m * 0.085 + vec2(TIME * 0.013, semilla)).r + texture(ruido, m.yx * 0.13 - vec2(TIME * 0.017, semilla)).r - 1.0;
	float orilla = smoothstep(0.10, 0.34, dentro * radio);
	vec3 c = mix(negro, indigo, smoothstep(0.05, 0.05 + 0.02, agua * orilla));
	c = mix(c, lila, smoothstep(0.235, 0.25, agua * orilla));
	// el canto que da a la luz brilla: hace que se vea gruesa y no una sombra
	vec2 luz = normalize((INV_VIEW_MATRIX * vec4(-0.45, 0.0, -0.89, 0.0)).xz);
	float canto = dentro * radio;
	float ancho = 0.030 + 0.05 * max(0.0, dot(normalize(v_lado + 1e-5), luz) + diente * 1.4 - 0.15);
	c = mix(c, lila, smoothstep(0.035, 0.05, canto) * smoothstep(0.05 + ancho, 0.035 + ancho, canto) * step(0.032, ancho));
	// ondas
	float o = abs(fract(r * 2.4 - TIME * 1.3) - 0.5);
	float anillo = smoothstep(0.075, 0.05, o) * smoothstep(0.0, 0.12, dentro) * ondas * step(0.40, texture(ruido, d * 0.2 + vec2(TIME * 0.05, r * 0.3)).r);
	c = mix(c, lila, anillo);
	// al retirarse deja islas que tardan un poco mas
	float isla = texture(ruido, m * 0.27 + semilla).r - 0.60 - 0.42 * seca;
	float queda = smoothstep(0.0, 0.02, isla) * smoothstep(-f, f, entero - r) * step(0.001, seca);
	ALBEDO = c;
	ALPHA = max(tapa, queda);
}
