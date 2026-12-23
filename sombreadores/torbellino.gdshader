shader_type spatial;
// Torbellino: la estela de las dos hojas, el aire que se enrosca hacia abajo y el roce en el suelo. Todo gira con el personaje.
// UV: a lo largo del trazo (0 en la hoja) y de dentro afuera. UV2: metros recorridos y pieza (0 estela, 1 aire, 2 suelo).
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
#include "res://sombreadores/tajo_pincel.gdshaderinc"

uniform float fuerza = 1.0;      // 0 parado, 1 a toda velocidad
uniform float calor = 0.4;       // 0 recien empezado, 1 las hojas al rojo
uniform float apaga = 0.0;       // 0 girando, 1 deshecho
uniform vec3 polvo : source_color = vec3(0.52, 0.44, 0.36);

void fragment() {
	float pieza = UV2.y;
	float corre = UV2.x + TIME * 2.3;   // las cerdas resbalan hacia atras: no es un dibujo pegado
	if (pieza < 0.5) {
		float cola = UV.x / mix(0.10, 1.0, fuerza);
		float frio = clamp(cola * 1.05 - calor * 0.30 + apaga, 0.0, 1.0);
		vec4 q = pincel(UV.y, corre, frio, 0.10 + cola * cola * 0.95 + apaga * 1.1 + (1.0 - smoothstep(0.0, 0.35, fuerza)), 3.0);
		ALBEDO = q.rgb;
		ALPHA = q.a * step(cola, 1.0) * step(max(0.0, UV.y - 0.55) * 0.09, UV.x) * 0.94;
	} else if (pieza < 1.5) {
		// cintas de aire: llenas en el centro y deshechas en cerdas por las dos puntas
		float cerdas = ruido(vec2(UV.y * 7.0 + UV2.x, corre * 1.1));
		float punta = smoothstep(0.0, 0.30, UV.x) * (1.0 - smoothstep(0.45, 1.0, UV.x));
		float a = smoothstep(-0.06, 0.06, cerdas - (1.0 - punta) * 0.95 - (1.0 - fuerza) * 0.9 - apaga);
		float t = UV.x + (cerdas - 0.5) * 0.30 + (UV.y - 0.5) * 0.14 - calor * 0.22;
		ALBEDO = mix(mix(naranja, rojo, smoothstep(0.20, 0.22, t)), tinta, smoothstep(0.34, 0.36, t));
		ALPHA = a * 0.88;
	} else {
		// el aire barre el suelo hasta donde alcanzan los cortes: dos pinceladas secas con el canto de tinta
		float arco = fract(UV.x * 2.0);
		float cerdas = ruido(vec2(UV.y * 13.0, UV2.x * 0.7)) * 0.7 + ruido(vec2(UV.y * 4.0 + 7.0, UV2.x * 1.9)) * 0.3;
		float punta = smoothstep(0.0, 0.12, arco) * (1.0 - smoothstep(0.30, 0.92, arco));
		float falta = 0.36 + (1.0 - UV.y) * 0.30 + (1.0 - punta) * 0.75 + (1.0 - fuerza) * 0.6 + apaga * 0.8;
		ALBEDO = mix(polvo, tinta, smoothstep(0.82, 0.84, UV.y + (cerdas - 0.5) * 0.10));
		ALPHA = smoothstep(falta - 0.05, falta + 0.05, cerdas) * 0.80;
	}
}
