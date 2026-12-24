class_name RamaTemple
extends RefCounted
## Temple: la fuerza de voluntad, entendida como lo que haces con el miedo. Pelear acelera el pulso, y cada latido que ganas te deja pegar mas fuerte.
## Hay dos maneras de ser valiente: con la sangre caliente se pega cada vez mas; con la sangre fria se aguanta el golpe y se contesta.
## Es la rama de los golpes sin armas y de aguantar. Como se escribe una rama, en docs/TALENTOS.md.

const ID := &"temple"
const NOMBRE := "Temple"
const CORTO := "Temple"
const COLOR := Color(0.62, 0.27, 0.20)
const ACTIVA := Color(0.98, 0.70, 0.42)
const PESO := 140.0
const LEMA := "Lo que haces con el miedo. Pelear acelera el pulso, y cada latido pega."
const POSTURA := {"id": "fisico", "nombre": "Físico"}
## los talentos que dan una habilidad, en el orden de los botones
const TECNICAS := ["gancho", "plantar", "pisoton"]

const N := {
	"latidos": 5, "sube_cada": 0.25, "baja": 2.6, "baja_caliente": 6.0,
	"respuesta": 1.0, "fria_para": 0.5,
	"resuello_vida": 0.35, "resuello_dura": 3.0, "resuello_cada": 35.0,
	"remate_radio": 2.8, "remate_parte": 0.6, "remate_aturde": 0.4,
	"lluvia_golpes": 2, "lluvia_ritmo": 0.25,
	"cabezon_vida": 0.5,
	"corazonada_dura": 6.0, "corazonada_cada": 14.0, "corazonada_dano": 0.30, "corazonada_robo": 0.15,
	"nimuerto_cada": 60.0, "nimuerto_vida": 0.20, "nimuerto_salvo": 1.5, "nimuerto_radio": 4.0,
}

