shader_type spatial;
// Marcas en el suelo de los rayos que caen: un aro que se cierra avisa de donde, y despues queda una quemadura en estrella.
// INSTANCE_CUSTOM: cuando nace, cuanto avisa, cuanto dura la quemadura y semilla. La escala del cuadrado es el radio.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform float reloj = 0.0;
uniform vec3 amarillo : source_color = vec3(1.0, 0.80, 0.16);
uniform vec3 cobalto : source_color = vec3(0.16, 0.34, 0.86);
uniform vec3 brasa : source_color = vec3(0.96, 0.52, 0.10);
uniform vec3 negro : source_color = vec3(0.15, 0.12, 0.15);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);

varying flat vec4 v_que;      // segundos, aviso, quemadura, semilla
varying flat float v_radio;

void vertex() {
	v_que = vec4(reloj - INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.y, INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.w);
	v_radio = length(MODEL_MATRIX[0].xyz);
	VERTEX *= step(0.0, v_que.x) * step(v_que.x, v_que.y + v_que.z);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * 1.15;              // 1 es el radio
	float r = length(p);
	float a = atan(p.y, p.x);
	float w = fwidth(r) + 0.0005;
	float m = 1.0 / v_radio;                        // un metro
	vec3 c = tinta;
	float hay = 0.0;
	if (v_que.x < v_que.y) {
		float u = v_que.x / max(v_que.y, 0.001);
		float aro = abs(r - 0.94);
		float cierra = abs(r - mix(0.94, 0.10, u));
		float borde = max(1.0 - smoothstep(0.075 * m, 0.075 * m + w, aro), 1.0 - smoothstep(0.095 * m, 0.095 * m + w, cierra));
		float color = max(1.0 - smoothstep(0.042 * m, 0.042 * m + w, aro), 1.0 - smoothstep(0.055 * m, 0.055 * m + w, cierra));
		float fondo = (1.0 - smoothstep(0.94 - w, 0.94, r)) * (0.16 + 0.30 * u);
		c = mix(cobalto, mix(tinta, amarillo, color), borde);
		hay = max(borde, fondo);
	} else {
		float u = (v_que.x - v_que.y) / max(v_que.z, 0.001);
		// estrella de puntas desiguales que se cierra al enfriarse
		float k = a / TAU * 11.0 + v_que.w * 11.0;
		float punta = 1.0 - abs(fract(k) * 2.0 - 1.0);
		float largo = 0.62 + 0.38 * fract(sin(floor(k) * 91.7 + v_que.w * 40.0) * 437.5);
		float cabe = min(1.0, 2.1 / v_radio);          // la del rayo enorme no llena toda la zona
		float borde = cabe * mix(0.42, 0.95, punta * largo) * (1.0 - 0.95 * smoothstep(0.35, 1.0, u));
		float ascua = borde * 0.72 * (1.0 - smoothstep(0.0, 0.70, u));
		hay = 1.0 - smoothstep(borde - w, borde, r);
		c = mix(negro, mix(amarillo, brasa, smoothstep(0.1, 0.35, u)), 1.0 - smoothstep(ascua - w, ascua, r));
	}
	ALBEDO = c;
	ALPHA = hay;
}
