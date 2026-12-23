shader_type spatial;
// Choque de dos ataques: estrella de dibujo con borde de tinta partida en los colores de los dos, y una onda. De cara a la camara.
// Si uno gana, su color ocupa casi toda la estrella y las puas del lado al que empuja son mas largas; si empatan, mitad y mitad.
// MODEL_MATRIX: [0] hacia donde empuja el que gana, por el tamanno; [1] color del que pierde; [3] donde.
// COLOR: color del que gana. INSTANCE_CUSTOM: edad 0..1, si gana alguien, semilla y si es del jugador.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;

uniform vec3 tinta : source_color = vec3(0.07, 0.05, 0.06);
uniform vec3 crema : source_color = vec3(1.0, 0.97, 0.84);
uniform float cabe = 0.17;     // talla maxima por metro de distancia

varying vec2 v_p;
varying vec2 v_dir;
varying vec3 v_otro;
varying vec4 v_dato;

float azar(float n) {
	return fract(sin(n * 91.7 + 1.3) * 43758.5453);
}

void vertex() {
	float talla = length(MODEL_MATRIX[0].xyz);
	vec3 c = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	vec2 d = (VIEW_MATRIX * vec4(MODEL_MATRIX[0].xyz / max(talla, 1e-6), 0.0)).xy;
	v_dir = length(d) > 0.12 ? normalize(d) : vec2(0.0, 1.0);
	float vista = min(talla, length(c) * cabe);
	// hacia la camara, para que no la corten los cuerpos
	c -= normalize(c) * min(0.8, length(c) * 0.25) * min(1.0, talla * 4.0);
	POSITION = PROJECTION_MATRIX * vec4(c + vec3(VERTEX.xy * vista, 0.0), 1.0);
	v_p = VERTEX.xy;
	v_otro = MODEL_MATRIX[1].xyz;
	v_dato = INSTANCE_CUSTOM;
}

void fragment() {
	float edad = v_dato.x;
	float gana = v_dato.y;
	float sem = v_dato.z * 37.0;
	// x: hacia donde empuja el que gana
	vec2 p = vec2(dot(v_p, v_dir), dot(v_p, vec2(-v_dir.y, v_dir.x)));
	float d = length(p);
	float w = fwidth(d) * 1.4 + 1e-4;

	// estrella
	const float PUAS = 13.0;
	float g = (atan(p.y, p.x) / TAU + 0.5) * PUAS + 0.5;
	float i = mod(floor(g), PUAS);
	float pico = 1.0 - abs(fract(g) - 0.5) * 2.0;
	float centro_pua = (i / PUAS - 0.5) * TAU;
	float empuja = mix(0.0, 0.5 + 0.5 * cos(centro_pua), gana);          // 1 en las puas de delante del que gana
	float crece = 1.0 - pow(1.0 - clamp(edad * 5.0, 0.0, 1.0), 3.0);
	float punta = (0.50 + 0.20 * azar(i + sem) + 0.24 * empuja) * mix(0.55, 1.0, crece);
	float borde = mix(0.30 * mix(0.7, 1.0, crece), punta, pow(pico, 1.45));
	float hueco = smoothstep(0.34, 0.95, edad) * 1.08;                   // se vacia desde el centro
	float fuera = smoothstep(borde + w, borde, d) * smoothstep(hueco * borde - w, hueco * borde + w, d + step(edad, 0.34));
	float dentro = smoothstep(borde - 0.045 + w, borde - 0.045, d);

	// la raya que separa los dos colores: en medio si empatan; muy hacia delante si uno gana
	float zig = (abs(fract(p.y * 3.2 + sem) - 0.5) - 0.25) * 0.34;
	float raya = p.x - zig - mix(0.0, 0.30, gana);
	vec3 c = mix(COLOR.rgb, v_otro, smoothstep(-w, w, raya));
	c = mix(tinta, c, smoothstep(0.018, 0.018 + w, abs(raya)));          // y va dibujada a tinta
	float nucleo = borde * mix(0.62, 0.40, clamp(edad * 3.0, 0.0, 1.0));
	c = mix(c, crema, smoothstep(nucleo + w, nucleo, d) * (1.0 - smoothstep(0.30, 0.5, edad)));
	c = mix(tinta, c, dentro);

	// onda
	float r = mix(0.30, 0.97, 1.0 - pow(1.0 - edad, 2.4));
	float gordo = 0.060 * (1.0 - edad);
	float onda = smoothstep(gordo + 0.022 + w, gordo + 0.022, abs(d - r));
	float banda = smoothstep(gordo + w, gordo, abs(d - r));
	vec3 co = mix(tinta, COLOR.rgb, banda);
	float ao = onda * (1.0 - smoothstep(0.45, 1.0, edad)) * step(d, 1.0);

	float ae = fuera * (1.0 - smoothstep(0.72, 0.96, edad));
	ALBEDO = mix(co, c, ae);
	ALPHA = max(ae, ao);
}
