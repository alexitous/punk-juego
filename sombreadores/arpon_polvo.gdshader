shader_type spatial;
// Nubecilla de polvo de tebeo: varios bultos a dos tonos con su linea parda. Siempre de cara a la camara y sin transparencias.
// La vida de cada una llega en INSTANCE_CUSTOM.y; los bultos se deshacen de uno en uno.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 claro : source_color = vec3(0.86, 0.80, 0.70);
uniform vec3 oscuro : source_color = vec3(0.70, 0.61, 0.52);
uniform vec3 linea : source_color = vec3(0.40, 0.32, 0.27);
varying flat float azar;
varying flat float vida;

void vertex() {
	vec3 c = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	azar = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453);
	vida = INSTANCE_CUSTOM.y;
	c.xy += VERTEX.xy * length(MODEL_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX * vec4(c, 1.0);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float dentro = 9.0;           // distancia al borde, en unidades del cuadro: negativa dentro
	vec2 fuera = vec2(0.0);
	for (int i = 0; i < 5; i++) {
		float f = float(i);
		float a = azar * 6.28 + f * 1.257;
		float q = fract(azar * 7.0 + f * 0.37);
		vec2 o = vec2(cos(a), sin(a) * 0.62) * (i == 0 ? 0.0 : 0.46);
		float r = (i == 0 ? 0.50 : 0.26 + 0.16 * q) * (1.0 - smoothstep(0.30 + 0.35 * q, 0.75 + 0.25 * q, vida));
		float d = length(p - o) - r;
		if (d < dentro) {
			dentro = d;
			fuera = (p - o) / max(r, 0.01);
		}
	}
	if (dentro > 0.0) {
		discard;
	}
	float luz = dot(fuera, normalize(vec2(-0.5, 0.8)));
	vec3 c = mix(oscuro, claro, step(-0.12, luz));
	ALBEDO = dentro > -0.055 ? linea : c;
}
