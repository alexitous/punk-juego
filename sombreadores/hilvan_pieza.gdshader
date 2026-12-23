shader_type spatial;
// Piezas de costura: acero, laton, hilo y telas a dos tonos, con la luz pegada a la camara como el personaje. El color sale de una
// paleta; UV2.x dice cual. INSTANCE_CUSTOM.x: color de la cabeza de un alfiler. Los dibujos de la tela van en metros de la propia pieza.
render_mode unshaded, shadows_disabled;

uniform vec3 paleta[11];      // en lineal
uniform vec3 cabezas[5];
uniform vec3 color_sombra : source_color = vec3(0.64, 0.56, 0.72);
uniform vec3 hacia_luz = vec3(-0.42, 0.58, 0.70);
uniform float destello = 0.0;
varying vec3 v_local;
varying flat float v_tono;
varying flat float v_cabeza;

void vertex() {
	v_local = UV2.y > 0.5 ? vec3(UV, 0.0) : VERTEX;   // UV2.y: el dibujo va en los ejes del parche y no en los del hueso
	v_tono = UV2.x;
	v_cabeza = INSTANCE_CUSTOM.x;
}

void fragment() {
	int k = int(v_tono + 0.5);
	vec3 base = k == 10 ? cabezas[int(clamp(v_cabeza, 0.0, 4.0) + 0.5)] : paleta[k];
	float metal = (k <= 2 || k == 5) ? 1.0 : 0.0;
	if (k == 3) {   // hilo: dos cabos retorcidos
		float x = (v_local.y + v_local.x * 0.9 + v_local.z * 0.5) * 17.0;
		base *= mix(mix(0.62, 1.0, step(0.30, fract(x))), 0.9, smoothstep(0.35, 0.9, fwidth(x)));
	} else if (k == 7) {   // vaquero: sarga en diagonal
		float x = (v_local.x + v_local.y * 0.9 + v_local.z * 0.7) * 24.0;
		base *= mix(mix(0.74, 1.22, step(0.5, fract(x))), 1.0, smoothstep(0.3, 0.8, fwidth(x)));
	} else if (k == 8) {   // cuadros
		vec2 q = step(vec2(0.5), fract(v_local.xy * 9.0 + 0.25));
		base = mix(paleta[6], base, (q.x + q.y) * 0.5);
	} else if (k == 9) {   // lunares
		vec2 q = fract(v_local.xy * 11.0 + vec2(0.5 * step(0.5, fract(v_local.y * 5.5)), 0.0)) - 0.5;
		base = mix(paleta[6], base, step(0.26, length(q)));
	}
	vec3 n = normalize(NORMAL);
	vec3 l = normalize(hacia_luz);
	vec3 c = mix(base * color_sombra, base, smoothstep(0.03, 0.09, dot(n, l)));
	float nh = dot(n, normalize(l + VIEW));
	c = mix(c, base + (1.0 - base) * 0.55, metal * smoothstep(0.90, 0.92, nh));
	c = mix(c, base + (1.0 - base) * 0.35, (1.0 - metal) * step(9.5, v_tono) * smoothstep(0.93, 0.95, nh));
	ALBEDO = mix(c, vec3(1.0, 0.93, 0.80), destello);
}
