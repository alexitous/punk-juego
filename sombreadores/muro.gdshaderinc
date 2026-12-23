// Muro de celdas de vidrio. UV.x: 0 centro de la celda, 1 borde. CUSTOM0: centro de la celda y numero al azar.
// UV2.x: 1 si ese lado da al exterior del muro. UV2.y: 0 en las caras y de 1 a 2 a lo ancho del canto.
uniform float curva = 5.0;       // radio del arco
uniform float alto = 2.9;
uniform float forma = 1.0;       // 0..1: las celdas brotan desde el pie hacia los extremos
uniform float rompe = 0.0;       // 0..1: se deshace en losas sueltas
uniform vec3 arrastre = vec3(0.0);   // metros que recorren las losas al romperse
uniform float carga = 0.0;       // 0..1: las celdas se llenan de abajo arriba, como un panal de miel
uniform float temblor = 0.0;     // metros
uniform vec4 golpes[6];          // punto del impacto, en metros, y segundos desde entonces
uniform float fuerzas[6];        // negativa si el golpe viene de dentro
uniform vec3 vidrio : source_color = vec3(0.33, 0.83, 0.74);
uniform vec3 canto : source_color = vec3(0.86, 1.0, 0.52);
uniform vec3 tinta : source_color = vec3(0.03, 0.25, 0.25);
uniform vec3 miel : source_color = vec3(0.98, 0.62, 0.10);

varying vec4 v_luz;              // impacto, onda, carga y destello al llenarse
varying float v_hay;
varying vec3 v_celda;            // centro de la celda
varying vec3 v_punto;

// pow() con base negativa no esta definido: en algunos moviles sale basura
float cuad(float x) {
	return x * x;
}

vec3 gira(vec3 p, vec3 eje, float a) {
	return p * cos(a) + cross(eje, p) * sin(a) + eje * dot(eje, p) * (1.0 - cos(a));
}

void vertex() {
	vec3 c = CUSTOM0.xyz;
	float azar = CUSTOM0.w;
	float azar2 = fract(azar * 17.31);
	vec3 fuera = normalize(vec3(c.x, 0.0, c.z + curva));
	float lejos = length(vec2(c.x * 0.9, c.y)) / 3.4;
	float t = clamp((forma * 1.45 - lejos - azar * 0.12) / 0.30, 0.0, 1.0);
	float talla = 1.0 - pow(1.0 - t, 3.0) + 0.22 * sin(t * PI);
	float roto = clamp(rompe * 1.5 - azar * 0.5, 0.0, 1.0);
	talla *= 1.0 - roto * roto;
	float luz = 0.0;
	float aro = 0.0;
	float hunde = 0.0;
	for (int i = 0; i < 6; i++) {
		float s = golpes[i].w;
		if (s < 0.8) {
			float d = distance(c, golpes[i].xyz);
			float onda = exp(-cuad((d - s * 6.5) / 0.40)) * (1.0 - s / 0.8);
			float foco = exp(-cuad(d / 0.66)) * exp(-s * 4.5);
			luz += foco * 1.5 * abs(fuerzas[i]);
			aro += onda * abs(fuerzas[i]);
			hunde += (onda * 0.06 + foco * 0.12) * fuerzas[i];
		}
	}
	float umbral = 0.03 + 0.80 * c.y / alto + 0.11 * azar;
	float llena = smoothstep(umbral, umbral + 0.05, carga);
	v_luz = vec4(luz + (1.0 - smoothstep(0.55, 1.0, t)) * 0.9, aro, llena, llena * (1.0 - smoothstep(umbral + 0.05, umbral + 0.20, carga)));
	v_hay = step(0.001, t) * (1.0 - cuad(roto * roto));
	v_celda = c;
	v_punto = VERTEX;
	vec3 p = (VERTEX - c) * talla * 0.985;
	// los cantos entre celdas solo se ven cuando estan sueltas
	if (UV2.y > 0.5 && UV2.x < 0.5 && roto < 0.001 && t > 0.999) {
		p = vec3(0.0);
	}
	vec3 eje = normalize(vec3(sin(azar * 91.0), cos(azar * 57.0), sin(azar2 * 23.0)));
	float vuelta = roto * (2.0 + 3.5 * azar2) * sign(azar - 0.5);
	p = gira(p, eje, vuelta);
	NORMAL = gira(NORMAL, eje, vuelta);
	c += fuera * (roto * (0.15 + 0.55 * azar2) - hunde) + arrastre * roto * (0.5 + 0.8 * azar);
	c.x += roto * (azar - 0.5) * 0.9;
	c.y -= roto * roto * (0.5 + 0.9 * azar2) + (1.0 - t) * 0.30;
	vec3 fase = vec3(azar, azar2, azar + azar2) * 40.0;
	c += (sin(vec3(71.0, 83.0, 67.0) * TIME + fase) * 0.6 + sin(vec3(47.0, 59.0, 53.0) * TIME) * 0.4) * temblor;
	VERTEX = c + p;
}

