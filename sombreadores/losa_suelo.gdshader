shader_type spatial;
// Huella de una losa en el suelo: linea del pie, resplandor a los dos lados y onda al nacer.
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix;

uniform float lado = 3.4;
uniform float edad = 1.0;
uniform float rompe = 0.0;
uniform vec3 huella : source_color = vec3(0.10, 0.52, 0.47);
uniform vec3 dentro : source_color = vec3(0.45, 0.90, 0.72);
varying vec2 punto;

void vertex() {
	punto = VERTEX.xz;
}

void fragment() {
	float nace = smoothstep(0.0, 0.10, edad);
	float d = length(vec2(max(0.0, abs(punto.x) - lado * 0.5 * nace), punto.y));
	float w = fwidth(d) * 1.2 + 0.0005;
	float linea = 1.0 - smoothstep(0.10, 0.10 + w, d);
	float halo = exp(-max(0.0, d - 0.10) * 2.8) * 0.42;
	float s = clamp(edad / 0.36, 0.0, 1.0);
	float abre = 1.2 * (1.0 - pow(max(0.0, 1.0 - s), 3.0));
	float onda = (1.0 - smoothstep(0.0, 0.14, abs(d - abre))) * (1.0 - s);
	ALBEDO = mix(mix(dentro, huella, linea), vec3(0.86, 1.0, 0.52), onda);
	ALPHA = clamp(max(max(linea * 0.80, halo) * nace * (1.0 - rompe), onda * 0.9), 0.0, 1.0);
}
