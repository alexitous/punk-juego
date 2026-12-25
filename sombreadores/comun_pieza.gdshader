shader_type spatial;
// Las piezas de las frutas hechas con los moldes (ComunMalla): tonos planos con el color en cada punto y el contorno de tinta dentro de la misma malla
// (las caras del reves, con COLOR.a = 0). Uno para todas ellas, asi que en el movil se compila una sola vez.
// UV2.x, el dibujo: 0 mate, 1 pulido, 2 veta de madera, 3 franjas de peligro, 4 rayas a lo largo, 5 metal, 6 rombos.
// CUSTOM0: por donde pasa la bisagra (eje Z) y cuanto gira con `giro`. En un MultiMesh, INSTANCE_CUSTOM: giro, destello, reja de puntos y grosor de mas de la tinta
render_mode unshaded, shadows_disabled, cull_back;

uniform float grosor = 0.0055;      // contorno, en metros a 3,6 m de la camara
uniform float giro = 0.0;
uniform float destello = 0.0;       // 0..1
uniform float clarea = 0.0;         // 0..1: se vuelve una reja de puntos, para que se vea a quien queda detras
uniform vec3 otro : source_color = vec3(0.10, 0.09, 0.10);     // el segundo color de los dibujos
uniform vec3 brasa : source_color = vec3(1.0, 0.94, 0.78);     // hacia donde va el destello
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform vec3 color_sombra : source_color = vec3(0.68, 0.62, 0.78);
uniform vec3 hacia_luz = vec3(-0.42, 0.58, 0.70);

varying vec3 v_color;
varying vec2 v_uv;
varying flat vec2 v_que;            // cuerpo o contorno, y dibujo
varying flat vec2 v_mas;            // destello y reja de esta copia

void vertex() {
	float a = CUSTOM0.w * (giro + INSTANCE_CUSTOM.x);
	mat2 g = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	VERTEX.xy = CUSTOM0.xy + g * (VERTEX.xy - CUSTOM0.xy);
	NORMAL.xy = g * NORMAL.xy;
	v_color = COLOR.rgb;
	v_uv = UV;
	v_que = vec2(COLOR.a, UV2.x);
	v_mas = INSTANCE_CUSTOM.yz;
	if (COLOR.a < 0.5) {
		float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
		float e = max(length(MODEL_MATRIX[1].xyz), 0.0001);
		VERTEX += NORMAL * grosor * clamp(d / 3.6, 0.55, 3.2) * min(1.0, e * 6.0) / e;
	}
}

float lista(float x, float ancho) {        // 1 dentro de la raya, con el borde suave
	float w = fwidth(x) * 0.8 + 0.0001;
	return smoothstep(-w, w, ancho * 0.5 - abs(fract(x) - 0.5));
}

void fragment() {
	float reja = max(clarea, v_mas.y);
	if (reja > 0.0) {
		ivec2 px = ivec2(FRAGCOORD.xy);
		if (float((px.x + px.y * 2) % 5) < reja * 4.0) {
			discard;
		}
	}
	if (v_que.x < 0.5) {
		ALBEDO = tinta;
	} else {
		vec3 base = v_color;
		int que = int(v_que.y + 0.5);
		if (que == 2) {
			float v = v_uv.y * 26.0 + 1.6 * sin(v_uv.x * 5.0);
			base = mix(base, base * vec3(0.72, 0.62, 0.58), lista(v * 0.31, 0.13));
		} else if (que == 3) {
			base = mix(base, otro, lista((v_uv.x + v_uv.y) * 1.9, 0.5));
		} else if (que == 4) {
			base = mix(base, otro, lista(v_uv.x * 3.0, 0.5));
		} else if (que == 6) {
			base = mix(base, base * vec3(0.66, 0.52, 0.42), max(lista(v_uv.x * 1.43239 + v_uv.y * 8.0, 0.17), lista(v_uv.x * 1.43239 - v_uv.y * 8.0, 0.17)));      // UV.x, el angulo: nueve en cada vuelta
		}
		vec3 n = normalize(NORMAL);
		vec3 l = normalize(hacia_luz);
		float luz = dot(n, l);
		vec3 c = mix(base * color_sombra, base, smoothstep(0.02, 0.07, luz));
		c = mix(c, min(base * 1.10 + 0.045, vec3(1.0)), smoothstep(0.70, 0.74, luz));
		float nh = dot(n, normalize(l + VIEW));
		if (que == 5 || que == 3) {
			c = mix(c, base + 0.22, smoothstep(0.86, 0.88, nh) * 0.8);
			c = mix(c, vec3(0.97, 0.96, 0.93), smoothstep(0.968, 0.978, nh));
		} else if (que == 1) {
			c = mix(c, vec3(1.0, 0.99, 0.95), smoothstep(0.958, 0.966, nh));
			// un filo claro por el lado de la sombra: separa la bola de su propio contorno
			c = mix(c, base * 1.15 + 0.05, smoothstep(0.62, 0.66, 1.0 - max(dot(n, VIEW), 0.0)) * (1.0 - smoothstep(0.02, 0.07, luz)) * 0.7);
		}
		ALBEDO = mix(c, brasa, max(destello, v_mas.x) * 0.85);
	}
}
