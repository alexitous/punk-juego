shader_type spatial;
// Corona de agua: una pared en redondo que sube, se abre en dedos con una gota encima y cae. UV.x: alrededor; UV.y: de abajo arriba.
render_mode unshaded, shadows_disabled, cull_disabled;

uniform float t = 0.4;             // 0 nace, 1 ha caido
uniform float radio = 3.0;         // metros
uniform float alto = 3.0;
uniform float dedos = 11.0;
uniform float semilla = 0.0;
uniform vec3 agua : source_color = vec3(0.055, 0.30, 0.34);
uniform vec3 clara : source_color = vec3(0.58, 0.88, 0.79);
uniform vec3 fondo : source_color = vec3(0.030, 0.16, 0.20);
uniform vec3 tinta : source_color = vec3(0.015, 0.055, 0.075);

varying float v_r;

float azar(float x) {
	return fract(sin(x * 12.9898 + semilla * 7.0) * 43758.5453);
}

void vertex() {
	float a = UV.x * 6.2831853;
	float abre = 1.0 - pow(1.0 - t, 2.4);
	float r = radio * (mix(0.42, 1.0, abre) + (0.10 + 0.34 * t) * UV.y * UV.y);
	float sube = sin(3.14159 * pow(t, 0.62));
	v_r = r;
	VERTEX = vec3(cos(a) * r, UV.y * alto * sube - 0.02, sin(a) * r);
	NORMAL = vec3(cos(a), 0.0, sin(a));
}

void fragment() {
	float g = UV.x * dedos;
	float cual = mod(floor(g), dedos);
	float x = (fract(g) - 0.5) * 2.0;                       // -1..1 dentro del dedo
	float ancho = 3.14159 * v_r / dedos;                    // medio dedo, en metros
	float punta = 0.52 + 0.30 * azar(cual);
	float valle = 0.30;
	float perfil = valle + (punta - valle) * sqrt(max(0.0, 1.0 - x * x));
	float v = UV.y;
	float m = (perfil - v) * alto * 0.75;                   // metros que faltan hasta la cresta
	float hueco = smoothstep(0.55, 1.0, t);                 // al caer se rompe por abajo
	float roto = hueco * (0.55 + 0.45 * sin(g * 6.2831 + 1.0) * 0.5) * 0.62;
	// gota encima del dedo
	vec2 q = vec2(x * ancho, (v - punta - 0.10 - 0.10 * t) * alto);
	float gota = length(q);
	float talla = 0.075 * alto * (0.6 + 0.5 * azar(cual + 3.0));
	float grueso = 0.030 * alto * 0.5 + 0.02;
	bool en_gota = gota < talla;
	if ((m < 0.0 && !en_gota) || (v < roto && !en_gota)) {
		discard;
	}
	vec3 c = mix(agua, clara, step(abs(x), 0.62 - 0.55 * smoothstep(0.30, 0.0, v)) * step(0.10, v) * step(m, alto * 0.30));
	c = mix(c, agua, step(abs(x), 0.30) * step(m, alto * 0.30) * step(alto * 0.13, m));
	if (!FRONT_FACING) {
		c = mix(fondo, agua, step(m, alto * 0.16));
	}
	float orilla = en_gota ? talla - gota : min(m, (v - roto) * alto + (roto > 0.0 ? 0.0 : 9.0));
	c = en_gota ? clara : c;
	c = mix(c, tinta, step(orilla, grueso));
	ALBEDO = c;
}