vec4 pinta(vec3 n, vec3 v, vec2 uv, vec2 uv2, float cara) {
	float canto_f = abs(dot(n, v));
	float fres = pow(max(0.0, 1.0 - canto_f), 2.4);
	float luz = clamp(v_luz.x, 0.0, 1.0);
	float onda = clamp(v_luz.y, 0.0, 1.0);
	float llena = v_luz.z;
	vec3 col;
	float a;
	float borde;
	if (uv2.y > 0.5) {
		// el grosor del vidrio: mas oscuro que las caras y con tinta en las dos aristas
		borde = smoothstep(0.55, 0.80, abs(uv2.y - 1.5) * 2.0);
		col = mix(mix(vec3(0.13, 0.60, 0.54), miel * 0.85, llena), tinta, borde);
		a = 0.86;
	} else {
		float w = fwidth(uv.x);
		float limite = mix(0.885, 0.79, uv2.x);
		borde = smoothstep(limite - w, limite + w, uv.x);
		col = mix(vidrio, vec3(0.92, 1.0, 0.97), 0.35 * fres);
		// mas cuerpo en el pie y en los extremos, para que se lea como un muro y no como una lamina
		float cuerpo = smoothstep(1.1, 0.0, v_punto.y) * 0.10 + smoothstep(1.2, 2.3, abs(v_punto.x)) * 0.08;
		a = 0.20 + 0.30 * fres + (uv.y - 0.5) * 0.08 + cuerpo + smoothstep(0.35, 0.90, uv.x) * 0.07;
		// reflejo de cristal: dos franjas inclinadas que se deslizan despacio
		float f = fract(dot(v_celda, vec3(0.26, 0.24, 0.10)) + dot(v, vec3(0.30, 0.45, 0.0)) - TIME * 0.05);
		float brillo = step(0.80, f) * step(f, 0.88) + step(0.905, f) * step(f, 0.925);
		col = mix(col, vec3(1.0), brillo * 0.75);
		a = max(a, brillo * 0.42);
		// carga: la celda se llena de miel, clara en el centro y tostada en el borde
		vec3 lleno = mix(vec3(1.0, 0.80, 0.30), miel, smoothstep(0.15, 0.85, uv.x));
		col = mix(col, lleno, llena);
		a = mix(a, 0.40 + 0.34 * uv.x * uv.x, llena);   // por el centro se ve a quien hay detras
		col = mix(col, canto, borde);
		a = mix(a, 0.66 + 0.25 * fres, borde);
		// contorno de tinta por fuera
		float linea = uv2.x * smoothstep(0.90 - w, 0.90 + w, uv.x);
		col = mix(col, tinta, linea);
		a = max(a, linea * 0.86);
		borde = max(borde, linea);
	}
	// impacto: las celdas tocadas se encienden y una onda recorre el muro (sobre fondo claro, lo oscuro es lo que destaca)
	col = mix(col, mix(vec3(0.05, 0.62, 0.56), vec3(0.74, 0.30, 0.04), llena), onda * 0.70);
	a = max(a, onda * 0.62);
	luz = max(luz, v_luz.w * 0.85);
	col = mix(col, mix(vec3(1.0, 0.90, 0.25), vec3(1.0, 1.0, 0.86), borde), luz);
	a = clamp(max(a, luz * 0.92), 0.0, 0.95);
	return vec4(col, a * max(cara, max(luz, onda * 0.8)));
}
