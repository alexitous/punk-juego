shader_type spatial;
// La bruma de colores de La Bisagra: motas blandas que dan siempre la cara. Suben de los remolinos y se deshacen; de lejos se juntan en un banco y de cerca desaparecen, que no tapen.
// VERTEX: de donde sale la mota. UV: su esquina, de -1 a 1. COLOR: su tono y, en a, lo espesa que es. UV2: lo que mide y su turno. NORMAL.y: los metros que sube.
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform;

uniform sampler2D ondas : filter_linear_mipmap, repeat_enable;
uniform vec3 aire = vec3(0.74, 0.90, 0.97);
uniform float espesor = 2600.0;
uniform float claro = 60.0;
uniform float t = 0.0;
varying vec4 tono;
varying float turno;

void vertex() {
	float f = fract(t * 0.055 + UV2.y);
	vec3 c = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	c.y += NORMAL.y * f;
	c.x += NORMAL.x * f;
	float mide = UV2.x * (0.55 + 0.75 * f);
	float d = distance(c, CAMERA_POSITION_WORLD);
	tono = vec4(mix(COLOR.rgb, aire, 0.75 * (1.0 - exp(-max(d - claro, 0.0) / espesor))), COLOR.a * smoothstep(0.0, 0.18, f) * (1.0 - smoothstep(0.55, 1.0, f)) * smoothstep(28.0, 95.0, d));
	turno = UV2.y;
	VERTEX = (VIEW_MATRIX * vec4(c, 1.0)).xyz + vec3(UV * mide, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float n = texture(ondas, UV * 0.11 + vec2(turno * 7.3, turno * 3.1 - t * 0.006)).a;
	float r = length(UV * vec2(1.0, 1.12)) + (n - 0.5) * 0.55;
	ALBEDO = mix(tono.rgb, vec3(1.0), 0.45 * smoothstep(0.55, 0.0, r));
	ALPHA = tono.a * (1.0 - smoothstep(0.42, 0.92, r));
}
