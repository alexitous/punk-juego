shader_type spatial;
// Capa que se pone encima de un cuerpo para que la noche de la Totalidad no lo oscurezca (marca su hueco en la plantilla de la imagen)
// y, si `grueso` es mayor que cero, le dibuja por fuera un filo de luz. Se dibuja lo primero de las transparencias, antes que la noche.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
stencil_mode write, compare_always, 1;

uniform vec3 color : source_color = vec3(1.0, 0.72, 0.16);
uniform float grueso = 0.0;
uniform float llama = 0.0;           // cuanto se agita el filo
uniform float hay = 1.0;

void vertex() {
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float g = grueso * hay * clamp(d / 3.6, 0.55, 3.0);
	g *= 1.0 + llama * (0.6 * sin(VERTEX.y * 23.0 - TIME * 9.0) + 0.4 * sin(VERTEX.x * 31.0 + VERTEX.y * 11.0 - TIME * 13.0));
	VERTEX += normalize(NORMAL) * g;
}

void fragment() {
	ALBEDO = color;
	ALPHA = FRONT_FACING ? 0.0 : step(0.0005, grueso * hay);
}
