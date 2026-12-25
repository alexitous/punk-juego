shader_type spatial;
// La bruma de colores de La Bisagra: nubecillas de dos tonos que dan siempre la cara, recortadas como las del cielo. Nacen en los remolinos, suben, se abren y el aire se las va comiendo; de cerca desaparecen, que no tapen.
// VERTEX: de donde sale. UV: su esquina, de -1 a 1. COLOR: su tono y, en a, lo espesa que es. UV2: metros que sube por 100 mas lo que mide, y su turno.
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform;

uniform sampler2D ondas : filter_linear_mipmap, repeat_enable;
uniform vec3 aire = vec3(0.74, 0.90, 0.97);
uniform float espesor = 2600.0;
uniform float claro = 60.0;
uniform float t = 0.0;
varying vec4 tono;
varying vec2 suyo;      // su turno y lo comida que va

void vertex() {
	float f = fract(t * 0.050 + UV2.y);
	vec3 c = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sube = floor(UV2.x * 0.01);
	c.y += sube * f;
	c.x += sube * 0.34 * fract(UV2.y * 7.7) * f * f;
	float mide = (UV2.x - sube * 100.0) * (0.26 + 0.94 * f);
	float d = distance(c, CAMERA_POSITION_WORLD);
	tono = vec4(mix(COLOR.rgb, aire, 0.62 * (1.0 - exp(-max(d - claro, 0.0) / espesor))), COLOR.a * smoothstep(0.0, 0.10, f) * smoothstep(34.0, 105.0, d));
	suyo = vec2(UV2.y, smoothstep(0.42, 1.0, f));
	VERTEX = (VIEW_MATRIX * vec4(c, 1.0)).xyz + vec3(UV * mide, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float n = texture(ondas, UV * 0.15 + vec2(suyo.x * 7.3, suyo.x * 3.1 - t * 0.008)).a - 0.5;
	// el borde, en gajos redondos
	float gajos = abs(sin(atan(UV.y, UV.x + 1e-4) * 2.5 + suyo.x * 19.0)) * 0.13;
	float r = length(UV * vec2(1.0, 1.12)) - gajos + n * 0.46 + suyo.y * 0.72;
	float w = max(fwidth(r), 0.012);
	float luz = UV.y * 0.80 - UV.x * 0.34 + n * 0.75 + 0.06;
	ALBEDO = mix(tono.rgb, mix(tono.rgb, vec3(1.0), 0.66), smoothstep(-w, w, luz));
	ALPHA = tono.a * (1.0 - smoothstep(0.66 - w, 0.66 + w, r));
}
