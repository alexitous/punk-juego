shader_type spatial;
// Estrella de impacto de tebeo: puas desiguales, corazon amarillo, borde rojo y contorno de tinta. edad: 0 nace, 1 se ha ido.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float edad = 0.0;
uniform float giro = 0.0;
uniform vec3 corazon : source_color = vec3(1.0, 0.86, 0.38);
uniform vec3 medio : source_color = vec3(0.98, 0.50, 0.10);
uniform vec3 borde : source_color = vec3(0.70, 0.13, 0.05);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);

void vertex() {
	// siempre de cara, y un poco adelantada para no hundirse en el cuerpo
	vec4 c = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	float talla = length(MODEL_MATRIX[0].xyz);
	c.xyz += normalize(-c.xyz) * min(0.35, length(c.xyz) * 0.5);
	c.xy += VERTEX.xy * talla;
	POSITION = PROJECTION_MATRIX * c;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float puas = 11.0;
	float a = (atan(p.y, p.x) + giro) / TAU * puas;
	float cual = mod(floor(a), puas);
	float pico = 1.0 - abs(fract(a) - 0.5) * 2.0;             // 1 en el centro de cada pua
	float azar = fract(sin(cual * 12.9898 + 4.1) * 43758.5453);
	float hasta = 0.30 + (0.36 + 0.32 * azar) * pow(pico, 1.7);
	float r = length(p) / (0.55 + 0.45 * smoothstep(0.0, 0.35, edad));
	float f = r / hasta;                                        // 1 en el borde de la estrella
	float hueco = smoothstep(0.40, 1.15, edad);           // al morir se vacia desde el centro
	if (f > 1.0 || f < hueco) {
		discard;
	}
	vec3 c = f < 0.42 ? corazon : (f < 0.70 ? medio : borde);
	ALBEDO = f > 0.86 || (hueco > 0.02 && f < hueco + 0.10) ? tinta : c;
	ALPHA = 1.0;
}
