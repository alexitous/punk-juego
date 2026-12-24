shader_type canvas_item;
// El trozo de mapa que rodea al jugador, en redondo y girado como la camara. Moverlo solo cambia tres numeros: no se repinta nada.

uniform sampler2D mapa : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 centro = vec2(0.5);        // donde esta el jugador en el mapa, de 0 a 1
uniform vec2 medio = vec2(0.2);         // cuanto mapa cabe del centro al borde
uniform vec2 giro = vec2(1.0, 0.0);     // coseno y seno
uniform vec4 tinta : source_color = vec4(0.06, 0.05, 0.06, 1.0);
uniform vec4 crema : source_color = vec4(0.96, 0.95, 0.91, 1.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float f = max(fwidth(r), 0.0005);
	vec2 q = vec2(p.x * giro.x - p.y * giro.y, p.x * giro.y + p.y * giro.x);
	vec3 c = texture(mapa, centro + q * medio).rgb;
	c *= 1.0 - 0.22 * smoothstep(0.72, 0.92, r);
	c = mix(c, tinta.rgb, smoothstep(0.900 - f, 0.900 + f, r));
	c = mix(c, crema.rgb, smoothstep(0.925 - f, 0.925 + f, r));
	c = mix(c, tinta.rgb, smoothstep(0.970 - f, 0.970 + f, r));
	COLOR = vec4(c, 1.0 - smoothstep(1.0 - 2.0 * f, 1.0, r));
}
