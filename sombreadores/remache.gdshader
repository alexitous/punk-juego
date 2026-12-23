shader_type spatial;
// Remaches al rojo, chispas, casquillos y trozos: la misma bola estirada de cuatro maneras. INSTANCE_CUSTOM.w: tipo (0, 1, 2, 3).
// El remache lo mueve el guion; lo demas lo mueve este sombreador desde su velocidad de salida.
// Remache: COLOR = grosor y largo del trazo. Los otros: COLOR = velocidad y talla, INSTANCE_CUSTOM = cuando nace, cuanto dura y azar.
// UV.y: 1 en la copia del reves de la malla, que hinchada hace de contorno: cuerpo y tinta en una sola llamada de dibujo.
render_mode unshaded, cull_back, shadows_disabled;

uniform float reloj = 0.0;
uniform float grosor = 0.0052;
uniform float peso = 11.0;       // metros por segundo cada segundo
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform vec3 crema : source_color = vec3(1.0, 0.90, 0.52);
uniform vec3 naranja : source_color = vec3(0.98, 0.49, 0.09);
uniform vec3 rojo : source_color = vec3(0.80, 0.17, 0.07);
uniform vec3 laton : source_color = vec3(0.80, 0.58, 0.24);
uniform vec3 hierro : source_color = vec3(0.30, 0.28, 0.33);
uniform vec3 hacia_luz = vec3(-0.42, 0.58, 0.70);

varying vec3 v_n;
varying vec4 v_que;      // altura en el trazo, tipo, contorno, vida gastada

void vertex() {
	float tipo = floor(INSTANCE_CUSTOM.w + 0.5);
	float d = length((MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz);
	float t = reloj - INSTANCE_CUSTOM.x;
	float u = t / max(INSTANCE_CUSTOM.y, 0.001);
	float azar = INSTANCE_CUSTOM.z;
	float lejos = clamp(d / 6.5, 1.0, 2.6);      // de lejos engorda, para que se siga viendo
	float borde = UV.y * grosor * clamp(d / 3.6, 0.7, 4.0);
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	if (tipo < 0.5) {
		float cola = mix(0.30, 1.0, smoothstep(-1.0, 0.55, p.y));
		n = normalize(vec3(n.x, n.y * 0.5, n.z));
		VERTEX = vec3(p.x * COLOR.r * lejos * cola, (p.y - 1.0) * 0.5 * COLOR.g, p.z * COLOR.r * lejos * cola) + n * borde;
		u = 0.0;
	} else {
		float viva = step(0.0, t) * step(u, 1.0);
		vec3 v = COLOR.xyz - vec3(0.0, peso * t, 0.0);
		float talla = COLOR.a * (1.0 - smoothstep(0.62, 1.0, u));
		vec3 eje = normalize(tipo < 1.5 ? v : vec3(sin(azar * 40.0 + t * 19.0), cos(azar * 23.0 + t * 15.0), sin(azar * 71.0 - t * 11.0) + 0.2) + vec3(1e-4));
		vec3 lado = normalize(cross(eje, abs(eje.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
		mat3 gira = mat3(lado, eje, cross(lado, eje));
		if (tipo < 1.5) {
			p = vec3(p.x * 0.17 * lejos, p.y, p.z * 0.17 * lejos) * (1.0 - 0.4 * p.y);
		} else if (tipo < 2.5) {
			p = vec3(p.x * 0.42, clamp(p.y * 1.7, -1.0, 1.0), p.z * 0.42) * lejos;
		} else {
			p *= 0.62 + 0.62 * fract(sin(dot(n, vec3(12.9, 78.2, 37.7)) + azar * 91.0) * 437.5);
		}
		VERTEX = gira * (p * talla + n * borde * step(0.0001, talla)) + COLOR.xyz * t - vec3(0.0, 0.5 * peso * t * t, 0.0);
		// rebota un poco en el suelo
		float suelo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
		VERTEX.y += tipo > 1.5 && suelo < 0.02 ? (0.02 - suelo) * 1.32 : 0.0;
		VERTEX *= viva;
		v_n = (MODELVIEW_MATRIX * vec4(gira * n, 0.0)).xyz;
	}
	v_que = vec4(NORMAL.y, tipo, UV.y, u);
}

void fragment() {
	vec3 c;
	if (v_que.y < 1.5) {
		// de la punta a la cola: del amarillo al rojo
		float k = v_que.x + (v_que.y > 0.5 ? 0.55 - v_que.w * 1.5 : 0.0);
		c = mix(rojo, naranja, smoothstep(-0.75, -0.55, k));
		c = mix(c, crema, smoothstep(0.42, 0.55, k));
	} else {
		float luz = smoothstep(0.02, 0.10, dot(normalize(v_n), normalize(hacia_luz)));
		vec3 metal = v_que.y < 2.5 ? laton : mix(naranja, hierro, smoothstep(0.10, 0.42, v_que.w));
		c = mix(metal * vec3(0.55, 0.48, 0.55), metal, luz);
	}
	ALBEDO = mix(c, tinta, step(0.5, v_que.z));
}
