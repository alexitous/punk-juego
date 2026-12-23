shader_type spatial;
// Estela de lo que vuela: cinta que mira siempre a la camara, ancha junto a la pieza y en punta por detras.
// La malla es una tira sin ancho a lo largo de -Y; UV.x: lado, UV.y: 0 en la pieza, 1 en la cola. INSTANCE_CUSTOM.x: fuerza
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, world_vertex_coords;

uniform vec3 color : source_color = vec3(0.25, 0.42, 0.66);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform float ancho = 0.17;
varying float v_fuerza;

void vertex() {
	vec3 eje = normalize(MODEL_MATRIX[1].xyz + vec3(0.0, 0.00001, 0.0));
	vec3 lado = normalize(cross(eje, CAMERA_POSITION_WORLD - VERTEX) + vec3(0.00001, 0.0, 0.0));
	VERTEX += lado * (UV.x - 0.5) * ancho;
	v_fuerza = INSTANCE_CUSTOM.x;
}

void fragment() {
	float medio = abs(UV.x - 0.5) * 2.0;
	float talle = (1.0 - UV.y) * min(1.0, UV.y * 9.0 + 0.45);
	float f = fwidth(medio) + 0.02;
	float dentro = smoothstep(talle, talle - f, medio);
	float borde = dentro - smoothstep(talle - 0.22, talle - 0.22 - f, medio);
	ALBEDO = mix(color, tinta, borde * 0.8);
	ALPHA = dentro * (0.85 - 0.45 * UV.y) * v_fuerza;
}
