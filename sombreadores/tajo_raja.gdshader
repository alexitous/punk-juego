shader_type spatial;
// La raja que deja un corte: un huso de tinta con el centro al rojo, siempre de cara a la camara y cruzado en el sentido del tajo.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix, skip_vertex_transform;

uniform float edad = 0.25;                      // 0 se abre, 1 cerrada
uniform vec3 hacia = vec3(1.0, 0.0, 0.0);       // direccion del tajo en el mundo
uniform vec2 talla = vec2(0.95, 0.13);          // metros
uniform float adelanta = 0.25;                  // se acerca a la camara para no quedar dentro del cuerpo
uniform vec3 tinta : source_color = vec3(0.07, 0.04, 0.045);
uniform vec3 naranja : source_color = vec3(0.98, 0.40, 0.07);
uniform vec3 amarillo : source_color = vec3(1.0, 0.86, 0.42);

void vertex() {
	float escala = length(MODEL_MATRIX[0].xyz);
	vec2 d = (VIEW_MATRIX * vec4(hacia, 0.0)).xy;
	d = length(d) > 0.05 ? normalize(d) : vec2(1.0, 0.0);
	vec3 c = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	c -= normalize(c) * adelanta * escala;
	// sale disparada en el sentido del corte
	vec2 p = VERTEX.xy * talla * escala;
	p.x += (edad - 0.3) * 0.30 * talla.x * escala;
	VERTEX = c + vec3(d * p.x + vec2(-d.y, d.x) * p.y, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float abre = smoothstep(0.0, 0.12, edad) * (1.0 - smoothstep(0.30, 1.0, edad));
	float ancho = pow(max(0.0, 1.0 - p.x * p.x), 1.35) * abre;
	float d = abs(p.y) / max(ancho, 0.001);
	float w = fwidth(p.y) / max(ancho, 0.02);
	vec3 c = mix(amarillo, naranja, smoothstep(0.26 - w, 0.26 + w, d));
	c = mix(c, tinta, smoothstep(0.50 - w, 0.50 + w, d));
	ALBEDO = c;
	ALPHA = (1.0 - smoothstep(1.0 - w, 1.0, d)) * step(0.004, ancho);
}
