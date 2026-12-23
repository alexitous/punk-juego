shader_type spatial;
// Barrera cuadrada de vidrio liso. La malla mide 1 y la talla la pone `lado`.
// CUSTOM0: centro del trozo y numero al azar. UV: sitio dentro del trozo. UV2.x: 1 en el canto.
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, blend_mix;

uniform float lado = 3.4;
uniform float grosor = 0.12;
uniform float nace = 1.0;            // 0..1: se abre desde el centro hacia los lados
uniform float rompe = 0.0;           // 0..1: se deshace en trozos cuadrados
uniform vec3 arrastre = vec3(0.0);   // hacia donde salen los trozos, en metros
uniform vec4 golpes[4];              // punto del impacto y segundos desde entonces
uniform float fuerzas[4];
uniform vec3 vidrio : source_color = vec3(0.26, 0.76, 0.69);
uniform vec3 canto : source_color = vec3(0.80, 0.97, 0.42);
uniform vec3 tinta : source_color = vec3(0.03, 0.21, 0.22);

varying vec3 v_p;                    // metros, antes de romperse
varying float v_hay;

vec3 gira(vec3 p, vec3 eje, float a) {
	return p * cos(a) + cross(eje, p) * sin(a) + eje * dot(eje, p) * (1.0 - cos(a));
}

float franja(float x, float a, float b, float w) {
	return smoothstep(a - w, a, x) * (1.0 - smoothstep(b, b + w, x));
}

void vertex() {
	vec3 m = vec3(lado, lado, grosor);
	vec3 p = VERTEX * m;
	v_p = p;
	v_hay = 1.0;
	if (rompe > 0.0) {
		float azar = CUSTOM0.w;
		vec3 c = CUSTOM0.xyz * m;
		float sale = 1.0 - pow(max(0.0, 1.0 - rompe), 2.2);
		float queda = 1.0 - smoothstep(0.55, 1.0, rompe + (azar - 0.5) * 0.3);
		vec3 eje = normalize(vec3(azar - 0.5, fract(azar * 7.3) - 0.5, fract(azar * 13.7) - 0.45));
		float giro = rompe * (2.5 + 6.0 * azar);
		vec3 fuera = vec3(c.x, c.y - lado * 0.35, 0.0) * 0.5 + vec3(0.0, 0.0, (fract(azar * 5.1) - 0.5) * 1.5) + arrastre * (0.5 + azar);
		p = c + fuera * sale + gira(p - c, eje, giro) * queda;
		p.y = max(0.02, p.y - rompe * rompe * (1.2 + azar));
		NORMAL = gira(NORMAL, eje, giro);
		v_hay = step(0.02, queda);
	}
	VERTEX = p;
}

void fragment() {
	float ancho = lado * 0.5 * nace;
	if (v_hay < 0.5 || abs(v_p.x) > ancho + 0.001) {
		discard;
	}
	float borde = min(ancho - abs(v_p.x), min(v_p.y, lado - v_p.y));   // metros hasta el borde
	float f = fwidth(borde) + 0.0005;
	float raya = 1.0 - smoothstep(0.034, 0.034 + f, borde);
	float banda = 1.0 - smoothstep(0.115, 0.115 + f, borde);
	float cerca = 1.0 - smoothstep(0.10, 0.85, borde);
	vec3 col = mix(vidrio, vidrio * 0.70, cerca * 0.6);
	float a = 0.28 + 0.20 * cerca;
	// un solo reflejo en diagonal, que se desliza al girar la camara
	float s = (v_p.x * 0.55 + v_p.y) / lado + VIEW.x * 0.55;
	float w = fwidth(s) + 0.0005;
	float brillo = franja(s, 0.62, 0.80, w) + franja(s, 0.85, 0.89, w);
	col = mix(col, vec3(0.93, 1.0, 0.98), brillo * 0.55);
	a = max(a, brillo * 0.40);
	col = mix(mix(col, canto, banda), tinta, raya);
	a = mix(mix(a, 0.92, banda), 0.95, raya);
	// el grueso
	if (UV2.x > 0.5) {
		col = mix(canto * 0.80, tinta, step(grosor * 0.5 - 0.02, abs(v_p.z)));
		a = 0.96;
	}
	// los trozos llevan su propio borde
	if (rompe > 0.0) {
		float e = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y)) * lado / 6.0;
		float filo = 1.0 - smoothstep(0.022, 0.030, e);
		col = mix(col, tinta, filo);
		a = max(max(a, 0.42), filo * 0.92);
	}
	// impactos: fogonazo y una onda oscura que se abre (sobre fondo claro, lo oscuro es lo que destaca)
	float onda = 0.0;
	float foco = 0.0;
	for (int i = 0; i < 4; i++) {
		float t = golpes[i].w;
		if (t < 0.8) {
			float d = distance(v_p.xy, golpes[i].xy);
			float q = (d - t * 4.4) / 0.15;
			onda += exp(-q * q) * (1.0 - t / 0.8) * fuerzas[i];
			foco += exp(-d * d / 0.11) * exp(-t * 5.0) * fuerzas[i] * 1.4;
		}
	}
	onda = clamp(onda, 0.0, 1.0);
	foco = clamp(foco, 0.0, 1.0);
	col = mix(col, vec3(0.03, 0.46, 0.44), onda * 0.80);
	a = max(a, onda * 0.72);
	col = mix(col, vec3(1.0, 0.88, 0.22), foco);
	ALBEDO = col;
	ALPHA = clamp(max(a, foco * 0.95), 0.0, 0.97);
}
