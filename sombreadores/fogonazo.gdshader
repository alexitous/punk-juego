shader_type spatial;
// Fogonazo de dibujo: estrella de puas con borde de tinta. UV.x: 0 en el centro, 1 en la punta. UV.y: 1 en la copia del reves (contorno).
render_mode unshaded, cull_back, shadows_disabled;

uniform float grosor = 0.0070;
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform vec3 crema : source_color = vec3(1.0, 0.93, 0.62);
uniform vec3 naranja : source_color = vec3(1.0, 0.58, 0.10);
uniform vec3 rojo : source_color = vec3(0.87, 0.21, 0.07);

void vertex() {
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float talla = max(length(MODEL_MATRIX[0].xyz), 0.0001);
	// la punta es muy aguda: hay que empujarla mas para que la tinta la rodee
	VERTEX += NORMAL * UV.y * grosor * clamp(d / 3.6, 0.6, 4.0) * mix(1.0, 4.0, UV.x) / talla;
}

void fragment() {
	vec3 c = mix(crema, naranja, smoothstep(0.30, 0.36, UV.x));
	c = mix(c, rojo, smoothstep(0.62, 0.68, UV.x));
	ALBEDO = mix(c, tinta, step(0.5, UV.y));
}
