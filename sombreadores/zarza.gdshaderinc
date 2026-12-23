// Comun a las plantas de la fruta Zarza (ZarzaMalla). COLOR: su color; CUSTOM0: de donde brota (xyz) y cuando (w).
// Con FLEXIBLE, VERTEX va respecto al eje y CUSTOM0.w es la parte del largo: el tubo se dobla por `puntos`.
uniform float crece = 1.0;        // 0 bajo tierra, 1 entera
uniform float afila = 0.12;       // parte de la planta que esta a medio salir mientras crece
uniform float seca = 0.0;         // 1: marchita
uniform float mece = 0.0;         // metros que la mueve la brisa por metro de altura
#ifdef FLEXIBLE
uniform vec3 puntos[16];
uniform vec3 lados[16];
#endif

// Tamano de lo que nace en `t`: sale de la nada, se pasa un poco y se queda
float brota(float t) {
	float k = clamp((crece * (1.0 + afila) - t) / afila, 0.0, 1.0);
	return k * k * (3.0 - 2.0 * k) + 0.20 * sin(k * 3.14159);
}

vec3 nace(vec3 color) {
	return mix(color, vec3(0.50, 0.38, 0.24) * (0.50 + 0.85 * dot(color, vec3(0.3, 0.6, 0.1))), seca);
}

#ifdef FLEXIBLE
void coloca(inout vec3 v, inout vec3 n, vec4 base, float gordo) {
	float s = clamp(min(base.w, crece * (1.0 + afila)), 0.0, 0.9999) * 15.0;
	int i = int(s);
	float f = s - float(i);
	vec3 p1 = puntos[i];
	vec3 p2 = puntos[i + 1];
	vec3 p0 = i > 0 ? puntos[i - 1] : p1 * 2.0 - p2;
	vec3 p3 = i < 14 ? puntos[i + 2] : p2 * 2.0 - p1;
	vec3 m1 = (p2 - p0) * 0.5;
	vec3 m2 = (p3 - p1) * 0.5;
	float f2 = f * f;
	float f3 = f2 * f;
	vec3 c = p1 * (2.0 * f3 - 3.0 * f2 + 1.0) + m1 * (f3 - 2.0 * f2 + f) + p2 * (3.0 * f2 - 2.0 * f3) + m2 * (f3 - f2);
	vec3 t = p1 * (6.0 * f2 - 6.0 * f) + m1 * (3.0 * f2 - 4.0 * f + 1.0) + p2 * (6.0 * f - 6.0 * f2) + m2 * (3.0 * f2 - 2.0 * f);
	t = normalize(t + vec3(0.0, 1e-5, 0.0));
	vec3 l = mix(lados[i], lados[i + 1], f);
	l = normalize(l - t * dot(l, t) + vec3(1e-6, 0.0, 0.0));
	vec3 b = cross(l, t);
	n = normalize(l * n.x + t * n.y + b * n.z);
	v = c + (l * v.x + t * v.y + b * v.z) * gordo;
}
#else
void coloca(inout vec3 v, inout vec3 n, vec4 base, float gordo) {
	v = mix(base.xyz, v, gordo);
	float a = mece * max(v.y, 0.0);
	v.xz += a * vec2(sin(TIME * 1.9 + base.x * 2.7 + base.z), cos(TIME * 1.5 + base.z * 2.3));
}
#endif
