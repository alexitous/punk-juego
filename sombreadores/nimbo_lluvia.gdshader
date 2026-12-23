shader_type spatial;
// Lluvia de la nube: pocas gotas gruesas, de azul, que caen hasta el suelo. Una sola malla.
// CUSTOM0: sitio (x, z), retraso y velocidad. UV: lado y altura dentro de la gota.
render_mode unshaded, cull_disabled, shadows_disabled, world_vertex_coords;

uniform float caida = 2.9;          // de la panza al suelo
uniform float fuerza = 1.0;         // 0..1: parte de las gotas que caen
uniform vec3 agua : source_color = vec3(0.16, 0.34, 0.86);
uniform vec3 agua_clara : source_color = vec3(0.45, 0.62, 0.95);

varying float v_tono;

void vertex() {
	float e = length(MODEL_MATRIX[0].xyz);
	float f = fract(TIME * CUSTOM0.w + CUSTOM0.z);
	vec3 p = (MODEL_MATRIX * vec4(CUSTOM0.x, 0.0, CUSTOM0.y, 1.0)).xyz;
	float techo = p.y;
	p.y -= f * caida * e + UV.y * 0.36 * e;
	p.y = max(p.y, techo - caida * e + 0.02 * e);
	vec3 lado = normalize(cross(vec3(0.0, 1.0, 0.0), CAMERA_POSITION_WORLD - p) + vec3(1e-6));
	float w = 0.036 * e * (UV.y < 0.05 ? 0.1 : (UV.y > 0.95 ? 0.35 : 1.0)) * step(CUSTOM0.z, fuerza - 0.001);
	VERTEX = p + lado * UV.x * w;
	v_tono = step(0.6, fract(CUSTOM0.z * 7.0));
}

void fragment() {
	ALBEDO = mix(agua, agua_clara, v_tono);
}
