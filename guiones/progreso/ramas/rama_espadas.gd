class_name RamaEspadas
extends RefCounted
## Espadas: el sable de abordaje. Va de ritmo: tajos a compas, cortes que siguen sangrando, y un quite que convierte el golpe del otro en el tuyo.

const ID := &"espadas"
const NOMBRE := "Espadas"
const CORTO := "Espadas"
const COLOR := Color(0.24, 0.34, 0.62)
const ACTIVA := Color(0.72, 0.84, 0.98)
const PESO := 140.0
const LEMA := "El sable tiene su compás: quien lo encuentra no deja de cortar."
const POSTURA := {"id": "espada", "nombre": "Espada"}
const TECNICAS := ["sable", "embestida", "quite", "remolino", "tajofinal"]

const N := {
	"corte_dura": 4.0, "corte_tope": 3,
	"pesada_aturde": 0.5,
	"compas_antes": 0.06, "compas_despues": 0.18,
	"puntilla_vida": 0.4,
	"medialuna_parte": 1.8, "medialuna_lejos": 9.0, "medialuna_poder": 7,
	"desenvaine_espera": 3.0, "desenvaine_dano": 1.0, "desenvaine_salto": 1.6,
	"danza_tajos": 7, "danza_en": 12.0, "danza_dura": 5.0, "danza_ritmo": 0.30, "danza_dano": 0.40,
	"encadena_segundos": 0.8,
}

