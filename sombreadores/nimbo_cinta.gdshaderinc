// Lo comun a las cintas de Nimbo (rayos, viento, estela): miran a la camara y doblan en inglete, sin hueco en los quiebros.
// Capas de una cinta: 0 tinta (mas ancha y detras), 1 cuerpo, 2 luz. Como la tinta va siempre detras, las ramas se funden sin raya.
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform float borde = 0.017;        // grosor de la tinta a 3,6 m, en metros

float azar(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// Hacia donde y cuanto se separa el canto de la cinta en una esquina: entra por d1 y sale por d2
vec3 costado(vec3 d1, vec3 d2, vec3 vista) {
	vec3 n1 = normalize(cross(d1, vista) + vec3(1e-6));
	vec3 n2 = normalize(cross(d2, vista) + vec3(1e-6));
	vec3 m = n1 + n2;
	m = dot(m, m) > 1e-3 ? normalize(m) : n1;
	return m / max(dot(m, n1), 0.42);
}

// La tinta engorda con la distancia para que se siga viendo en la pantalla
float grueso_tinta(float lejos) {
	return borde * clamp(lejos / 3.6, 0.6, 3.6);
}

// Cada capa, un pelo mas cerca de la camara que la anterior; en las anchas, mas: vistas de cerca se retuercen y se taparian
float delante(float capa, float lejos, float ancho_) {
	return capa * max(0.012 * max(1.0, lejos / 4.0), ancho_ * 0.13);
}
