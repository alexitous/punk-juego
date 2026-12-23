shader_type spatial;
// Corona del picado: las celdas del suelo saltan hacia arriba cuando las alcanza la onda y vuelven a hundirse.
// CUSTOM0: centro de la celda (xy), distancia al golpe y numero al azar. UV: 1 en los costados, y altura (1 arriba).
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled, blend_mix;

uniform float edad = 9.0;
uniform float fuerza = 1.0;
uniform float radio = 3.0;
uniform float celda = 0.26;
uniform float veloz = 8.5;       // metros por segundo a los que corre la onda
uniform vec3 vidrio : source_color = vec3(0.33, 0.83, 0.74);
uniform vec3 canto : source_color = vec3(0.86, 1.0, 0.52);
uniform vec3 tinta : source_color = vec3(0.03, 0.25, 0.25);

varying vec2 v_p;
varying vec2 v_lado;
varying float v_hay;

void vertex() {
	vec2 c = CUSTOM0.xy;
	float d = CUSTOM0.z;
	float azar = CUSTOM0.w;
	float s = edad - d / veloz;
	float sube = 1.0 - pow(1.0 - clamp(s / 0.06, 0.0, 1.0), 2.0);
	float baja = smoothstep(0.05 + 0.03 * azar, 0.19 + 0.09 * azar, s);
	float pulso = sube * (1.0 - baja) * step(0.0, s);
	v_hay = pulso;
	v_p = (VERTEX.xz - c) / celda;
	v_lado = UV;
	float alto = (0.72 - 0.50 * d / radio) * (0.55 + 0.75 * azar) * (0.30 + 0.70 * fuerza) * pulso;
	// se abren hacia fuera como petalos
	vec2 fuera = c / max(d, 0.01);
	VERTEX.xz = c + (VERTEX.xz - c) * mix(0.55, 1.0, pulso) + fuera * VERTEX.y * alto * 0.42;
	VERTEX.y *= alto;
}

void fragment() {
	if (v_hay < 0.02) {
		discard;
	}
	vec2 a = abs(v_p);
	float d = max(a.x, a.x * 0.5 + a.y * 0.8660254) / 0.8660254;
	float w = fwidth(d) * 1.2;
	vec3 col = mix(vec3(0.72, 0.98, 0.88), vidrio, smoothstep(0.1, 0.7, d));
	col = mix(col, canto, smoothstep(0.68 - w, 0.68 + w, d));
	col = mix(col, tinta, smoothstep(0.90 - w, 0.90 + w, d));
	vec3 costado = mix(tinta, vidrio * 0.72, smoothstep(0.05, 0.85, v_lado.y));
	costado = mix(costado, canto, smoothstep(0.88, 0.92, v_lado.y));
	ALBEDO = mix(col, costado, v_lado.x);
	ALPHA = mix(0.86, 0.90, v_lado.x) * smoothstep(0.02, 0.22, v_hay);
}
