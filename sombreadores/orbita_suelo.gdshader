shader_type spatial;
// El pozo de gravedad dibujado en el suelo: brazos en espiral y aros que corren hacia el centro (tira 1) o hacia fuera (tira -1),
// mas juntos cuanto mas cerca. Las medidas van en metros.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform vec3 color : source_color = vec3(0.16, 0.28, 0.70);
uniform vec3 vivo : source_color = vec3(0.96, 0.50, 0.13);
uniform vec3 fondo : source_color = vec3(0.06, 0.08, 0.24);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform float radio = 4.0;
uniform float reloj = 0.0;
uniform float tira = 1.0;
uniform float brazos = 5.0;
uniform float enrosca = 1.7;      // vueltas de cada brazo por cada multiplicar por e la distancia
uniform float opaco = 0.34;
uniform float hondo = 0.0;        // metros de la mancha oscura del centro
uniform float forma = 1.0;        // 0..1: se abre
uniform float rompe = 0.0;        // 0..1: se borra desde el centro

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * radio * 1.06;
	float r = length(p);
	float f = fwidth(r) + 0.001;
	float borde = radio * forma;
	float a = atan(p.y, p.x) / 6.2831853;
	float l = log(max(r, 0.08));
	// brazos: trazos gordos que se afilan hacia el centro, partidos para que se vea hacia donde corren
	float g = a * brazos + l * enrosca + reloj * 0.35 * tira;
	float cual = floor(g);
	float inclina = sqrt(1.0 + pow(enrosca * 6.2831853 / brazos, 2.0));
	float lado = abs(fract(g) - 0.5) / brazos * 6.2831853 * r / inclina;
	float corre = fract(l * 1.15 + reloj * tira + fract(cual * 0.381) );
	float talle = smoothstep(0.0, 0.55, corre) * (1.0 - smoothstep(0.80, 0.86, corre));
	float ancho = (0.030 + 0.070 * smoothstep(0.3, radio, r)) * talle;
	float trazo = (1.0 - smoothstep(ancho, ancho + f, lado)) * step(0.004, ancho);
	float filo = (1.0 - smoothstep(ancho + 0.035, ancho + 0.035 + f, lado)) * step(0.004, ancho);
	// aros finos que se cierran
	float q = abs(fract(l * 1.6 + reloj * 0.8 * tira) - 0.5) / 1.6 * r;
	float aro = (1.0 - smoothstep(0.016, 0.016 + f, q)) * 0.55;
	float dentro = 1.0 - smoothstep(borde - f, borde, r);
	float negro = 1.0 - smoothstep(hondo - f, hondo + f, r);
	negro *= step(0.01, hondo);
	float linea = 1.0 - smoothstep(0.050, 0.050 + f, abs(r - borde));
	float raya = 1.0 - smoothstep(0.090, 0.090 + f, abs(r - borde));
	vec3 c = mix(color, fondo, clamp(1.0 - r / max(borde, 0.1), 0.0, 1.0) * 0.8);
	c = mix(c, color * 0.6, aro);
	c = mix(c, tinta, filo);
	c = mix(c, vivo, trazo);
	c = mix(c, fondo, negro);
	c = mix(c, tinta, raya);
	c = mix(c, color, linea);
	float al = opaco * (0.55 + 0.9 * clamp(1.0 - r / max(borde, 0.1), 0.0, 1.0));
	al = max(al, max(aro * 0.7, max(filo, negro * 0.95))) * dentro;
	al = max(al, raya);
	ALBEDO = c;
	ALPHA = al * smoothstep(rompe * 1.15 - 0.12, rompe * 1.15, r / radio + 0.001 + (rompe <= 0.0 ? 1.0 : 0.0)) * (1.0 - rompe * rompe);
}
