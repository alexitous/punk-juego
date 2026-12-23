shader_type spatial;
// Marca de la barrera en el suelo: aro, resplandor interior y onda de choque al aparecer.
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix;

uniform float radio = 2.0;
uniform float edad = 1.0;
uniform float rompe = 0.0;
uniform vec3 aro : source_color = vec3(0.10, 0.52, 0.47);
uniform vec3 dentro : source_color = vec3(0.45, 0.90, 0.72);

void fragment() {
	float d = length(UV - 0.5) * 8.0;
	float w = fwidth(d) * 1.2;
	float nace = smoothstep(0.0, 0.22, edad);
	float linea = smoothstep(0.045 + w, 0.045, abs(d - radio * nace));
	float relleno = smoothstep(radio * nace, radio * nace - 0.7, d);
	float a = max(linea * 0.85, (1.0 - relleno) * step(d, radio * nace) * 0.40 + step(d, radio * nace) * 0.09);
	vec3 c = mix(dentro, aro, linea);
	float s = clamp(edad / 0.42, 0.0, 1.0);
	float onda = smoothstep(0.16, 0.0, abs(d - (radio + 1.7 * (1.0 - pow(1.0 - s, 3.0))))) * (1.0 - s);
	c = mix(c, vec3(0.86, 1.0, 0.52), onda);
	ALBEDO = c;
	ALPHA = clamp(max(a * (1.0 - rompe), onda * 0.9), 0.0, 1.0);
}
