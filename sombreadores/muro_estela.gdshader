shader_type spatial;
// Lineas de velocidad detras del muro lanzado: trazos de tinta que siempre miran a la camara.
// VERTEX: de donde sale el trazo. UV.x: 0 junto al muro, 1 en la cola. UV.y: -1 y 1, los dos lados. UV2: largo y ancho.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix, skip_vertex_transform;

uniform float fuerza = 0.0;      // 0..1
uniform vec3 tinta : source_color = vec3(0.03, 0.25, 0.25);
uniform vec3 miel : source_color = vec3(0.93, 0.52, 0.08);
varying float v_tono;

void vertex() {
	vec3 atras = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, -1.0, 0.0)).xyz);
	vec3 p = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz + atras * UV.x * UV2.x * fuerza;
	vec3 lado = normalize(cross(atras, p) + vec3(0.0, 1e-5, 0.0));
	VERTEX = p + lado * UV.y * UV2.y * (1.0 - UV.x);
	NORMAL = vec3(0.0, 0.0, 1.0);
	v_tono = CUSTOM0.w;
}

void fragment() {
	ALBEDO = mix(tinta, miel, step(0.75, v_tono));
	ALPHA = (1.0 - UV.x) * 0.80 * fuerza * smoothstep(0.30, 1.30, length(VERTEX));
}
