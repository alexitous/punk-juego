shader_type spatial;
// Estela de un tajo: una pincelada que sigue el camino de la punta. Sale al rojo, se enfria hasta ser tinta y se deshace en cerdas.
// UV: x, momento del tajo (0 empieza, 1 acaba); y, 0 por dentro y 1 por fuera. UV2.x: metros recorridos por la punta.
// Las chispas van en la misma malla: CUSTOM0 = velocidad y momento en que saltan (negativo: no es una chispa); UV2 = vida y tamano.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
#include "res://sombreadores/tajo_pincel.gdshaderinc"

uniform float avance = 1.0;      // hasta donde ha llegado la hoja
uniform float apaga = 0.0;       // 0 recien dada, 1 deshecha
uniform float reloj = 0.08;      // segundos desde que empezo
uniform float dura = 0.12;       // segundos que tarda la hoja en recorrerla
uniform float semilla = 0.0;
varying float v_chispa;
varying float v_vida;

void vertex() {
	v_chispa = step(0.0, CUSTOM0.w);
	v_vida = 0.0;
	if (CUSTOM0.w >= 0.0) {
		float s = reloj - CUSTOM0.w * dura;
		v_vida = step(0.0, s) * clamp(1.0 - s / UV2.x, 0.0, 1.0);
		vec3 c = VERTEX + CUSTOM0.xyz * (1.0 - exp(-5.0 * max(s, 0.0))) / 5.0;
		c.y = max(0.02, c.y - 3.5 * s * s);
		VERTEX = c + NORMAL * UV2.y * sqrt(v_vida);
	}
}

void fragment() {
	if (v_chispa > 0.5) {
		ALBEDO = mix(mix(tinta, rojo, smoothstep(0.0, 0.25, v_vida)), mix(naranja, amarillo, step(0.72, v_vida)), step(0.38, v_vida));
		ALPHA = step(0.01, v_vida);
	} else {
		// lo que la hoja deja atras se enfria antes y se deshace antes
		float frio = clamp(apaga * 1.9 + (avance - UV.x) * 0.55, 0.0, 1.0);
		float falta = apaga * (1.35 - 0.35 * UV.x) + (1.0 - smoothstep(0.0, 0.22, UV.x)) * 0.35;
		vec4 q = pincel(UV.y, UV2.x, frio, falta, semilla);
		ALBEDO = q.rgb;
		// por delante no acaba en un corte recto: lo que sobresale de la punta va un poco retrasado
		ALPHA = q.a * step(UV.x, avance - max(0.0, UV.y - 0.55) * 0.12) * 0.97;
	}
}
