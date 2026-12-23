shader_type spatial;
// Todo lo que en la fruta Siesta es de tela, lana, madera o laton: tonos planos con la luz pegada a la camara y, en la misma malla, su contorno
// de tinta (las caras del reves, con COLOR.a = 0). El dibujo de cada pieza (cuadros, rayas, rizos, esfera del reloj, veta) sale de UV y UV2.x.
// CUSTOM0: por donde pasa la bisagra (eje Z) y cuanto gira con `giro`; en un MultiMesh cada copia lleva el suyo en INSTANCE_CUSTOM.x
render_mode unshaded, shadows_disabled, cull_back;

uniform float grosor = 0.0046;
uniform float giro = 0.0;
uniform float destello = 0.0;       // 0..1
uniform float hora = 0.0;           // de la esfera: vueltas del minutero
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform vec3 color_sombra : source_color = vec3(0.70, 0.66, 0.84);
uniform vec3 crema : source_color = vec3(0.98, 0.94, 0.85);
uniform vec3 noche : source_color = vec3(0.20, 0.21, 0.45);
uniform vec3 lavanda : source_color = vec3(0.64, 0.56, 0.90);
uniform vec3 hacia_luz = vec3(-0.42, 0.58, 0.70);

varying vec3 v_color;
varying vec2 v_uv;
varying flat vec2 v_que;            // cuerpo o contorno, y dibujo

void vertex() {
	float a = CUSTOM0.w * (giro + INSTANCE_CUSTOM.x);
	mat2 g = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	VERTEX.xy = CUSTOM0.xy + g * (VERTEX.xy - CUSTOM0.xy);
	NORMAL.xy = g * NORMAL.xy;
	v_color = COLOR.rgb;
	v_uv = UV;
	v_que = vec2(COLOR.a, UV2.x);
	if (COLOR.a < 0.5) {
		float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
		float e = max(length(MODEL_MATRIX[1].xyz), 0.0001);
		VERTEX += NORMAL * grosor * clamp(d / 3.6, 0.55, 2.8) * min(1.0, e * 6.0) / e;
	}
}

float lista(float x, float ancho) {        // 1 dentro de la raya, con el borde suave
	float w = fwidth(x) * 0.8 + 0.0001;
	return smoothstep(-w, w, ancho * 0.5 - abs(fract(x) - 0.5));
}

float trazo(vec2 p, vec2 a, vec2 b, float r, float w) {
	vec2 d = b - a;
	float t = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0);
	return 1.0 - smoothstep(r - w, r + w, length(p - a - d * t));
}

void fragment() {
	if (v_que.x < 0.5) {
		ALBEDO = tinta;
	} else {
		vec3 base = v_color;
		int que = int(v_que.y + 0.5);
		if (que == 1) {                     // cuadros de manta: donde se cruzan dos rayas, el tono mas oscuro
			float u = lista(v_uv.x, 0.5) + lista(v_uv.y, 0.5);
			base = mix(crema, mix(lavanda, noche, clamp(u - 1.0, 0.0, 1.0)), clamp(u, 0.0, 1.0));
			base = mix(base, vec3(0.96, 0.75, 0.32), max(lista(v_uv.x + 0.5, 0.07), lista(v_uv.y + 0.5, 0.07)));
		} else if (que == 2) {              // rayas de funda de almohada
			base = mix(base, lavanda, lista(v_uv.x * 4.2, 0.46));
			base = mix(base, noche, lista(v_uv.x * 4.2 + 0.5, 0.10));
		} else if (que == 3) {              // rizos: media luna suelta en cada celda
			vec2 q = v_uv * 5.6 + vec2(0.35 * sin(v_uv.y * 9.0), 0.0);
			vec2 i = floor(q);
			vec2 f = fract(q) - 0.5;
			float azar = fract(sin(dot(i, vec2(12.9, 78.2))) * 437.5);
			float r = length(f);
			float w = fwidth(r) + 0.001;
			float arco = 1.0 - smoothstep(0.045, 0.045 + w * 1.4, abs(r - 0.27));
			float abre = step(0.15, sin(atan(f.y, f.x) + azar * 6.283) + 0.5);
			base = mix(base, base * vec3(0.66, 0.62, 0.78), arco * abre * step(0.35, azar));
		} else if (que == 4) {              // esfera de reloj
			float r = length(v_uv);
			float w = fwidth(r) + 0.001;
			float a = atan(v_uv.x, v_uv.y) / 6.2831853;
			float doce = abs(fract(a * 12.0 + 0.5) - 0.5) / 12.0 * 6.2831853 * r;
			float cuarto = step(abs(fract(a * 4.0 + 0.5) - 0.5), 0.06);
			float marca = (1.0 - smoothstep(0.035 + 0.025 * cuarto, 0.035 + 0.025 * cuarto + w, doce)) * step(0.70 - 0.10 * cuarto, r) * step(r, 0.90);
			base = mix(base, noche, marca);
			float m = hora * 6.2831853;
			float h = 2.2 + hora * 0.5236;
			float aguja = max(trazo(v_uv, vec2(0.0), vec2(sin(m), cos(m)) * 0.66, 0.045, w), trazo(v_uv, vec2(0.0), vec2(sin(h), cos(h)) * 0.42, 0.065, w));
			base = mix(base, tinta, max(aguja, 1.0 - smoothstep(0.10, 0.10 + w, r)));
			base = mix(base, noche, smoothstep(0.965 - w, 0.965, r));
		} else if (que == 5) {              // veta de madera
			float v = v_uv.y * 26.0 + 1.6 * sin(v_uv.x * 5.0);
			base = mix(base, base * vec3(0.72, 0.62, 0.58), lista(v * 0.31, 0.13));
		}
		vec3 n = normalize(NORMAL);
		float luz = dot(n, normalize(hacia_luz));
		float w = 0.02;
		vec3 c = mix(base * color_sombra, base, smoothstep(0.02 - w, 0.02 + w, luz));
		c = mix(c, min(base * 1.10 + 0.045, vec3(1.0)), smoothstep(0.72, 0.75, luz));
		ALBEDO = mix(c, vec3(1.0, 0.95, 0.80), destello);
	}
}
