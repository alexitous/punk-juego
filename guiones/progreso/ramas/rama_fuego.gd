class_name RamaFuego
extends RefCounted
## Armas de fuego: el fusil de cerrojo. Va de elegir que se mete en la recamara: balas que atraviesan o que rebotan, tres de golpe o una enorme.

const ID := &"fuego"
const NOMBRE := "Armas de fuego"
const CORTO := "Fuego"
const COLOR := Color(0.44, 0.33, 0.16)
const ACTIVA := Color(1.0, 0.80, 0.30)
const PESO := 140.0
const LEMA := "Lo importante no es disparar: es qué metes en la recámara."
const POSTURA := {"id": "fusil", "nombre": "Fusil"}
const TECNICAS := ["fusil", "culatazo", "perdigones", "petardo", "plomo"]

const N := {
	"perfora": 2,
	"rebota_lejos": 8.0, "rebota_parte": 0.7, "rebota_solo": 0.60, "rebota_veces": 2, "rebota_tarda": 0.28,
	"recamara_dano": 1.0, "recamara_menos": 6,
	"quieto_espera": 0.5, "quieto_metros": 0.6,
	"enmarcha_paso": 0.55,
	"salva_tiros": 3, "salva_cada": 0.10, "salva_parte": 0.38,
	"canon_aturde": 0.4,
	"metralla_radio": 2.2,
	"alvuelo_prisa": 1.0,
	"presa_tope": 4,
	"connombre_cada": 18.0, "connombre_dano": 1.2,
}

