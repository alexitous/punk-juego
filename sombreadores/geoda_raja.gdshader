shader_type spatial;
// Raja en el suelo: tiras opacas que se abren desde el origen y luego se cierran sobre su eje.
// COLOR.r: 0 tinta, 1 fondo encendido. UV.x: distancia al origen. CUSTOM0: del eje de la raja a este borde.
render_mode unshaded, shadows_disabled, cull_disabled;

uniform vec3 tinta : source_color = vec3(0.09, 0.05, 0.12);
uniform vec3 fondo : source_color = vec3(0.90, 0.35, 0.72);
uniform float hasta = 100.0;
uniform float cierra = 0.0;
uniform float punta = 0.5;      // largo de la punta con que avanza

void vertex() {
	float k = clamp((hasta - UV.x) / punta, 0.0, 1.0) * (1.0 - cierra);
	VERTEX -= CUSTOM0.xyz * (1.0 - k);
}

void fragment() {
	ALBEDO = mix(tinta, fondo, COLOR.r);
}
