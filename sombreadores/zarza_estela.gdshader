shader_type spatial;
// Estela del Latigo: media luna que va detras de la punta y se afila hacia la cola.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform float pasa = 0.6;          // por donde va la punta: 0 al empezar el arco, 1 al acabarlo
uniform float cola = 0.62;
uniform vec3 color : source_color = vec3(0.55, 0.74, 0.30);
uniform vec3 tinta : source_color = vec3(0.05, 0.04, 0.047);

void fragment() {
	float d = (pasa - UV.x) / cola;
	float gordo = clamp(1.0 - d, 0.0, 1.0) * clamp(d * 9.0, 0.0, 1.0) * step(0.0, d);
	float y = 1.0 - UV.y;
	float w = fwidth(UV.y) + 0.001;
	float banda = 1.0 - smoothstep(gordo - w, gordo, y);
	float raya = 1.0 - smoothstep(0.07 * gordo, 0.07 * gordo + w, y);
	float trazo = step(0.45, y / max(gordo, 0.001)) * step(y / max(gordo, 0.001), 0.56);
	ALBEDO = mix(color, tinta, max(raya, trazo * 0.55));
	ALPHA = banda * mix(0.62, 0.95, raya) * step(0.02, gordo);
}
