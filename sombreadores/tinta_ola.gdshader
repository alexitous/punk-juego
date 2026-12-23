shader_type spatial;
// Ola pintada a pincel. UV.x: a lo ancho; UV.y: del pie de atras, por la cresta, al pie de delante. UV2.x: cuanto estira cada dedo.
// UV2.y: cuanto sube ahi el lomo de cada dedo. CUSTOM0: centro de una gota suelta y su numero al azar (0: es la ola).
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://sombreadores/tinta_liquida.gdshaderinc"

uniform float crece = 1.0;       // 0..1: del bulto a la ola entera
uniform float rompe = 0.0;       // 0..1: la cresta cae hacia delante y se deshilacha
uniform float semilla = 0.0;
uniform float media = 3.5;       // media anchura
uniform vec2 hueco = vec2(0.0, 99.0);   // el personaje, en ejes de la ola: el agua se abre a su paso
uniform float caidos[8];         // 0..1: carriles que corto una barrera
uniform float atras[8];          // metros que se quedaron atras
varying float v_caido;
varying float v_gota;

void vertex() {
	float u = UV.x;
	float c = clamp(u * 8.0 - 0.5, 0.0, 7.0);
	int i = int(c);
	int k = min(i + 1, 7);
	float m = smoothstep(0.35, 0.65, fract(c));
	float caido = mix(caidos[i], caidos[k], m);
	float baja = max(caido, rompe);
	// perfil a lo ancho: empieza gruesa y acaba deshilachada
	float ruido1 = texture(ruido, vec2(u * 0.55 + semilla, TIME * 0.06)).r;
	float alto = smoothstep(-0.03, 0.16, u) * smoothstep(1.04, 0.74, u) * (0.78 + 0.42 * ruido1) * crece;
	vec3 p = VERTEX;
	vec3 centro = CUSTOM0.xyz;
	bool suelta = CUSTOM0.w > 0.0;
	if (suelta) {
		p = centro;
	}
	float x = p.x;
	float lejos = length(vec2((x - hueco.x) / 0.95, hueco.y / 1.5));
	alto *= mix(0.22, 1.0, smoothstep(0.4, 1.3, lejos));
	// dedos: la punta de la cresta se alarga a trozos
	float dedo = smoothstep(0.08, 0.92, 0.5 + 0.5 * sin(u * 43.0 + 11.0 * texture(ruido, vec2(u * 0.40 + semilla * 1.3, TIME * 0.05 + 0.4)).r + TIME * 1.1));
	float curva = smoothstep(0.25, 1.0, alto);
	p.z += UV2.x * (dedo * 0.70 - 0.25) * curva;
	p.y -= UV2.x * (dedo * 0.80 - 0.18) * curva;
	// y el lomo sube donde nace cada dedo: se ven tambien desde detras
	p.y += UV2.y * (dedo - 0.45) * 0.62 * curva;
	// sin crecer es un bulto: la cresta aun no se adelanta
	p.z = mix(min(p.z, 0.35), p.z, curva);
	p.y *= alto * (1.0 - baja * 0.93);
	p.z = p.z * mix(0.55, 1.0, alto) + baja * (0.9 + 0.5 * p.y);
	p.z -= 1.15 * (2.0 * u - 1.0) * (2.0 * u - 1.0) + mix(atras[i], atras[k], m);
	p.y += 0.10 * sin(TIME * 7.0 + u * 21.0) * alto * step(0.2, p.y);
	if (suelta) {
		float o = TIME * 6.0 + CUSTOM0.w * 40.0;
		p += vec3(0.0, 0.16 * sin(o), 0.10 * cos(o * 0.8)) + (VERTEX - centro) * smoothstep(0.35, 0.8, alto) * (1.0 - baja);
	} else {
		NORMAL.x += (ruido1 - 0.5) * 1.6 + (dedo - 0.5) * UV2.x * 1.2;
	}
	VERTEX = p;
	v_caido = baja;
	v_gota = CUSTOM0.w;
}

void fragment() {
	float veta = contraste(texture(ruido, vec2(UV.x * 2.5 + semilla, UV.y * 0.42 - TIME * 0.42)).r);
	float fina = contraste(texture(ruido, vec2(UV.x * 7.0 - semilla, UV.y * 0.60 - TIME * 0.65)).r);
	float hebra = veta * 0.6 + fina * 0.4;
	if (v_gota <= 0.0) {
		float corta = (1.0 - smoothstep(0.0, 0.10, UV.y)) * 0.75 + smoothstep(0.93, 1.0, UV.y) * 0.6;
		corta += smoothstep(0.80, 1.0, UV.x) * 0.95 + (1.0 - smoothstep(0.0, 0.05, UV.x)) * 0.9;
		corta += v_caido * 1.10 - 0.02;
		if (hebra < corta) {
			discard;
		}
	}
	// negro con vetas de indigo; el lila, solo en hebras finas y en el filo de la cresta
	float luz = dot(normalize(NORMAL), normalize(vec3(-0.42, 0.58, 0.70)));
	vec3 c = mix(negro, indigo, smoothstep(0.50, 0.54, hebra + 0.30 * (luz - 0.5)));
	float cresta = smoothstep(0.30, 0.42, UV.y) * (1.0 - smoothstep(0.54, 0.62, UV.y));
	c = mix(c, lila, smoothstep(0.0, 0.03, fina * 0.7 + veta * 0.3 - 0.86 + 0.24 * cresta - 0.5 * (1.0 - smoothstep(0.10, 0.36, UV.y))));
	if (v_gota > 0.0) {
		c = mojada(normalize(NORMAL), VIEW, 0.0);
	}
	ALBEDO = c;
}
