shader_type spatial;
// Fogonazo del aplastamiento: estrella dibujada con borde de tinta, siempre de cara a la camara.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;

uniform float edad = 0.5;       // 0..1
uniform float talla = 1.35;     // metros de las puntas mas largas
uniform vec3 claro : source_color = vec3(1.0, 0.95, 0.62);
uniform vec3 vivo : source_color = vec3(1.0, 0.56, 0.08);
uniform vec3 tinta : source_color = vec3(0.20, 0.05, 0.04);

float azar(float n) {
	return fract(sin(n * 91.7 + 1.3) * 43758.5453);
}

void vertex() {
	// un poco hacia la camara, para que no la corte el cuerpo del enemigo
	vec4 c = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	float crece = 0.55 + 0.45 * (1.0 - pow(1.0 - clamp(edad * 2.2, 0.0, 1.0), 3.0));
	POSITION = PROJECTION_MATRIX * (c + vec4(VERTEX.xy * talla * crece, 0.45, 0.0));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	float n = 11.0;
	float g = (atan(p.y, p.x) / TAU + 0.5) * n;
	float i = floor(g);
	float pico = 1.0 - abs(fract(g) - 0.5) * 2.0;
	float punta = 0.62 + 0.36 * azar(i);
	float borde = mix(0.34, punta, pow(pico, 1.35));
	float w = fwidth(d) * 1.5 + 1e-4;
	float fuera = smoothstep(borde + w, borde, d);
	float medio = smoothstep(borde - 0.055 + w, borde - 0.055, d);
	float centro = smoothstep(borde * 0.62 + w, borde * 0.62, d);
	// se vacia desde el centro
	float hueco = smoothstep(0.45, 1.0, edad) * 1.05;
	float queda = smoothstep(hueco * borde - w, hueco * borde + w, d) + step(edad, 0.45);
	vec3 c = mix(tinta, vivo, medio);
	c = mix(c, claro, centro);
	ALBEDO = c;
	// al final se va entera: si no, queda el filo de tinta suelto
	ALPHA = fuera * clamp(queda, 0.0, 1.0) * 0.96 * (1.0 - smoothstep(0.62, 0.90, edad));
}
