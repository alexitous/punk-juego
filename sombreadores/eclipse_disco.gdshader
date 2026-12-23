shader_type spatial;
// Astro de borde duro: disco con aro y corona de puntas. Sirve de eclipse (escudo), de sol que cae, de suelo ardiendo y de aro a los pies.
// Las medidas van en metros; el cuadrado mide lo que diga `lado` de centro a borde. Va con las transparencias: brilla en la Totalidad.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform float lado = 2.0;            // del centro al borde del cuadrado
uniform float radio = 1.2;           // del disco
uniform float corona = 0.5;          // lo que sobresalen las puntas mas largas
uniform float puntas = 16.0;         // par
uniform float aro = 0.09;            // grosor del aro claro
uniform float modo = 0.0;            // 0 eclipse, 1 sol, 2 suelo ardiendo, 3 sombra lisa
uniform float velo = 0.55;           // opacidad del centro negro
uniform float hay = 1.0;             // 0..1: primero el disco, despues la corona
uniform float alfa = 1.0;            // se desvanece entero
uniform float seca = 0.0;            // 0..1: el suelo se apaga desde fuera
uniform float queda = 1.0;           // parte del aro que se dibuja: cuenta atras
uniform float mira = 0.0;            // 1: de cara a la camara
uniform float gira = 0.12;           // vueltas de la corona por segundo
uniform float golpe = 0.0;           // 0..1: acaba de parar algo
uniform float reloj = 0.0;
uniform float borde = 0.024;         // tinta, en metros a 3,6 m de la camara
uniform float luna = 9.0;            // a cuantos radios esta la luna que lo tapa (modo 1)
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform vec3 negro : source_color = vec3(0.075, 0.055, 0.12);
uniform vec3 carmesi : source_color = vec3(0.82, 0.12, 0.13);
uniform vec3 oro : source_color = vec3(1.0, 0.70, 0.12);
uniform vec3 naranja : source_color = vec3(0.98, 0.47, 0.08);
uniform vec3 claro : source_color = vec3(1.0, 0.96, 0.74);

varying float v_lejos;

void vertex() {
	if (mira > 0.5) {
		float e = length(MODEL_MATRIX[0].xyz);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * e, INV_VIEW_MATRIX[1] * e, INV_VIEW_MATRIX[2] * e, MODEL_MATRIX[3]);
	}
	v_lejos = length((MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz);
}

// Altura de la punta en ese angulo, de 0 a 1: una larga y una corta
float punta(float a, float n, float fase) {
	float k = a / TAU * n + fase * n;
	float tri = 1.0 - abs(fract(k) * 2.0 - 1.0);
	return tri * (mod(floor(k), 2.0) < 0.5 ? 1.0 : 0.58);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * lado;
	p.y = -p.y;
	float r = length(p);
	float a = atan(p.y, p.x);
	float t = reloj;
	float nace = clamp(hay * 1.6, 0.0, 1.0);
	float abre = smoothstep(0.35, 1.0, hay);
	float R = radio * (1.0 - pow(1.0 - nace, 3.0)) * (1.0 + 0.05 * golpe);
	float C = corona * abre * (1.0 + 0.55 * golpe);
	float late = 1.0 + 0.10 * sin(t * 5.0);
	// dos coronas de puntas, la de fuera carmesi y la de dentro dorada
	float v1 = r - R - aro - C * late * punta(a, puntas, t * gira);
	float v2 = r - R - aro - C * 0.62 * punta(a, puntas, t * gira + 0.5 / puntas);
	// lo que cambia cada una de un punto de la pantalla al siguiente, para suavizar el borde aunque el suelo se vea muy tumbado
	float w1 = length(vec2(dFdx(v1), dFdy(v1))) + 1e-5;
	float w2 = length(vec2(dFdx(v2), dFdy(v2))) + 1e-5;
	float px = length(vec2(dFdx(r), dFdy(r))) + 1e-5;
	// y la pendiente de los lados de una punta: con ella la tinta mide lo mismo en todas partes
	float s1 = length(vec2(1.0, C * 0.8 * puntas / PI / max(r, 0.05)));
	float g = borde * clamp(v_lejos / 3.6, 0.7, 3.2) * nace;
	float op = 1.0 - smoothstep(g * s1 - w1 * 0.5, g * s1 + w1 * 0.5, v1);
	vec3 c = mix(tinta, carmesi, 1.0 - smoothstep(-w1 * 0.5, w1 * 0.5, v1));
	c = mix(c, oro, 1.0 - smoothstep(-w2 * 0.5, w2 * 0.5, v2));
	float dentro = 1.0 - smoothstep(R - px, R, r);
	float enaro = 1.0 - smoothstep(R + aro - px, R + aro, r);
	if (modo < 0.5) {
		c = mix(c, claro, enaro);
		// el centro, de cristal ahumado: mas oscuro hacia el filo, en tres escalones
		float q = r / max(R, 0.001);
		float osc = q > 0.90 ? 1.0 : (q > 0.74 ? mix(velo, 1.0, 0.45) : velo);
		float onda = golpe * (1.0 - smoothstep(0.03, 0.03 + px, abs(r - R * (1.0 - golpe))));
		c = mix(c, mix(negro, oro, onda), dentro);
		op = mix(op, mix(osc, 1.0, onda) * step(0.001, velo), dentro);
	} else if (modo < 1.5) {
		// sol a dos tonos, con la luna que le va entrando por un lado
		float luz = 1.0 - smoothstep(R * 0.86 - px, R * 0.86, length(p - vec2(-0.20, 0.22) * R));
		c = mix(c, claro, enaro);
		c = mix(c, mix(naranja, oro, luz), dentro);
		float brillo = 1.0 - smoothstep(R * 0.20 - px, R * 0.20, length((p - vec2(-0.42, 0.44) * R) * mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * vec2(0.55, 1.0)));
		c = mix(c, claro, brillo * dentro);
		float m = length(p - normalize(vec2(1.0, 0.45)) * luna * R) - R * 1.02;
		c = mix(c, tinta, (1.0 - smoothstep(g - px, g, m)) * enaro);
		c = mix(c, negro, (1.0 - smoothstep(-px, 0.0, m)) * enaro);
	} else if (modo > 2.5) {
		c = negro;
		op = dentro * velo;
	} else {
		// suelo ardiendo: aros que salen del centro y puntas que se retiran al apagarse
		float w = r / max(R, 0.001) + 0.05 * sin(a * 7.0 + t * 1.3) + 0.03 * sin(a * 13.0 - t * 2.1);
		float o = fract(w * 2.6 - t * 1.1);
		vec3 f = o < 0.26 ? oro : (o < 0.60 ? naranja : (o < 0.80 ? carmesi : vec3(0.22, 0.07, 0.09)));
		c = mix(c, f, enaro);
		float frio = seca * 1.25 - w * 0.0;
		float ceniza = smoothstep(frio - 0.02, frio, 1.0 - w * 0.8) ;
		c = mix(vec3(0.20, 0.12, 0.14), c, seca > 0.0 ? ceniza : 1.0);
		op *= (1.0 - smoothstep(0.70, 1.0, seca)) * 0.96;
	}
	if (queda < 0.999) {   // desde arriba, en el sentido de las agujas
		float u = fract(0.25 - a / TAU);
		op *= step(u, queda);
	}
	ALBEDO = c;
	ALPHA = op * alfa * step(0.004, hay);
}