const TALENTOS := {
	"pulso": {"nombre": "Pulso", "sitio": Vector2i(2, 0), "icono": ["latido"], "da": {"latido_dano": 0.055, "temple": 2.0},
		"texto": "Cada golpe que das o que recibes te sube un latido, hasta {latidos}. Cada latido da más daño a tus puños, y tus puñetazos ya chocan con los ataques del rival. Sin pelear, se pierden."},

	"nudillos": {"nombre": "Nudillos", "sitio": Vector2i(0, 1), "rangos": 5, "icono": ["puno"], "pide": ["pulso"], "da": {"dano_cuerpo": 0.16},
		"texto": "Puñetazos, ganchos y pisotones hacen más daño."},
	"aguante": {"nombre": "Aguante", "sitio": Vector2i(2, 1), "rangos": 5, "icono": ["corazon"], "pide": ["pulso"], "da": {"vida": 0.06},
		"texto": "Aguantas más pelea: más vida."},
	"firme": {"nombre": "Pies firmes", "sitio": Vector2i(4, 1), "rangos": 2, "icono": ["bota"], "pide": ["pulso"], "da": {"firme": 0.25},
		"texto": "Los golpes te empujan menos y te dejan aturdido menos tiempo."},

	"caliente": {"nombre": "Sangre caliente", "sitio": Vector2i(0, 2), "icono": ["llama"], "pide": ["nudillos"], "cierra": "fria", "da": {"latido_dano": 0.055},
		"texto": "Cada latido pega el doble y tarda {baja_caliente} s en enfriarse. Con menos de media vida, los latidos suben de dos en dos."},
	"fria": {"nombre": "Sangre fría", "sitio": Vector2i(1, 2), "icono": ["gota"], "pide": ["nudillos"], "cierra": "caliente", "da": {"fria": 1.0},
		"texto": "Con todos los latidos, el siguiente golpe que recibas te hace solo la mitad. Gasta los latidos y tu próximo puñetazo pega el doble."},
	"voluntad": {"nombre": "Voluntad", "sitio": Vector2i(3, 2), "rangos": 4, "icono": ["escudo"], "uno": ["aguante", "firme"], "da": {"temple": 1.5, "menos_dano": 0.025},
		"texto": "Recibes menos daño y tus puños pueden con ataques cada vez más fuertes."},

	"gancho": {"nombre": "Gancho hondo", "sitio": Vector2i(0, 3), "icono": ["gancho"], "uno": ["caliente", "fria"], "tecnica": true,
		"texto": "Habilidad nueva en la postura Físico: un gancho que levanta al rival del suelo y lo deja vendido."},
	"plantar": {"nombre": "Plantar cara", "sitio": Vector2i(2, 3), "icono": ["aspa"], "pide": ["voluntad"], "tecnica": true,
		"texto": "Habilidad nueva en la postura Físico: cruzas los brazos y casi nada de lo que viene de frente te duele. Cada golpe que paras es un latido, y al acabar apartas a quien tengas encima."},
	"resuello": {"nombre": "Segundo resuello", "sitio": Vector2i(4, 3), "rangos": 3, "icono": ["soplo"], "pide": ["voluntad"], "da": {"resuello": 0.08},
		"texto": "Al bajar de un tercio de la vida recuperas parte en {resuello_dura} s. Una vez cada {resuello_cada} s."},

	"remate": {"nombre": "Remate de campana", "sitio": Vector2i(0, 4), "icono": ["campana"], "pide": ["gancho"], "cierra": "lluvia", "da": {"remate": 1.0},
		"texto": "El último puñetazo de la cadena retumba: hiere a todos los que haya a {remate_radio} m y los deja aturdidos."},
	"lluvia": {"nombre": "Lluvia de puños", "sitio": Vector2i(1, 4), "icono": ["punos"], "pide": ["gancho"], "cierra": "remate", "da": {"lluvia": 1.0},
		"texto": "La cadena tiene {lluvia_golpes} puñetazos más y va un cuarto más deprisa."},
	"cabezon": {"nombre": "Cabezonería", "sitio": Vector2i(3, 4), "rangos": 4, "icono": ["cabeza"], "uno": ["plantar", "resuello"], "da": {"cabezon": 0.06, "cabezon_para": 0.03},
		"texto": "Con menos de media vida pegas más, con lo que sea, y te duele menos."},

	"pisoton": {"nombre": "Pisotón", "sitio": Vector2i(1, 5), "icono": ["onda"], "uno": ["remate", "lluvia"], "tecnica": true,
		"texto": "Habilidad nueva en la postura Físico: el suelo tiembla a tu alrededor. Hiere, frena y corta lo que estuvieran haciendo."},
	"contagio": {"nombre": "Pulso contagioso", "sitio": Vector2i(2, 5), "rangos": 3, "icono": ["latido", "mas"], "uno": ["remate", "lluvia", "cabezon"], "da": {"contagio": 0.30},
		"texto": "Los latidos también suben el daño de la espada, las armas de fuego y la fruta."},
	"hondo": {"nombre": "Pulso hondo", "sitio": Vector2i(3, 5), "rangos": 2, "icono": ["corazon", "mas"], "pide": ["cabezon"], "da": {"latidos": 1.0},
		"texto": "Un latido más de tope."},

	"corazonada": {"nombre": "Corazonada", "sitio": Vector2i(1, 6), "cumbre": true, "icono": ["corazon", "llama"], "uno": ["pisoton", "contagio"], "da": {"corazonada": 1.0},
		"texto": "Al llegar al tope de latidos se te dispara el corazón: {corazonada_dura} s en los que pegas mucho más, recuperas vida con cada golpe y nada te aturde. Después, el pulso empieza de cero."},
	"nimuerto": {"nombre": "Ni un paso atrás", "sitio": Vector2i(3, 6), "cumbre": true, "icono": ["bota", "escudo"], "uno": ["hondo", "contagio"], "da": {"nimuerto": 1.0},
		"texto": "El golpe que te iba a tumbar no te tumba: recuperas vida, apartas a todos y durante {nimuerto_salvo} s nada te hace daño. Una vez cada {nimuerto_cada} s."},
}


static func tecnica(id: String) -> Tecnica:
	match id:
		"gancho":
			return TecnicaMamporro.new(TecnicaMamporro.GANCHO)
		"pisoton":
			return TecnicaMamporro.new(TecnicaMamporro.PISOTON)
		"plantar":
			return TecnicaGuardia.new(TecnicaGuardia.PLANTAR)
	return null
