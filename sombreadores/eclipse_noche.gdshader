shader_type spatial;
// La noche de la Totalidad. El mismo sombreador hace dos cosas, segun `cupula`:
// 0: una capa que se pone encima de las mallas del escenario y las oscurece. Los luchadores y todos los efectos se quedan a plena luz.
// 1: una cupula alrededor de la camara con el cielo del eclipse, que tapa el de la escena sin tocarlo.
// El sol negro lo pintan las dos, en la misma direccion: asi cuelga delante de las casas y se ve aunque no se vea el cielo.
// El paso del dia a la noche es el borde de una luna enorme que cruza la pantalla: `pasa` va de 0 (dia) a 1 (noche) y a 2 (dia otra vez).
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, skip_vertex_transform;

uniform float cupula = 0.0;
uniform float pasa = 0.0;
uniform float reloj = 0.0;
uniform vec3 hacia = vec3(0.0, 0.15, -0.99);     // donde esta el sol negro
uniform float sale = 1.0;                         // 0..1: la corona se abre
uniform float diamante = 0.0;                     // 0..1: el ultimo rayo de sol, al final
uniform float lejos = 200.0;                      // radio de la cupula: que quepa en lo que ve la camara
uniform float cerca = 11.0;                       // metros a los que cuelga el sol: lo que este mas cerca lo tapa
uniform float oscuro = 0.69;                      // mas no: lo casi negro, como la tinta, dejaria de verse en el suelo
uniform vec3 noche : source_color = vec3(0.072, 0.050, 0.195);
uniform vec3 rescoldo : source_color = vec3(0.330, 0.070, 0.085);   // lo que mira al sol negro coge su color
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);
uniform vec3 carmesi : source_color = vec3(0.82, 0.12, 0.13);
uniform vec3 oro : source_color = vec3(1.0, 0.70, 0.12);
uniform vec3 claro : source_color = vec3(1.0, 0.96, 0.74);

const float TALLA = 0.110;                        // radio del sol negro: algo mas de 6 grados

varying vec3 v_dir;
varying float v_luz;

void vertex() {
	vec3 p = (MODELVIEW_MATRIX * vec4(VERTEX * (cupula > 0.5 ? lejos : 1.0), 1.0)).xyz;
	v_dir = mat3(INV_VIEW_MATRIX) * p;
	v_luz = cupula > 0.5 ? 0.0 : 0.6 * smoothstep(0.18, 0.60, dot(normalize(MODEL_NORMAL_MATRIX * NORMAL), hacia));
	VERTEX = p * 0.9994;       // un pelo mas cerca de la camara: la capa esta donde la pared, y si no parpadearian las dos
}

float punta(float a, float n, float fase) {
	float k = a / TAU * n + fase;
	float tri = 1.0 - abs(fract(k) * 2.0 - 1.0);
	return tri * (mod(floor(k), 2.0) < 0.5 ? 1.0 : 0.55);
}

vec2 azar2(vec2 c) {
	return fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)))) * 43758.5453);
}

// Todo el horizonte es una puesta de sol, como en un eclipse de verdad; por encima, noche cerrada con estrellas
vec3 cielo(vec3 d) {
	float az = atan(d.x, d.z);
	float e = d.y + 0.007 * sin(az * 11.0 + 0.6) + 0.004 * sin(az * 29.0 + 1.7);
	float w = fwidth(d.y) + 1e-5;
	vec3 c = vec3(0.030, 0.022, 0.075);
	c = mix(vec3(0.050, 0.034, 0.120), c, smoothstep(0.40 - w, 0.40, e));
	c = mix(vec3(0.085, 0.045, 0.175), c, smoothstep(0.235 - w, 0.235, e));
	c = mix(vec3(0.185, 0.060, 0.205), c, smoothstep(0.135 - w, 0.135, e));
	c = mix(vec3(0.430, 0.095, 0.170), c, smoothstep(0.078 - w, 0.078, e));
	c = mix(vec3(0.830, 0.260, 0.110), c, smoothstep(0.042 - w, 0.042, e));
	c = mix(vec3(1.000, 0.620, 0.170), c, smoothstep(0.017 - w, 0.017, e));
	// estrellas grandes y pocas, en rombo; laten despacio
	vec2 g = vec2(az * 17.0 * 0.95, asin(clamp(d.y, -1.0, 1.0)) * 17.0);
	vec2 q = floor(g);
	vec2 z = azar2(q);
	vec2 f = abs(fract(g) - 0.25 - 0.5 * z);
	float talla = (0.045 + 0.075 * fract(z.x * 7.3)) * (0.75 + 0.25 * sin(reloj * 3.0 + z.y * 40.0));
	float brilla = step(0.52, fract(z.y * 13.7)) * step(0.115, d.y);
	float estrella = 1.0 - smoothstep(talla * 0.8, talla, f.x + f.y + 2.2 * min(f.x, f.y));
	c = mix(c, vec3(0.96, 0.93, 0.86), estrella * brilla);
	return c;
}

