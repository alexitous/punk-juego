shader_type spatial;
// Sombreado de dibujo: dos tonos con la luz pegada a la camara, para que la sombra caiga siempre como en la hoja.
render_mode unshaded, shadows_disabled;

uniform sampler2D textura : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec3 tinte : source_color = vec3(1.0);
uniform vec3 color_zona : source_color = vec3(1.0);   // tine solo donde la textura tiene un cuarto de opacidad: el panuelo y la cinta de los marines
uniform vec3 color_sombra : source_color = vec3(0.70, 0.63, 0.72);
uniform float corte = 0.06;
uniform float suave = 0.03;
uniform float metal = 0.0;
uniform float destello = 0.0;   // 0..1: fogonazo al recibir un golpe
uniform vec3 hacia_luz = vec3(-0.42, 0.58, 0.70);
uniform float papel = 0.0;      // 1: sin color, como un dibujo a tinta sobre un recorte (Recorte)
uniform float bronce = 0.0;     // 0..1: la piel se le hace de bronce de campana, batido a martillo (rama Armadura de Temple)
uniform vec3 tono_bronce : source_color = vec3(0.74, 0.50, 0.21);

void fragment() {
	vec4 pinta = texture(textura, UV);
	vec3 base = pinta.rgb * mix(vec3(1.0), color_zona, clamp(1.34 * (1.0 - pinta.a), 0.0, 1.0));
	base = mix(base, vec3(0.30 + 0.85 * dot(base, vec3(0.30, 0.55, 0.15))), papel) * tinte;
	vec3 n = normalize(NORMAL);
	float brilla = metal;
	if (bronce > 0.004) {
		// va cubriendo el cuerpo a manchas; cada una es un martillazo, con su propia inclinacion
		vec2 u = UV * 34.0;
		vec2 celda = floor(u);
		vec2 azar = fract(sin(vec2(dot(celda, vec2(12.7, 31.1)), dot(celda, vec2(26.9, 18.3)))) * 4375.5);
		float cubre = smoothstep(azar.x * 0.8 + 0.12, azar.x * 0.8 - 0.06, 1.0 - bronce) * step(0.02, bronce);
		cubre = max(cubre, step(0.98, bronce));
		n = normalize(n + vec3(azar - 0.5, 0.0) * 0.55 * cubre);
		float claro = dot(base, vec3(0.30, 0.55, 0.15));
		base = mix(base, tono_bronce * (0.62 + 0.62 * claro), cubre * 0.92);
		brilla = max(metal, cubre);
	}
	vec3 l = normalize(hacia_luz);
	float luz = smoothstep(corte - suave, corte + suave, dot(n, l));
	vec3 c = mix(base * color_sombra, base, luz);
	float nh = dot(n, normalize(l + VIEW));
	c += (1.0 - c) * 0.34 * brilla * smoothstep(0.89, 0.91, nh);
	c = mix(c, vec3(0.94), brilla * luz * smoothstep(0.968, 0.978, nh));
	ALBEDO = mix(c, vec3(1.0, 0.86, 0.80), destello * 0.75);
}
