shader_type spatial;
// Raja que se abre en el suelo bajo los cristales: tira negra en zigzag con el fondo encendido. UV.y va de 0 (origen) a 1 (final).
// Con `redonda`, el plano es cuadrado y las rajas salen del centro hacia fuera: crater.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform vec3 tinta : source_color = vec3(0.09, 0.05, 0.12);
uniform vec3 fondo : source_color = vec3(0.90, 0.35, 0.72);
uniform vec3 mancha : source_color = vec3(0.36, 0.30, 0.38);
uniform vec2 medida = vec2(1.9, 12.0);   // metros
uniform float hasta = 0.0;               // metros que lleva abiertos
uniform float cierra = 0.0;              // 0..1
uniform float ancho = 0.20;              // medio ancho de la raja, en metros
uniform float semilla = 0.0;
uniform float brasas = 1.0;              // cuanto se ve el fondo encendido
uniform bool redonda = false;
uniform float rajas = 9.0;
uniform float hoyo = 0.0;                // radio del agujero central

float azar(float x) {
	return fract(sin(x * 127.1 + semilla * 3.7) * 43758.5);
}

// linea quebrada: un valor al azar cada `paso` metros, unidos con rectas
float quiebra(float y, float paso, float s) {
	float i = floor(y / paso);
	float f = fract(y / paso);
	return mix(azar(i + s), azar(i + 1.0 + s), f) - 0.5;
}

void fragment() {
	float vivo = 1.0 - cierra;
	float a = 0.0;
	float dentro = 0.0;
	float sucio = 0.0;
	if (redonda) {
		vec2 p = (UV - 0.5) * medida;
		float r = length(p);
		float g = atan(p.y, p.x) / 6.2831853 * rajas + 40.0;
		g += quiebra(r, 0.38, 3.0) * 0.75;
		float i = mod(floor(g), rajas);
		float lado = abs(fract(g) - 0.5) * 6.2831853 / rajas * r;   // metros hasta el eje de la raja
		float largo = hasta * mix(0.55, 1.0, azar(i + 9.0));
		float w = ancho * (1.0 - r / max(largo, 0.01)) * vivo;
		float f = fwidth(r) + 0.002;
		a = smoothstep(-f, f, w - lado) * step(r, largo);
		dentro = smoothstep(-f, f, w * 0.45 - lado) * step(r, largo * 0.8);
		float h = hoyo * min(1.0, hasta / max(hoyo, 0.01)) * (0.90 + 0.22 * quiebra(g * 1.7, 1.0, 11.0) * 2.0) * vivo;
		float b = smoothstep(-f, f, h - r);
		dentro *= 1.0 - b;
		a = max(a, b);
		sucio = (1.0 - smoothstep(hasta * 0.62 - f, hasta * 0.62, r + quiebra(g * 2.3, 1.0, 5.0) * 0.4)) * 0.22 * vivo;
	} else {
		float y = UV.y * medida.y;
		float x = (UV.x - 0.5) * medida.x;
		float centro = quiebra(y, 0.55, 0.0) * 0.62;
		float w = ancho * (0.55 + 0.9 * azar(floor(y / 0.55) + 50.0));
		w = mix(w, ancho, abs(fract(y / 0.55) - 0.5) * 2.0);
		w *= smoothstep(0.0, 0.5, y) * smoothstep(0.0, 0.9, hasta - y) * smoothstep(0.0, 0.7, medida.y - y) * vivo;
		float f = fwidth(x) + 0.002;
		float lado = abs(x - centro);
		a = smoothstep(-f, f, w - lado) * step(0.001, w);
		dentro = smoothstep(-f, f, w * 0.48 - lado) * step(0.001, w);
		// ramas a los lados
		float n = floor(y / 0.9);
		float s = fract(y / 0.9);
		float q = azar(n + 20.0) > 0.5 ? 1.0 : -1.0;
		float rama = abs(x - centro - q * s * 0.95 * (0.5 + 0.5 * azar(n + 30.0)));
		float wr = ancho * 0.42 * (1.0 - s) * step(y, hasta - 0.4) * vivo;
		a = max(a, smoothstep(-f, f, wr - rama) * step(0.001, wr));
	}
	ALBEDO = mix(mix(mancha, tinta, a), fondo, dentro * brasas);
	ALPHA = max(a * 0.96, sucio);
}
