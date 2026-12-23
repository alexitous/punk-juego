shader_type spatial;
// El hilo rojo: una cinta sin forma propia que pasa por los puntos que se le dan y mira siempre a la camara. Lleva su borde de tinta y dos
// cabos retorcidos. De lejos no adelgaza mas de lo que se lee en un movil. UV.x: lado (-1..1); UV.y: a lo largo.
// Con `corro` es un hilvan que entra y sale del suelo: un redondel (el limite hasta el que llega quien esta cosido) o una linea (la de corte).
render_mode unshaded, shadows_disabled, cull_disabled, world_vertex_coords;

uniform vec3 puntos[14];
uniform float ancho = 0.045;      // radio, en metros
uniform float minimo = 0.0052;    // radio por metro de distancia a la camara
uniform float largo = 1.0;
uniform float tension = 0.0;      // 0 flojo, 1 a punto de romperse: mas grueso y mas vivo
uniform float desde = 0.0;
uniform float hasta = 1.0;
uniform float gasta = 0.0;        // 0 entero, 1 sin grosor
uniform vec3 color : source_color = vec3(0.80, 0.08, 0.14);
uniform vec3 vivo : source_color = vec3(0.98, 0.17, 0.16);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform vec4 corro = vec4(0.0);   // centro y radio; radio 0: la curva de los puntos; negativo: una linea de ese medio largo hacia `tirante`
uniform float puntadas = 28.0;
uniform float dadas = 1.0;        // 0..1: parte de ellas que ya se ve
uniform vec3 tirante = vec3(0.0); // junto a este punto, las puntadas aguantan el tiron
varying float v_junto;
varying float v_borde;
varying float v_metros;

vec3 curva(float s) {
	float x = clamp(s, 0.0, 1.0) * 13.0;
	int i = int(min(floor(x), 12.0));
	float f = x - float(i);
	vec3 a = puntos[max(i - 1, 0)];
	vec3 b = puntos[i];
	vec3 c = puntos[i + 1];
	vec3 d = puntos[min(i + 2, 13)];
	return 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f);
}

void vertex() {
	float s = mix(desde, hasta, UV.y);
	vec3 p;
	vec3 t;
	v_junto = tension;
	if (corro.w > 0.0) {
		float g = 6.2831853 * UV.y;
		p = corro.xyz + vec3(cos(g), 0.0, sin(g)) * corro.w;
		v_junto = tension * smoothstep(1.7, 0.3, distance(p.xz, tirante.xz));
		p.y += (0.075 + 0.10 * v_junto) * sin(3.14159 * clamp(fract(UV.y * puntadas) / 0.70, 0.0, 1.0));
		t = vec3(-sin(g), 0.0, cos(g));
	} else if (corro.w < 0.0) {
		p = corro.xyz + tirante * (UV.y * 2.0 - 1.0) * corro.w;
		p.y += 0.06 * sin(3.14159 * clamp(fract(UV.y * puntadas) / 0.70, 0.0, 1.0));
		t = tirante;
	} else {
		p = curva(s);
		t = curva(min(s + 0.012, 1.0)) - curva(max(s - 0.012, 0.0));
		t = normalize(t + vec3(0.00001, 0.00002, 0.0));
	}
	vec3 ojo = CAMERA_POSITION_WORLD - p;
	float d = max(length(ojo), 0.05);
	vec3 lado = cross(t, ojo / d);
	lado = normalize(lado + vec3(0.00001, 0.0, 0.0));
	float r = max(ancho, minimo * d) * (1.0 + 0.30 * v_junto) * (1.0 - gasta);
	float b = 0.0085 * clamp(d / 3.6, 0.6, 3.6) * (1.0 - gasta);
	v_borde = r / max(r + b, 0.0001);
	v_metros = s * largo;
	VERTEX = p + lado * UV.x * (r + b);
}

void fragment() {
	float u = UV.x / v_borde;
	bool cabo = false;
	if (corro.w != 0.0) {
		float g = UV.y * puntadas;
		float q = fract(g) / 0.70;
		float cual = (floor(g) + 0.5) / puntadas;
		if (q > 1.0 || (corro.w > 0.0 ? cual : abs(cual * 2.0 - 1.0)) > dadas) {
			discard;
		}
		cabo = q < 0.06 || q > 0.94;
	}
	float x = v_metros * 7.0 + u * 0.55;
	vec3 base = mix(color, vivo, v_junto);
	vec3 c = base * mix(mix(0.58, 1.0, step(0.26, fract(x))), 0.92, smoothstep(0.35, 0.9, fwidth(x)));
	c = mix(c, c * 0.72, step(0.42, u));
	ALBEDO = (abs(u) > 1.0 || cabo) ? tinta : c;
}
