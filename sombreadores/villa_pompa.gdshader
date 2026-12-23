shader_type spatial;
// Pompa de jabon: un cuadro que mira a la camara, con el borde irisado y dos reflejos. Todas van en un MultiMesh y suben solas.
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_draw_never, cull_disabled;

uniform float alto = 9.0;     // metros que suben antes de volver abajo
varying flat float semilla;
varying float se_ve;

void vertex() {
	semilla = fract(float(INSTANCE_ID) * 0.61803);
	float t = TIME * (0.022 + 0.018 * semilla) + semilla * 7.0;
	float u = fract(t);
	vec3 c = MODEL_MATRIX[3].xyz;
	c.y += u * alto;
	c.x += sin(TIME * 0.31 + semilla * 40.0) * 0.5 + sin(u * 9.0 + semilla * 17.0) * 0.7;
	c.z += cos(TIME * 0.27 + semilla * 23.0) * 0.5;
	se_ve = smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.90, 1.0, u)) * smoothstep(1.4, 3.6, distance(c, CAMERA_POSITION_WORLD));   // de cerca estorbaria
	float r = length(MODEL_MATRIX[0].xyz) * (1.0 + 0.03 * sin(TIME * 2.1 + semilla * 50.0));
	vec3 lado = INV_VIEW_MATRIX[0].xyz;
	vec3 sube = INV_VIEW_MATRIX[1].xyz;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(c + (lado * VERTEX.x + sube * VERTEX.y) * r, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / TAU;
	vec3 iris = 0.72 + 0.28 * cos(TAU * (a * 2.0 + r * 0.45 + semilla + vec3(0.0, 0.36, 0.68)));
	float borde = smoothstep(0.62, 0.95, r);
	float hilo = smoothstep(0.90, 0.955, r);
	float gajo = smoothstep(0.35, 0.80, r) * (0.55 + 0.45 * sin(a * TAU * 2.0 + semilla * 30.0));
	float brillo = 1.0 - smoothstep(0.09, 0.17, length((p - vec2(-0.42, -0.50)) * vec2(1.0, 1.5)));
	brillo = max(brillo, 0.6 * (1.0 - smoothstep(0.03, 0.09, length(p - vec2(0.52, 0.46)))));
	vec3 c = mix(iris, vec3(0.62, 0.70, 0.90), hilo * 0.55);
	ALBEDO = mix(c, vec3(1.0), brillo);
	ALPHA = max(0.09 + 0.46 * gajo * borde + 0.20 * gajo + 0.46 * hilo, brillo * 0.95) * (1.0 - smoothstep(0.965, 1.0, r)) * se_ve;
}
