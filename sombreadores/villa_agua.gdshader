shader_type spatial;
// Agua de canales y mar: dos tonos con brillos de trazo que se mueven y espuma junto a la orilla. Opaca y sin luces, para que no cueste nada.
render_mode unshaded, shadows_disabled, fog_disabled;

uniform sampler2D luz : filter_linear, repeat_disable, hint_default_white;   // el mapa del suelo de su barrio: r sol; b lo cerca que queda la orilla
uniform vec4 zona = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec3 hondo = vec3(0.30, 0.66, 0.86);
uniform vec3 bajo = vec3(0.50, 0.86, 0.88);
uniform vec3 sombra = vec3(0.74, 0.80, 0.95);
uniform vec3 aire = vec3(0.74, 0.88, 0.97);
uniform vec3 orilla = vec3(0.82, 0.93, 0.85);     // donde ya se ve la arena
uniform vec3 veta = vec3(1.0);                    // las hebras de color que lleva la corriente, y cuanto se notan
uniform float fuerza = 0.0;
uniform float playa = 0.0;      // en las islas, metros de mar que abarca la b del mapa: orilla de arena, con el agua que sube y baja. 0: muelles de piedra, como en Albada
varying vec2 mundo;
varying float lejos;

void vertex() {
	vec3 sitio = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mundo = sitio.xz;
	if (playa > 0.0) {
		VERTEX.y += 0.04 * sin(TIME * 0.8);
	}
}

void fragment() {
	vec2 uv = (mundo - zona.xy) / zona.zw;
	vec2 l = texture(luz, uv).rb;
	float dentro = step(0.0, min(min(uv.x, uv.y), 1.0 - max(uv.x, uv.y))) * step(2.0, zona.z);
	l = mix(vec2(1.0, 0.0), l, dentro);
	if (playa > 0.0) {
		l.y = 1.0 - (1.0 - l.y) * (1.0 - l.y);      // viene en raiz, para que cerca de la orilla sea fino
	}
	float d = length(VERTEX);
	float t = TIME;
	float o = sin(mundo.x * 1.1 + t * 0.5 + 1.6 * sin(mundo.y * 0.55 + t * 0.23)) * sin(mundo.y * 1.5 - t * 0.42 + 1.4 * sin(mundo.x * 0.8 - t * 0.31));
	vec3 c = mix(hondo, bajo, smoothstep(0.0, 1.0, l.y));
	c *= mix(1.0, 1.10, smoothstep(0.15, 0.30, o));
	float h = sin(mundo.x * 0.30 - mundo.y * 0.21 + t * 0.10 + 2.1 * sin(mundo.y * 0.13 + t * 0.07 + 1.3 * sin(mundo.x * 0.17)));
	c = mix(c, veta, fuerza * (0.45 * smoothstep(0.62, 0.72, h + 0.10 * o) + 0.55 * smoothstep(0.90, 0.93, h + 0.06 * o)));
	float espuma = smoothstep(0.90, 0.94, l.y + 0.05 * o + 0.02 * sin(t * 0.9 + mundo.x + mundo.y));
	if (playa > 0.0) {
		// m: metros hasta donde llega el agua ahora. La arena baja 1 de cada 6: 4 cm de vaiven son 24 de orilla. Y cada diez segundos viene una ola
		float m = (1.0 - l.y) * playa + 0.24 * sin(t * 0.8);
		float a = 0.5 + 0.5 * sin(mundo.x * 0.37 + 1.9 * sin(mundo.y * 0.23)) * sin(mundo.y * 0.31 + 1.3 * sin(mundo.x * 0.19));
		float viene = 3.6 * (1.0 - fract(t * 0.10 + 0.35 * a));
		c = mix(orilla, c, smoothstep(0.0, 3.0, m));
		espuma = 1.0 - smoothstep(0.16, 0.26, m + 0.11 * o - 0.05);
		espuma = max(espuma, 0.8 * (1.0 - smoothstep(0.05, 0.13, abs(m - viene + 0.12 * o))) * (1.0 - smoothstep(2.4, 3.6, viene)) * smoothstep(0.30, 0.45, a + 0.2 * o)) * dentro;
	}
	c = mix(c, vec3(0.96, 1.0, 1.0), max(espuma, 0.75 * smoothstep(0.72, 0.80, o) * (1.0 - smoothstep(20.0, 60.0, d))));
	c *= mix(sombra, vec3(1.0), smoothstep(0.40, 0.60, l.x));
	ALBEDO = mix(c, aire, min(max(d - 24.0, 0.0) * 0.0045, 0.62));
}