const TALENTOS := {
	"sable": {"nombre": "Sable", "sitio": Vector2i(2, 0), "icono": ["sable"], "tecnica": true, "da": {"dano_espadas": 3.8, "poder_espadas": 3.0, "guardia": 0.10},
		"texto": "Te da el sable y una postura nueva en el selector, Espada: hasta tres tajos seguidos, y el último cae desde arriba. Con él en la mano paras parte de los golpes."},

	"afilar": {"nombre": "Afilar", "sitio": Vector2i(0, 1), "rangos": 5, "icono": ["sable", "mas"], "pide": ["sable"], "da": {"dano_espadas": 0.30, "poder_espadas": 0.5},
		"texto": "Todo lo que hagas con el sable hace más daño y puede con más ataques del rival."},
	"embestida": {"nombre": "Embestida", "sitio": Vector2i(2, 1), "icono": ["embestida"], "pide": ["sable"], "tecnica": true,
		"texto": "Habilidad nueva en la postura Espada: te agachas, sales disparado hacia el rival y cortas al pasar."},
	"muneca": {"nombre": "Juego de muñeca", "sitio": Vector2i(4, 1), "rangos": 4, "icono": ["vueltas"], "pide": ["sable"], "da": {"ritmo_espadas": 0.05, "prisa_espadas": 0.08},
		"texto": "Tajos más rápidos y menos espera entre una cadena y otra."},

	"ligera": {"nombre": "Mano ligera", "sitio": Vector2i(0, 2), "icono": ["cortes"], "pide": ["afilar"], "cierra": "pesada", "da": {"corte": 0.62},
		"texto": "Cada tajo deja un corte abierto que sigue quitando vida durante {corte_dura} s. Se juntan hasta {corte_tope}."},
	"pesada": {"nombre": "Mano pesada", "sitio": Vector2i(1, 2), "icono": ["mazo"], "pide": ["afilar"], "cierra": "ligera", "da": {"dano_espadas": 2.0, "ritmo_espadas": -0.08, "empuje_espadas": 0.5, "pesada": 1.0},
		"texto": "Los tajos van algo más lentos, pero pegan y empujan mucho más, y el tercero deja aturdido."},
	"compas": {"nombre": "Compás", "sitio": Vector2i(3, 2), "rangos": 3, "icono": ["compas"], "uno": ["embestida", "muneca"], "da": {"compas": 0.10},
		"texto": "Si tocas el botón justo cuando el tajo da, el siguiente va a compás y corta más."},

	"quite": {"nombre": "Quite", "sitio": Vector2i(1, 3), "icono": ["quite"], "uno": ["ligera", "pesada"], "tecnica": true,
		"texto": "Habilidad nueva en la postura Espada: durante un instante, el golpe que te llegue no te hace nada, deja vendido a quien lo da y tu siguiente tajo pega el doble."},
	"puntilla": {"nombre": "Puntilla", "sitio": Vector2i(2, 3), "rangos": 4, "icono": ["diana", "sable"], "uno": ["ligera", "pesada", "compas"], "da": {"puntilla": 0.15},
		"texto": "Más daño con el sable a quien le quede menos del 40 % de la vida."},
	"guardia": {"nombre": "Guardia alta", "sitio": Vector2i(4, 3), "rangos": 3, "icono": ["escudo", "sable"], "pide": ["compas"], "da": {"guardia": 0.07},
		"texto": "Con el sable en la mano recibes menos daño."},

	"medialuna": {"nombre": "Media luna", "sitio": Vector2i(0, 4), "icono": ["luna"], "pide": ["quite"], "cierra": "remolino", "da": {"medialuna": 1.0},
		"texto": "El tercer tajo suelta un corte que vuela {medialuna_lejos} m, atraviesa a todos los que pilla y choca con otros ataques."},
	"remolino": {"nombre": "Remolino", "sitio": Vector2i(1, 4), "icono": ["remolino"], "pide": ["quite"], "cierra": "medialuna", "tecnica": true,
		"texto": "Habilidad nueva en la postura Espada: das tres vueltas con el sable por delante y cortas a todos los que haya alrededor."},
	"sediento": {"nombre": "Filo sediento", "sitio": Vector2i(3, 4), "rangos": 3, "icono": ["gota", "sable"], "uno": ["puntilla", "guardia"], "da": {"robo_espadas": 0.09},
		"texto": "Recuperas parte del daño que haces con el sable."},

	"desenvaine": {"nombre": "Desenvaine", "sitio": Vector2i(1, 5), "icono": ["vaina"], "uno": ["medialuna", "remolino"], "da": {"desenvaine": 1.0},
		"texto": "Tras {desenvaine_espera} s sin usar el sable, el primer tajo pega el doble y llega de un salto."},
	"acero": {"nombre": "Acero contra todo", "sitio": Vector2i(2, 5), "rangos": 3, "icono": ["choque"], "uno": ["medialuna", "remolino", "sediento"], "da": {"poder_espadas": 1.2},
		"texto": "El sable choca con más fuerza: parte balas, bolas y ataques de fruta cada vez mejores."},
	"encadena": {"nombre": "Encadenar", "sitio": Vector2i(3, 5), "rangos": 3, "icono": ["cadena"], "pide": ["sediento"], "da": {"encadena": 1.0},
		"texto": "Cada tajo que da adelanta la recarga del resto de tus habilidades, también las de la fruta."},

	"danza": {"nombre": "Danza de acero", "sitio": Vector2i(1, 6), "cumbre": true, "icono": ["sable", "vueltas"], "uno": ["desenvaine", "acero"], "da": {"danza": 1.0},
		"texto": "Si das {danza_tajos} tajos en {danza_en} s, durante los {danza_dura} siguientes cortas más, más deprisa y sin esperar entre cadenas."},
	"tajofinal": {"nombre": "El último tajo", "sitio": Vector2i(3, 6), "cumbre": true, "icono": ["tajofinal"], "uno": ["acero", "encadena"], "tecnica": true,
		"texto": "Habilidad nueva en la postura Espada: cargas el sable y sueltas un corte enorme que cruza la calle. Se ve venir, pero casi nadie se levanta."},
}


static func tecnica(id: String) -> Tecnica:
	match id:
		"sable":
			return TecnicaSable.new()
		"embestida":
			return TecnicaCarga.new()
		"quite":
			return TecnicaGuardia.new(TecnicaGuardia.QUITE)
		"remolino":
			return TecnicaMamporro.new(TecnicaMamporro.REMOLINO)
		"tajofinal":
			return TecnicaMamporro.new(TecnicaMamporro.TAJO_FINAL)
	return null
