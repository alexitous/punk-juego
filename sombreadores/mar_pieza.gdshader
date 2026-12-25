shader_type spatial;
// Todo lo macizo del mar (islas, barco, velas, gaviotas): color de vertice, dos tonos segun le de el sol, linea fina de su mismo color y el aire que se come lo lejano.
// UV: lo lejos que queda el punto de los cantos de su cara (0 y 1 en el borde). UV2.x: fuerza de la linea; UV2.y: metros que sube y baja al aletear, a destiempo segun COLOR.a.
render_mode unshaded, shadows_disabled, fog_disabled;

uniform vec3 sol = vec3(-0.326, 0.848, 0.418);      // hacia el sol, como la luz de la escena
uniform vec3 sombra = vec3(0.79, 0.78, 0.93);
uniform vec3 tinta = vec3(0.42, 0.42, 0.60);
uniform vec3 aire = vec3(0.74, 0.90, 0.97);
uniform float espesor = 2600.0;                     // metros a los que el aire se ha comido casi dos tercios
uniform float claro = 60.0;                         // y hasta los que no se nota
uniform float tope = 0.86;                          // lo que puede llegar a comerse
uniform float nublado = 0.0;                        // con un chubasco encima, 1
varying float luz;
varying float lejos;
varying float niebla;

void vertex() {
	VERTEX.y += UV2.y * sin(TIME * 7.5 + COLOR.a * 6.28);
	lejos = distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	luz = dot(normalize(mat3(MODEL_MATRIX) * NORMAL), sol);
	niebla = min(1.0 - exp(-max(lejos - claro, 0.0) / espesor), tope);
}

void fragment() {
	vec3 c = COLOR.rgb;
	c *= mix(sombra, vec3(1.0), smoothstep(0.02, 0.10, luz));
	c = mix(c, min(c * 1.06, vec3(1.0)), smoothstep(0.60, 0.70, luz));
	vec2 b = min(UV, 1.0 - UV) / max(fwidth(UV), vec2(1e-5));
	float g = clamp(9.0 / lejos, 0.35, 1.3);
	c = mix(c, c * tinta, (1.0 - smoothstep(g - 0.3, g + 0.8, min(b.x, b.y))) * UV2.x * clamp(1.15 - lejos * 0.0011, 0.0, 1.0));
	c *= mix(vec3(1.0), vec3(0.82, 0.86, 0.94), nublado);
	ALBEDO = mix(c, aire, niebla);
}
