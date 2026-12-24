class_name RamaFruta
extends RefCounted
## Fruta prohibida: la planta que te crece dentro. Vale para las diecisiete porque no toca ninguna: cambia el dano, las recargas, los choques y lo que
## pasa al lanzar una habilidad o al acertar con ella.

const ID := &"fruta"
const NOMBRE := "Fruta prohibida"
const CORTO := "Fruta"
const COLOR := Color(0.16, 0.50, 0.40)
const ACTIVA := Color(0.76, 0.86, 0.36)
const PESO := 150.0
const LEMA := "Te la comiste un día. Desde entonces crece."
const POSTURA := {}            ## la suya es la de siempre
const TECNICAS := []

const N := {
	"cascara_dura": 4.0,
	"madura_espera": 3.0, "madura_dano": 0.28,
	"semillas": 3, "semilla_dano": 14.0, "semilla_radio": 2.6, "semilla_dura": 12.0,
	"cosecha_resto": 3.0,
	"doble_cada": 4,
	"injerto_dano": 16.0, "injerto_dura": 6.0, "injerto_freno": 0.6,
	"empacho_dura": 4.0,
	"regusto_tarda": 1.0,
	"racimo_radio": 3.5,
	"hambre_vida": 0.4, "hambre_prisa": 0.8,
	"arbol_en": 22.0, "arbol_dura": 6.0, "arbol_dano": 0.45,
	"prohibida_dano": 1.0, "prohibida_vida": 0.06,
}

const TALENTOS := {
	"hueso": {"nombre": "Hueso adentro", "sitio": Vector2i(2, 0), "icono": ["fruta"], "da": {"dano_fruta": 0.05, "prisa_fruta": 0.05},
		"texto": "Te tragaste hasta el hueso, y ha echado raíz: tu fruta pega más y se recarga antes."},

	"pulpa": {"nombre": "Pulpa", "sitio": Vector2i(0, 1), "rangos": 5, "icono": ["fruta", "mas"], "pide": ["hueso"], "da": {"dano_fruta": 0.04},
		"texto": "Las cinco habilidades de tu fruta hacen más daño."},
	"savia": {"nombre": "Savia", "sitio": Vector2i(2, 1), "rangos": 4, "icono": ["hoja"], "pide": ["hueso"], "da": {"prisa_fruta": 0.04},
		"texto": "Las habilidades de tu fruta se recargan antes."},
	"cascara": {"nombre": "Cáscara", "sitio": Vector2i(4, 1), "rangos": 3, "icono": ["cascara"], "pide": ["hueso"], "da": {"cascara": 0.015},
		"texto": "Al lanzar una habilidad de la fruta te cubre una cáscara que para algo de daño durante {cascara_dura} s."},

	"madura": {"nombre": "Fruta madura", "sitio": Vector2i(0, 2), "icono": ["reloj", "fruta"], "uno": ["pulpa", "savia"], "cierra": "verde", "da": {"madura": 1.0},
		"texto": "La habilidad que lleve {madura_espera} s lista sin usar pega un {%madura_dano} más. Lo que espera, madura."},
	"verde": {"nombre": "Fruta verde", "sitio": Vector2i(1, 2), "icono": ["hoja", "rayo"], "uno": ["pulpa", "savia"], "cierra": "madura", "da": {"prisa_fruta": 0.25},
		"texto": "No esperas a que madure nada: las recargas van mucho más deprisa."},
	"raices": {"nombre": "Raíces hondas", "sitio": Vector2i(3, 2), "rangos": 3, "icono": ["raices"], "uno": ["savia", "cascara"], "da": {"poder_fruta": 1.0, "menos_dano": 0.015},
		"texto": "Tus ataques de fruta chocan como si fuera de un nivel más, y aguantas un poco mejor los golpes."},

	"semilla": {"nombre": "Semilla", "sitio": Vector2i(1, 3), "icono": ["semilla"], "uno": ["madura", "verde"], "da": {"semilla": 1.0},
		"texto": "Cada habilidad distinta que le das a un rival le deja una semilla. Con {semillas}, brotan de golpe y hieren también a los de alrededor."},
	"cosecha": {"nombre": "Cosecha", "sitio": Vector2i(2, 3), "icono": ["choque", "hoja"], "pide": ["raices"], "da": {"cosecha": 1.0},
		"texto": "Si tu ataque gana un choque, su habilidad se recarga al momento y a las demás les quita {cosecha_resto} s."},
	"zumo": {"nombre": "Zumo", "sitio": Vector2i(4, 3), "rangos": 4, "icono": ["gota", "fruta"], "pide": ["raices"], "da": {"robo_fruta": 0.02},
		"texto": "Recuperas parte del daño que haces con la fruta."},

	"doble": {"nombre": "Doble fruto", "sitio": Vector2i(0, 4), "icono": ["frutas"], "pide": ["semilla"], "cierra": "injerto", "da": {"doble": 1.0},
		"texto": "Una de cada {doble_cada} habilidades que lanzas no gasta su recarga: puedes repetirla en el acto."},
	"injerto": {"nombre": "Injerto", "sitio": Vector2i(1, 4), "icono": ["puno", "hoja"], "pide": ["semilla"], "cierra": "doble", "da": {"injerto": 1.0},
		"texto": "Después de una habilidad de la fruta, tu siguiente puñetazo, tajo o disparo lleva savia: mucho más daño y deja frenado."},
	"empacho": {"nombre": "Empacho", "sitio": Vector2i(3, 4), "rangos": 3, "icono": ["empacho"], "uno": ["cosecha", "zumo"], "da": {"empacho": 0.04},
		"texto": "A quien le das con la fruta se le revuelve el cuerpo: durante {empacho_dura} s hace menos daño."},

	"regusto": {"nombre": "Regusto", "sitio": Vector2i(1, 5), "rangos": 2, "icono": ["fruta", "reloj"], "uno": ["doble", "injerto"], "da": {"regusto": 0.13},
		"texto": "Al segundo de darle, el golpe repite: vuelve a doler una parte de lo que dolió."},
	"racimo": {"nombre": "Racimo", "sitio": Vector2i(2, 5), "rangos": 4, "icono": ["racimo"], "uno": ["doble", "injerto", "empacho"], "da": {"racimo": 0.10, "dano_fruta": 0.06},
		"texto": "Parte del daño de la fruta salta a los rivales que haya a {racimo_radio} m del que lo recibe."},
	"hambre": {"nombre": "Hambre", "sitio": Vector2i(3, 5), "icono": ["mordisco"], "pide": ["empacho"], "da": {"hambre": 1.0},
		"texto": "Con menos del 40 % de la vida, las recargas de la fruta van casi el doble de rápido."},

	"arbol": {"nombre": "Árbol entero", "sitio": Vector2i(1, 6), "cumbre": true, "icono": ["arbol"], "uno": ["regusto", "racimo"], "da": {"arbol": 1.0},
		"texto": "Si usas las cinco habilidades en {arbol_en} s, se recargan todas a la vez y durante {arbol_dura} s la fruta pega un {%arbol_dano} más."},
	"prohibida": {"nombre": "Lo prohibido", "sitio": Vector2i(3, 6), "cumbre": true, "icono": ["calice"], "uno": ["racimo", "hambre"], "da": {"prohibida": 1.0},
		"texto": "Tu habilidad más lenta pega un {%prohibida_dano} más, pero cada vez que la lanzas te cuesta un {%prohibida_vida} de la vida."},
}


static func tecnica(_id: String) -> Tecnica:
	return null