const TALENTOS := {
	"fusil": {"nombre": "Fusil", "sitio": Vector2i(2, 0), "icono": ["fusil"], "tecnica": true, "da": {"dano_fuego": 3.6, "apunta": 0.6, "poder_fuego": 1.0},
		"texto": "Te da el fusil y una postura nueva en el selector, Fusil: te plantas, apuntas y disparas a donde va a estar el rival. Después hay que accionar el cerrojo."},

	"punteria": {"nombre": "Puntería", "sitio": Vector2i(0, 1), "rangos": 5, "icono": ["diana"], "pide": ["fusil"], "da": {"dano_fuego": 0.28, "poder_fuego": 0.5},
		"texto": "Todas tus armas de fuego hacen más daño, y tus balas pueden con más ataques del rival."},
	"culatazo": {"nombre": "Culatazo", "sitio": Vector2i(2, 1), "icono": ["culatazo"], "pide": ["fusil"], "tecnica": true,
		"texto": "Habilidad nueva en la postura Fusil: a quien se te eche encima lo apartas de un golpe y lo dejas aturdido."},
	"cerrojo": {"nombre": "Cerrojo engrasado", "sitio": Vector2i(4, 1), "rangos": 4, "icono": ["cerrojo"], "pide": ["fusil"], "da": {"prisa_fuego": 0.10, "apunta": 0.14},
		"texto": "Apuntas antes y recargas antes."},

	"perfora": {"nombre": "Bala de punta", "sitio": Vector2i(0, 2), "icono": ["bala"], "pide": ["punteria"], "cierra": "rebota", "da": {"perfora": 1.0, "dano_fuego": 0.6, "poder_fuego": 1.5},
		"texto": "La bala atraviesa a {perfora} rivales más y sigue, pega más fuerte y puede con ataques mejores."},
	"rebota": {"nombre": "Bala rebotona", "sitio": Vector2i(1, 2), "icono": ["rebote"], "pide": ["punteria"], "cierra": "perfora", "da": {"rebota": 1.0},
		"texto": "Al dar, la bala salta a otro rival que haya a {rebota_lejos} m, hasta dos veces. Si no hay nadie más, vuelve al mismo con menos fuerza."},
	"recamara": {"nombre": "Recámara llena", "sitio": Vector2i(3, 2), "rangos": 3, "icono": ["tambor"], "uno": ["culatazo", "cerrojo"], "da": {"recamara": 1.0},
		"texto": "Cada pocos disparos sale uno con el doble de pólvora."},

	"perdigones": {"nombre": "Perdigonada", "sitio": Vector2i(0, 3), "icono": ["perdigones"], "uno": ["perfora", "rebota"], "tecnica": true,
		"texto": "Habilidad nueva en la postura Fusil: siete perdigones en abanico. De lejos hacen cosquillas; de cerca mandan a volar."},
	"quieto": {"nombre": "Pie quieto", "sitio": Vector2i(1, 3), "rangos": 3, "icono": ["bota", "diana"], "uno": ["perfora", "rebota"], "da": {"quieto": 0.10},
		"texto": "Más daño con el fusil si llevas medio segundo sin moverte."},
	"enmarcha": {"nombre": "Tiro en marcha", "sitio": Vector2i(3, 3), "icono": ["bota", "bala"], "pide": ["recamara"], "da": {"enmarcha": 1.0},
		"texto": "Puedes andar mientras apuntas, y los golpes ya no te quitan la puntería."},
	"diana": {"nombre": "Mala diana", "sitio": Vector2i(4, 3), "rangos": 3, "icono": ["esquiva"], "pide": ["recamara"], "da": {"diana": 0.10},
		"texto": "Mientras te mueves recibes menos daño."},

	"salva": {"nombre": "Salva", "sitio": Vector2i(0, 4), "icono": ["salva"], "uno": ["perdigones", "quieto"], "cierra": "canon", "da": {"salva": 1.0},
		"texto": "El fusil dispara {salva_tiros} balas seguidas, cada una con el {%salva_parte} del daño."},
	"canon": {"nombre": "Cañón largo", "sitio": Vector2i(1, 4), "icono": ["fusil", "mas"], "uno": ["perdigones", "quieto"], "cierra": "salva", "da": {"dano_fuego": 1.3, "apunta": -0.25, "canon": 1.0},
		"texto": "Tardas algo más en apuntar, pero la bala pega mucho más y deja aturdido."},
	"metralla": {"nombre": "Metralla", "sitio": Vector2i(3, 4), "rangos": 4, "icono": ["metralla"], "uno": ["enmarcha", "diana"], "da": {"metralla": 0.10},
		"texto": "La bala revienta al dar: parte del daño alcanza también a los que haya a {metralla_radio} m, y al que la recibe le duele más."},

	"petardo": {"nombre": "Petardo", "sitio": Vector2i(1, 5), "icono": ["petardo"], "uno": ["salva", "canon"], "tecnica": true,
		"texto": "Habilidad nueva en la postura Fusil: lanzas un petardo con la mecha encendida. Donde cae, revienta."},
	"alvuelo": {"nombre": "Recarga al vuelo", "sitio": Vector2i(2, 5), "rangos": 2, "icono": ["cerrojo", "rayo"], "uno": ["salva", "canon", "metralla"], "da": {"alvuelo": 1.0},
		"texto": "Si das con el culatazo, los perdigones o el petardo, el fusil queda cargado al momento. Con el segundo rango, además, el tiro siguiente apenas necesita apuntar."},
	"presa": {"nombre": "Presa marcada", "sitio": Vector2i(3, 5), "rangos": 4, "icono": ["marca"], "pide": ["metralla"], "da": {"presa": 0.04},
		"texto": "Cada tiro seguido que le das al mismo rival lo marca, y el siguiente pega más. Hasta {presa_tope} marcas; si cambias de blanco, se pierden."},

	"plomo": {"nombre": "Tormenta de plomo", "sitio": Vector2i(1, 6), "cumbre": true, "icono": ["lluvia_plomo"], "uno": ["petardo", "alvuelo"], "tecnica": true,
		"texto": "Habilidad nueva en la postura Fusil: durante dos segundos el cerrojo no para y las balas salen una detrás de otra."},
	"connombre": {"nombre": "La bala con nombre", "sitio": Vector2i(3, 6), "cumbre": true, "icono": ["bala", "marca"], "uno": ["alvuelo", "presa"], "da": {"connombre": 1.0},
		"texto": "Cada {connombre_cada} s hay una bala que ya sabe a quién va: persigue a su blanco y hace más del doble."},
}


static func tecnica(id: String) -> Tecnica:
	match id:
		"fusil":
			return TecnicaFusil.new()
		"culatazo":
			return TecnicaCulatazo.new()
		"perdigones":
			return TecnicaPerdigones.new()
		"petardo":
			return TecnicaPetardo.new()
		"plomo":
			return TecnicaPlomo.new()
	return null
