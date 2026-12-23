shader_type sky;

uniform vec3 horizonte : source_color = vec3(0.93, 0.91, 0.86);
uniform vec3 arriba : source_color = vec3(0.55, 0.71, 0.80);

void sky() {
	float t = clamp(EYEDIR.y * 1.35, 0.0, 1.0);
	COLOR = mix(horizonte, arriba, pow(t, 0.72));
}
