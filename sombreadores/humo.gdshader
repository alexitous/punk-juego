shader_type spatial;
// Bocanadas de humo de dibujo: cuadros de cara a la camara con una nube de siete circulos y su borde de tinta. Al final cada circulo mengua a su tiempo.
// Las mueve el sombreador. COLOR: velocidad de salida y talla. INSTANCE_CUSTOM: cuando nace, cuanto dura, azar y parte de su vida en que arde.
render_mode unshaded, cull_disabled, depth_draw_always, shadows_disabled, blend_mix;

uniform float reloj = 0.0;
uniform float freno = 3.0;       // lo que frena el aire, por segundo
uniform float sube = 0.5;        // metros por segundo
uniform float grosor = 0.011;
uniform vec3 tinta : source_color = vec3(0.07, 0.06, 0.07);
uniform vec3 crema : source_color = vec3(1.0, 0.86, 0.40);
uniform vec3 naranja : source_color = vec3(0.99, 0.50, 0.09);
uniform vec3 rojo : source_color = vec3(0.80, 0.17, 0.06);
uniform vec3 humo : source_color = vec3(0.55, 0.52, 0.52);
uniform vec3 humo_sombra : source_color = vec3(0.38, 0.35, 0.37);

varying vec2 v_q;
varying flat vec4 v_que;     // vida gastada, calor, azar, ancho del borde

float nube(vec2 q, float azar, float rompe) {
	float s = length(q) - 0.60 * (1.0 - clamp(rompe * 1.7 - 0.45, 0.0, 1.0));
	for (int i = 0; i < 6; i++) {
		float k = float(i);
		float a = k * 1.0472 + azar * 6.283;
		float m = clamp(rompe * 1.7 - 0.7 * fract(azar * 29.0 + k * 0.618), 0.0, 1.0);
		float r = (0.33 + 0.15 * fract(azar * 13.0 + k * 0.37)) * (1.0 - m);
		s = min(s, length(q - vec2(cos(a), sin(a)) * (0.52 + 0.30 * m)) - r);
	}
	return s;
}

void vertex() {
	float t = reloj - INSTANCE_CUSTOM.x;
	float u = t / max(INSTANCE_CUSTOM.y, 0.001);
	float talla = COLOR.a * mix(0.35, 1.0, 1.0 - exp(-t * 11.0)) * (1.0 + 0.35 * u);
	vec3 p = COLOR.xyz * (1.0 - exp(-freno * t)) / freno + vec3(0.0, sube * t, 0.0);
	float d = length((VIEW_MATRIX * MODEL_MATRIX * vec4(p, 1.0)).xyz);
	v_q = (UV - 0.5) * vec2(2.7, -2.7);
	p += (INV_VIEW_MATRIX[0].xyz * v_q.x + INV_VIEW_MATRIX[1].xyz * v_q.y) * talla;
	VERTEX = p * step(0.0, t) * step(u, 1.0);
	v_que = vec4(u, INSTANCE_CUSTOM.w > 0.0 ? 1.0 - u / INSTANCE_CUSTOM.w : -1.0, INSTANCE_CUSTOM.z, min(grosor * clamp(d / 3.6, 0.6, 4.0) / max(talla, 0.001), 0.17));
}

void fragment() {
	float rompe = smoothstep(0.42, 1.0, v_que.x);
	float s = nube(v_q, v_que.z, rompe);
	float w = fwidth(s);
	float alfa = smoothstep(w * 0.6, -w * 0.6, s);
	if (alfa < 0.05) {
		discard;
	}
	// la sombra es lo que deja al aire la misma nube corrida hacia la luz
	float luz = nube(v_q + vec2(0.15, -0.21), v_que.z, rompe) + 0.06;
	vec3 c = mix(humo, humo_sombra, smoothstep(-w, w, luz));
	// un rizo dentro
	vec2 r = v_q - vec2(0.10, -0.06);
	float a = atan(r.y, r.x) + 1.2;
	float rizo = abs(length(r) - 0.34) - 0.045 * smoothstep(1.5, 0.2, abs(a - 1.2));
	c = mix(c, humo_sombra * 0.42, smoothstep(w, -w, rizo) * step(rompe, 0.35));
	float q = clamp(v_que.y, -1.0, 1.0) * 1.3 - s * 1.5 - 0.75;
	c = mix(c, rojo, smoothstep(0.0, 0.05, q));
	c = mix(c, naranja, smoothstep(0.38, 0.43, q));
	c = mix(c, crema, smoothstep(0.85, 0.90, q));
	ALBEDO = mix(c, tinta, smoothstep(-v_que.w - w * 0.6, -v_que.w + w * 0.6, s));
	ALPHA = alfa;
}
