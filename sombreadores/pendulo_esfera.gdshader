shader_type spatial;
// Esfera de reloj en el suelo: aro doble, doce marcas, dos agujas con punta de adorno y un sector que se llena o se vacia.
// Todo se mide en radios (el borde esta en 1). Los angulos van en vueltas, desde las doce y como las agujas.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform vec3 aro : source_color = vec3(0.70, 0.53, 0.22);
uniform vec3 marcas : source_color = vec3(0.12, 0.18, 0.34);
uniform vec3 fondo : source_color = vec3(0.93, 0.88, 0.74);
uniform vec3 lleno : source_color = vec3(0.62, 0.80, 0.96);
uniform vec3 agujas : source_color = vec3(0.12, 0.18, 0.34);
uniform float opaco = 0.45;       // del fondo
uniform float opaco_lleno = 0.75;
uniform float llena = 0.0;        // parte coloreada: de `desde` a `llena`
uniform float desde = 0.0;
uniform float hora = 0.0;         // angulo de la aguja corta
uniform float minuto = 0.0;       // angulo de la larga
uniform float con_agujas = 1.0;
uniform float con_minutos = 0.0;  // rayas finas entre las horas: solo en las grandes
uniform float trazo = 1.0;        // engorda las lineas en las pequenas
uniform float forma = 1.0;        // 0..1: se dibuja en el sentido de las agujas
uniform float rompe = 0.0;        // 0..1: se borra a gajos, desde el centro
uniform float alfa = 1.0;

float corta(float d) {            // dentro si d < 0, con el borde suavizado a un pixel
	float f = fwidth(d) * 0.75 + 1e-5;
	return smoothstep(f, -f, d);
}

// distancia aproximada a una aguja: cana afilada, anilla y punta de hoja
float aguja(vec2 q, float vueltas, float largo, float ancho) {
	float a = vueltas * 6.2831853;
	vec2 e = vec2(sin(a), -cos(a));
	float y = dot(q, e);
	float x = abs(dot(q, vec2(-e.y, e.x)));
	float cana = max(x - ancho * mix(1.0, 0.6, clamp(y / largo, 0.0, 1.0)), max(-0.16 * largo - y, y - 0.66 * largo));
	float anilla = abs(length(vec2(x, y - 0.68 * largo)) - ancho * 2.0) - ancho * 0.55;
	float s = (y - 0.74 * largo) / (0.26 * largo);
	float hoja = max(x - ancho * 2.3 * min(s * 4.0, (1.0 - s) * 1.25), max(-s, s - 1.0) * largo);
	return min(min(cana, anilla), min(hoja, length(q) - ancho * 1.9));
}

void fragment() {
	vec2 q = (UV * 2.0 - 1.0) * 1.1;
	float r = length(q);
	float t = fract(atan(q.x, -q.y) / 6.2831853 + 1.0);
	float g = 0.013 * trazo;      // borde de tinta
	// aro
	float banda = abs(r - 0.965) - 0.024 * trazo;
	float claro = corta(banda);
	float oscuro = corta(banda - g);
	vec3 c = mix(tinta, aro, claro);
	// marcas de las horas: gordas en las doce, las tres, las seis y las nueve
	float k = t * 12.0 + 0.5;
	float lado = (fract(k) - 0.5) / 12.0 * 6.2831853 * r;
	float gorda = step(mod(floor(k), 3.0), 0.5);
	float marca = max(abs(lado) - mix(0.014, 0.030, gorda) * trazo, abs(r - mix(0.835, 0.81, gorda)) - mix(0.050, 0.085, gorda));
	float hay = corta(marca);
	c = mix(c, marcas, hay);
	oscuro = max(oscuro, hay);
	// minutos y aro fino de dentro
	float km = fract(t * 60.0 + 0.5) - 0.5;
	float fino = con_minutos * corta(max(abs(km / 60.0 * 6.2831853 * r) - 0.005, abs(r - 0.905) - 0.022));
	fino = max(fino, con_minutos * corta(abs(r - 0.70) - 0.004));
	c = mix(c, marcas, fino * (1.0 - hay));
	oscuro = max(oscuro, fino);
	// agujas
	if (con_agujas > 0.5) {
		float d = min(aguja(q, hora, 0.52, 0.030 * trazo), aguja(q, minuto, 0.80, 0.022 * trazo));
		float cuerpo = corta(d);
		float borde = corta(d - g);
		c = mix(mix(c, tinta, borde), agujas, cuerpo);
		oscuro = max(oscuro, borde);
	}
	// fondo y sector lleno
	float dentro = corta(r - 0.96);
	float sector = step(desde, t) * (llena >= 0.999 ? 1.0 : step(t, llena));
	vec3 base = mix(fondo, lleno, sector);
	float a = mix(dentro * mix(opaco, opaco_lleno, sector), 1.0, oscuro);
	ALBEDO = mix(base, c, oscuro);
	// nace en el sentido de las agujas y se va a gajos
	a *= smoothstep(-0.015, 0.015, forma * 1.03 - 0.015 - t);
	float azar = fract(sin(floor(t * 12.0) * 12.9898 + 4.1) * 437.585);
	a *= step(clamp(rompe * 1.6 - azar * 0.6, 0.0, 1.0) * 1.12, r + 0.001);
	ALPHA = a * alfa;
}
