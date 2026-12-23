shader_type spatial;
// Huella del muro en el suelo: linea del pie, resplandor a los dos lados y onda de choque al nacer.
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix;

uniform float curva = 5.0;
uniform float abre = 0.46;       // medio angulo del arco
uniform float grosor = 0.16;
uniform float edad = 1.0;
uniform float rompe = 0.0;
uniform float carga = 0.0;
uniform vec3 huella : source_color = vec3(0.10, 0.52, 0.47);
uniform vec3 dentro : source_color = vec3(0.45, 0.90, 0.72);
uniform vec3 miel : source_color = vec3(0.93, 0.52, 0.08);
varying vec2 punto;

void vertex() {
	punto = VERTEX.xz;
}

void fragment() {
	float nace = smoothstep(0.0, 0.22, edad);
	float a = clamp(atan(punto.x, punto.y + curva), -abre * nace, abre * nace);
	float d = length(punto - vec2(sin(a) * curva, cos(a) * curva - curva));
	float w = fwidth(d) * 1.2;
	float pie = grosor * 0.5 + 0.045;
	float linea = smoothstep(pie + w, pie, d);
	float halo = exp(-max(0.0, d - pie) * 2.6) * 0.42;
	vec3 c = mix(mix(dentro, miel, carga * 0.8), huella, linea);
	float al = max(linea * 0.80, halo);
	float s = clamp(edad / 0.42, 0.0, 1.0);
	float onda = smoothstep(0.16, 0.0, abs(d - 1.5 * (1.0 - pow(1.0 - s, 3.0)))) * (1.0 - s);
	c = mix(c, vec3(0.86, 1.0, 0.52), onda);
	ALBEDO = c;
	ALPHA = clamp(max(al * nace * (1.0 - rompe), onda * 0.9), 0.0, 1.0);
}
