shader_type spatial;
// Corona de agua: una pared en redondo que sube, se abre en dedos con una gota encima y cae. UV.x: alrededor; UV.y: de abajo arriba.
render_mode unshaded, shadows_disabled, cull_disabled;

uniform float t = 0.4;             // 0 nace, 1 ha caido
uniform float radio = 3.0;         // metros
uniform float alto = 3.0;
uniform float dedos = 11.0;
uniform float valle = 0.28;        // altura entre dedo y dedo: con poco, se ve lo que hay detras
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
	float abre = 1.0 - pow(max(1.0 - t, 0.0), 2.4);
	float r = radio * (mix(0.42, 1.0, abre) + (0.10 + 0.34 * t) * UV.y * UV.y);
	float sube = sin(3.14159 * pow(t, 0.62));
	v_r = r;
	VERTEX = vec3(cos(a) * r, UV.y * alto * sube - 0.02, sin(a) * r);
	NORMAL = vec3(cos(a), 0.0, sin(a));
}

void fragment() {
	// dedos de agua: picos redondeados con el valle en curva, cada uno de un alto y vencido hacia un lado
	float v = UV.y;
	float g = UV.x * dedos;
	g += 0.16 * sin(UV.x * 6.2831853 * 3.0 + semilla * 9.0);
	float cual = mod(floor(g), dedos);
	float x = (fract(g) - 0.5) * 2.0;                       // -1..1 dentro del dedo
	x += 0.42 * v * (1.0 - x * x) * sin(cual * 2.4 + semilla * 20.0);
	float ancho = 3.14159 * v_r / dedos;                    // medio dedo, en metros
	float punta = 0.44 + 0.38 * azar(cual);
	float cs = clamp(0.5 + 0.5 * cos(3.14159 * x), 0.0001, 1.0);   // pow no admite negativos en algunos moviles
	float perfil = valle + (punta - valle) * pow(cs, 1.35);
	float pende = (punta - valle) * 1.35 * pow(cs, 0.35) * 1.5708 * sin(3.14159 * x) * alto / max(ancho, 0.05);
	float m = (perfil - v) * alto / sqrt(1.0 + pende * pende);   // metros que faltan hasta la cresta
	float hueco = smoothstep(0.55, 1.0, t);                 // al caer se rompe por abajo
	float roto = hueco * (0.55 + 0.45 * sin(g * 6.2831 + 1.0) * 0.5) * 0.62;
	// gota encima del dedo
	vec2 q = vec2(x * ancho, (v - punta - 0.09 - 0.12 * t) * alto);
	q.y *= 0.78;
	float gota = length(q);
	float talla = min(0.070 * alto, ancho * 0.42) * (0.55 + 0.55 * azar(cual + 3.0));
	float grueso = 0.012 * alto + 0.022;
	bool en_gota = gota < talla;
	if ((m < 0.0 && !en_gota) || (v < roto && !en_gota)) {
		discard;
	}
	// por fuera, cada dedo lleva una lengua clara y la cresta encendida; por dentro va en sombra
	float dentro_x = abs(x);
	float lengua = step(dentro_x, 0.40) * step(alto * 0.13, m) * step(0.04, v);
	float cresta = step(m, alto * 0.075);
	vec3 c = mix(agua, agua * 1.55 + vec3(0.02, 0.06, 0.05), lengua);
	c = mix(c, clara, cresta);
	if (FRONT_FACING) {
		c = mix(fondo, agua, cresta);
	}
	float orilla = en_gota ? talla - gota : min(m, (v - roto) * alto + (roto > 0.0 ? 0.0 : 9.0));
	c = en_gota ? clara : c;
	c = mix(c, tinta, step(orilla, grueso));
	ALBEDO = c;
}
