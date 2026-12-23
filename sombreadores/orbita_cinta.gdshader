shader_type spatial;
// Cintas curvas que dan siempre la cara a la camara: rastros de las lunas y lineas de gravedad. La malla son cuatro tiras sin forma;
// los puntos por los que pasa cada una llegan en `puntos` (en el mundo; w: medio ancho en metros).
// UV.x: de un lado a otro; UV.y: 0 la cabeza, 1 la cola. UV2.x: que tira; UV2.y: que punto.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, world_vertex_coords;

uniform vec4 puntos[64];
uniform vec3 colores[4] : source_color;
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform float opaco = 0.92;
varying flat vec3 v_color;
varying float v_ancho;

void vertex() {
	int t = int(UV2.x + 0.5) * 16;
	int i = int(UV2.y + 0.5);
	vec3 p = puntos[t + i].xyz;
	vec3 eje = puntos[t + max(i - 1, 0)].xyz - puntos[t + min(i + 1, 15)].xyz + vec3(0.0, 0.00001, 0.0);
	vec3 lado = cross(normalize(eje), normalize(CAMERA_POSITION_WORLD - p));
	lado /= max(length(lado), 0.15);
	v_ancho = puntos[t + i].w;
	VERTEX = p + lado * (UV.x - 0.5) * 2.0 * v_ancho;
	v_color = colores[int(UV2.x + 0.5)];
}

void fragment() {
	// el borde de tinta mide lo mismo a lo largo de toda la cinta
	float medio = abs(UV.x - 0.5) * 2.0;
	float x = (1.0 - medio) * v_ancho;
	float f = fwidth(x) + 0.0005;
	float tope = min(0.028, v_ancho * 0.42);
	float dentro = smoothstep(tope, tope + f, x);
	float clara = 1.0 - smoothstep(0.24, 0.24 + fwidth(medio) + 0.02, medio);
	vec3 c = mix(v_color, mix(v_color, vec3(1.0, 0.97, 0.86), 0.6), clara * (1.0 - UV.y));
	ALBEDO = mix(tinta, c, dentro);
	ALPHA = smoothstep(0.0, f, x) * opaco * step(0.002, v_ancho);
}