// El sol negro con su corona. En `tapa` deja cuanto cubre
vec3 sol(vec3 d, out float tapa) {
	vec3 h = normalize(hacia);
	vec3 lado = normalize(vec3(-h.z, 0.0, h.x));
	vec2 p = vec2(dot(d, lado), dot(d, cross(lado, h))) / TALLA;
	float r = length(p);
	float wr = fwidth(r) + 1e-5;       // fuera de los `if`: dentro, las derivadas no valen
	vec3 c = vec3(0.42, 0.085, 0.185);
	tapa = 0.0;
	if (dot(d, h) > 0.93) {
		float a = atan(p.y, p.x);
		float larga = (0.72 + 0.60 * cos(a) * cos(a)) * sale;       // mas larga hacia los lados
		float late = 1.0 + 0.07 * sin(reloj * 2.6);
		float c1 = 1.05 + 1.35 * larga * late * punta(a, 18.0, reloj * 0.10);
		float c2 = 1.05 + 0.92 * larga * punta(a, 18.0, -reloj * 0.14 + 0.5);
		float c3 = 1.05 + 0.50 * larga * late * punta(a, 24.0, reloj * 0.22);
		tapa = 1.0 - smoothstep(c1 - wr, c1 + wr, r);
		c = mix(c, vec3(0.900, 0.330, 0.100), 1.0 - smoothstep(c2 - wr, c2 + wr, r));
		c = mix(c, oro, 1.0 - smoothstep(c3 - wr, c3 + wr, r));
		c = mix(c, claro, 1.0 - smoothstep(1.085 - wr, 1.085, r));
		c = mix(c, vec3(0.016, 0.011, 0.030), 1.0 - smoothstep(1.0 - wr, 1.0, r));
		if (diamante > 0.0) {   // el anillo de diamante: una estrella de cuatro puntas en el filo
			vec2 b = p - vec2(0.76, 0.65);
			vec2 s = abs(b);
			float t = 1.9 * diamante;
			float k = s.x + s.y + 7.0 * min(s.x, s.y);
			float m = 1.0 - smoothstep(t - wr * 3.0, t, k);
			tapa = max(tapa, m);
			c = mix(c, oro, m);
			c = mix(c, vec3(1.0, 0.99, 0.92), 1.0 - smoothstep(t * 0.66 - wr * 3.0, t * 0.66, k));
			c = mix(c, vec3(1.0, 0.99, 0.92), 1.0 - smoothstep(0.30 * diamante - wr, 0.30 * diamante, length(b)));
		}
	}
	return c;
}

// Lo que se ve de noche en esa direccion: color y cuanto tapa lo de detras
vec4 de_noche(vec3 v, float suelo) {
	vec3 d = normalize(v);
	float tapa;
	vec3 s = sol(d, tapa);
	if (cupula > 0.5) {
		return vec4(mix(cielo(d), s, tapa), 1.0);
	}
	tapa *= smoothstep(cerca, cerca + 0.5, length(v)) * smoothstep(0.20, 0.30, suelo + v.y);   // ni en lo cercano ni en el suelo
	return vec4(mix(mix(noche, rescoldo, v_luz), s, tapa), mix(oscuro, 1.0, tapa));
}

// La luna que cruza la pantalla: distancia a su borde, negativa por dentro. En `q` deja el sitio visto desde su centro
float luna(vec2 s, float D, out vec2 q) {
	float R = D * 1.25;
	q = s - normalize(vec2(1.0, 0.32)) * (1.0 - pasa) * (R + D + 0.30);
	return length(q) - R;
}

void fragment() {
	vec4 n = de_noche(v_dir, CAMERA_POSITION_WORLD.y);
	if (abs(pasa - 1.0) > 1e-4) {        // solo mientras entra y sale: el borde de la luna, con su corona
		vec2 asp = vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0);
		float px = 2.0 / VIEWPORT_SIZE.y;
		vec2 q;
		float r = luna((SCREEN_UV * 2.0 - 1.0) * asp, length(asp), q);
		float a = atan(q.y, q.x) * 34.0 / TAU;
		float p1 = 0.05 + 0.24 * (1.0 - abs(fract(a) * 2.0 - 1.0));
		float p2 = 0.05 + 0.14 * (1.0 - abs(fract(a + 0.5) * 2.0 - 1.0));
		vec3 c = mix(tinta, carmesi, 1.0 - smoothstep(-px, 0.0, r - p1));
		c = mix(c, oro, 1.0 - smoothstep(-px, 0.0, r - p2));
		c = mix(c, claro, 1.0 - smoothstep(-px, 0.0, r - 0.03));
		n = mix(vec4(c, 1.0 - smoothstep(-px, 0.0, r - p1 - 0.018)), n, 1.0 - smoothstep(-px, 0.0, r));
	}
	ALBEDO = n.rgb;
	ALPHA = n.a;
}
