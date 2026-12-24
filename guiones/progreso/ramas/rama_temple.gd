class_name RamaTemple
extends RefCounted
## Temple: la voluntad. Como el acero, se templa a golpes: pelear acelera el pulso y cada latido cuenta. Tiene tres ramas en una sola pestanna:
##  - Armadura, el cuerpo que se hace de bronce de campana: pegas mas con el, te llega menos y lo que atraviesa corazas sale de aqui.
##  - Observacion, el oido puesto en el pulso de los demas: notas a quien no ves, sabes por donde viene el golpe y te apartas.
##  - Conquistador, la voluntad que cae sobre los demas como un sello sobre el lacre. Cuelga de las otras dos y lo decide la puntuacion de cada uno.
## Que hace cada talento, con sus numeros: docs/TEMPLE.md. Lo que pasa en la pelea esta en Dotes y en Voluntad.

const ID := &"temple"
const NOMBRE := "Temple"
const CORTO := "Temple"
const COLOR := Color(0.62, 0.27, 0.20)
const ACTIVA := Color(0.98, 0.70, 0.42)
const PESO := 243.0            ## caben casi el doble de puntos que en las demas, y cada punto tiene que subir lo mismo la puntuacion
const LEMA := "La voluntad: endurece el cuerpo, se adelanta al golpe y, al final, se impone a los demás."
const POSTURA := {"id": "fisico", "nombre": "Físico"}
## los talentos que dan una habilidad, en el orden de los botones. Con el punnetazo son cinco como mucho, que es lo que cabe: Plantar cara y Pisoton
## se cierran el uno al otro
const TECNICAS := ["gancho", "plantar", "pisoton", "quiebro", "mandato"]

const COLUMNAS := 6
const BRONCE := Color(0.66, 0.43, 0.16)
const CARDENILLO := Color(0.13, 0.45, 0.42)
const LACRE := Color(0.64, 0.13, 0.18)
## Las ramas de la pestanna. columnas: las suyas. filas: puntos que hay que llevar gastados en esa misma rama para abrir cada una de las siete.
## pide: los que hacen falta en otras
const GRUPOS := {
	"armadura": {"nombre": "Armadura", "color": BRONCE, "activa": Color(1.0, 0.80, 0.42), "columnas": [0, 1], "filas": [0, 1, 3, 5, 8, 11, 15]},
	"conquistador": {"nombre": "Conquistador", "color": LACRE, "activa": Color(1.0, 0.62, 0.55), "columnas": [2, 3], "filas": [0, 0, 0, 2, 5, 8, 12], "pide": {"armadura": 4, "observacion": 4}},
	"observacion": {"nombre": "Observación", "color": CARDENILLO, "activa": Color(0.56, 0.92, 0.82), "columnas": [4, 5], "filas": [0, 1, 3, 5, 8, 11, 15]},
}

const N := {
	# armadura
	"latidos": 5, "sube_cada": 0.25, "baja": 2.6, "baja_caliente": 6.0,
	"respuesta": 1.0, "fria_para": 0.5,
	"yunque_cerca": 3.2,
	"nimuerto_cada": 60.0, "nimuerto_vida": 0.06, "nimuerto_radio": 4.0, "bronce_dura": 2.5, "bronce_para": 0.5, "bronce_dano": 0.25, "bronce_poder": 3,
	# observacion
	"paso_cada": 13.0, "paso_menos": 1.2, "paso_dura": 0.30, "paso_minimo": 0.02, "paso_salto": 6.5, "paso_corre": 0.8, "salto_corre": 0.15,
	"abierto_dura": 2.5, "sabido_veces": 4,
	"quiebro_dura": 0.34, "quiebro_lejos": 3.0, "quiebro_recarga": 6.0, "quiebro_premio": 0.4, "quiebro_gasta": 0.5,
	"nuca_aturde": 0.5,
	"contra_dano": 12.0, "contra_cerca": 3.4, "contra_aturde": 0.38,
	"estela_corre": 0.5, "estela_dura": 3.0, "estela_adelanta": 3.5,
	"instante_golpes": 3, "instante_dura": 2.5, "instante_tiempo": 0.35, "instante_radio": 14.0, "instante_cada": 15.0,
	# conquistador
	"presencia_radio": 4.5, "presencia_cae": 8.0,
	"mandato_cae": 4.0, "mandato_carga": 1.0, "mandato_radio": 7.0, "mandato_dano": 27.0, "mandato_recarga": 11.0, "mandato_dura": 3.5,
	"lejos_metros": 4.6,
	"eco_lejos": 5.0, "eco_tarda": 0.6, "eco_parte": 0.5,
	"seco_carga": 0.35, "seco_recarga": 0.35,
	"sello_dura": 7.0, "sello_radio": 5.5, "sello_dano": 0.15,
}

## de: solo sirve con esa habilidad. Quien no pueda lanzarla (un mando con el arma en la mano, Escalafon) no gasta ahi sus puntos
const TALENTOS := {
	# ------------------------------------------------ armadura
	"pulso": {"nombre": "Pulso", "sitio": Vector2i(0, 0), "icono": ["latido"], "da": {"latido_dano": 0.055, "temple": 2.0},
		"texto": "Cada golpe que das o que recibes te sube un latido, hasta {latidos}. Cada latido da más daño a tus puños, y tus puñetazos ya chocan con los ataques del rival. Sin pelear, se pierden."},
	"nudillos": {"nombre": "Nudillos", "sitio": Vector2i(0, 1), "rangos": 4, "icono": ["puno"], "pide": ["pulso"], "da": {"dano_cuerpo": 0.13},
		"texto": "Todo lo que haces con el cuerpo hace más daño: puñetazos, ganchos y pisotones."},
	"bronce": {"nombre": "Piel de bronce", "sitio": Vector2i(1, 1), "rangos": 4, "icono": ["escudo"], "pide": ["pulso"], "da": {"menos_dano": 0.03, "temple": 1.5},
		"texto": "Con cada latido se te endurece la piel: te llega menos daño y tus puños rompen ataques cada vez más fuertes."},
	"caliente": {"nombre": "Sangre caliente", "sitio": Vector2i(0, 2), "icono": ["llama"], "uno": ["nudillos", "bronce"], "cierra": "fria", "da": {"latido_dano": 0.055},
		"texto": "Cada latido pega el doble y tarda {baja_caliente} s en enfriarse. Con menos de media vida, los latidos suben de dos en dos."},
	"fria": {"nombre": "Sangre fría", "sitio": Vector2i(1, 2), "icono": ["gota"], "uno": ["nudillos", "bronce"], "cierra": "caliente", "da": {"fria": 1.0},
		"texto": "Con todos los latidos, el siguiente golpe que recibas te hace solo la mitad. Gasta los latidos y tu próximo puñetazo pega el doble."},
	"gancho": {"nombre": "Gancho hondo", "sitio": Vector2i(0, 3), "icono": ["gancho"], "uno": ["caliente", "fria"], "tecnica": true,
		"texto": "Habilidad nueva en la postura Físico: un gancho que levanta al rival del suelo y lo deja vendido."},
	"yunque": {"nombre": "Yunque", "sitio": Vector2i(1, 3), "rangos": 2, "icono": ["yunque"], "uno": ["caliente", "fria"], "da": {"firme": 0.25, "yunque": 0.045},
		"texto": "Los golpes te empujan y te aturden menos, y quien te pega de cerca se hace daño: parte del golpe le vuelve."},
	"pisoton": {"nombre": "Pisotón", "sitio": Vector2i(0, 4), "icono": ["onda"], "uno": ["gancho", "yunque"], "cierra": "plantar", "tecnica": true,
		"texto": "Habilidad nueva en la postura Físico: el suelo tiembla a tu alrededor. Hiere, frena y corta lo que estuvieran haciendo."},
	"plantar": {"nombre": "Plantar cara", "sitio": Vector2i(1, 4), "icono": ["aspa"], "uno": ["gancho", "yunque"], "cierra": "pisoton", "tecnica": true,
		"texto": "Habilidad nueva en la postura Físico: cruzas los brazos y casi nada de lo que viene de frente te duele. Cada golpe que paras es un latido, y al acabar apartas a quien tengas encima."},
	"prestado": {"nombre": "Dureza prestada", "sitio": Vector2i(0, 5), "rangos": 3, "icono": ["sable", "latido"], "uno": ["pisoton", "plantar"], "da": {"contagio": 0.33, "poder_espadas": 1.0, "poder_fuego": 1.0},
		"texto": "La dureza pasa a lo que llevas en la mano: los latidos suben también el daño del sable y de las balas, que chocan con más fuerza."},
	"cincel": {"nombre": "Punta de cincel", "sitio": Vector2i(1, 5), "rangos": 3, "icono": ["cincel"], "uno": ["pisoton", "plantar"], "da": {"atraviesa": 0.10, "dano_cuerpo": 0.08},
		"texto": "Parte de todo tu daño, sea con lo que sea, atraviesa guardias, corazas y cualquier otra defensa del rival."},
	"nimuerto": {"nombre": "Ni un paso atrás", "sitio": Vector2i(0, 6), "cumbre": true, "icono": ["bota", "escudo"], "uno": ["prestado", "cincel"], "da": {"nimuerto": 1.0},
		"texto": "El golpe que te iba a tumbar no te tumba: recuperas vida, apartas a todos y te vuelves de bronce {bronce_dura} s. Nada te aturde, te llega la mitad y pegas más. Una vez cada {nimuerto_cada} s."},

	# ------------------------------------------------ observacion
	"oido": {"nombre": "Oído fino", "sitio": Vector2i(5, 0), "icono": ["oido"], "da": {"oido": 1.0},
		"texto": "Oyes el pulso de los demás: ves latir a los enemigos a través de las paredes, los escondidos salen en el mapa y una marca en el suelo te avisa de por dónde viene cada golpe."},
	"reflejo": {"nombre": "Paso al lado", "sitio": Vector2i(4, 1), "rangos": 4, "icono": ["esquiva"], "pide": ["oido"], "da": {"reflejo": 1.0},
		"texto": "Sin que hagas nada, te apartas de un golpe cada pocos segundos. Cuanta más velocidad tienes, antes vuelve."},
	"ligero": {"nombre": "Pies ligeros", "sitio": Vector2i(5, 1), "rangos": 3, "icono": ["bota", "soplo"], "pide": ["oido"], "da": {"ligero": 0.05, "enmovimiento": 0.02},
		"texto": "Corres más y, mientras te mueves, los golpes te cogen peor: te hacen menos daño."},
	"flaco": {"nombre": "Punto flaco", "sitio": Vector2i(4, 2), "rangos": 2, "icono": ["diana"], "uno": ["reflejo", "ligero"], "da": {"flaco": 0.13},
		"texto": "Cada vez que esquivas a un rival, durante {abierto_dura} s enseña el punto flaco: todo lo tuyo le hace más daño."},
	"sabido": {"nombre": "Ya te lo sé", "sitio": Vector2i(5, 2), "rangos": 3, "icono": ["ojo"], "uno": ["reflejo", "ligero"], "da": {"sabido": 0.012},
		"texto": "Cada vez que un rival te da con la misma habilidad, la siguiente vez te hace menos daño. Se suma hasta {sabido_veces} veces con cada una."},
	"quiebro": {"nombre": "Quiebro", "sitio": Vector2i(4, 3), "icono": ["quiebro"], "uno": ["flaco", "sabido"], "tecnica": true,
		"texto": "Habilidad nueva en la postura Físico: te apartas de un salto y, mientras dura, nada te da. Si lo haces en el último momento, el rival te enseña el punto flaco y vuelve antes, aunque no dos veces seguidas."},
	"nuca": {"nombre": "Ojos en la nuca", "sitio": Vector2i(5, 3), "icono": ["ojo", "mas"], "uno": ["flaco", "sabido"], "da": {"espalda": 0.35, "nuca": 1.0},
		"texto": "Nada te pilla de sorpresa: lo que viene por la espalda te hace menos daño, y los aturdimientos te duran la mitad."},
	"contra": {"nombre": "Golpe de vuelta", "sitio": Vector2i(4, 4), "icono": ["contra"], "uno": ["quiebro", "nuca"], "cierra": "estela", "da": {"contra": 1.0},
		"texto": "Cada vez que esquivas a alguien que tienes cerca, el puño contesta solo: le da y le corta lo que estuviera haciendo."},
	"estela": {"nombre": "Dejar el hueco", "sitio": Vector2i(5, 4), "icono": ["estela"], "uno": ["quiebro", "nuca"], "cierra": "contra", "da": {"estela": 1.0},
		"texto": "Cada vez que esquivas corres la mitad más durante {estela_dura} s, y todas tus habilidades adelantan {estela_adelanta} s de recarga."},
	"contrapie": {"nombre": "A contrapié", "sitio": Vector2i(4, 5), "rangos": 3, "icono": ["choque", "ojo"], "uno": ["contra", "estela"], "da": {"contrapie": 0.08},
		"texto": "Quien está en medio de un ataque no puede cubrirse, y tú sabes cuándo es: le haces más daño, sea con lo que sea."},
	"calma": {"nombre": "Pulso bajo", "sitio": Vector2i(5, 5), "rangos": 2, "icono": ["latido", "gota"], "uno": ["contra", "estela"], "da": {"calma": 0.20},
		"texto": "Esquivar te cuesta menos: el paso al lado y el quiebro vuelven antes."},
	"instante": {"nombre": "El instante", "sitio": Vector2i(5, 6), "cumbre": true, "icono": ["reloj", "ojo"], "uno": ["contrapie", "calma"], "da": {"instante": 1.0},
		"texto": "Al esquivar {instante_golpes} golpes, o al clavar un quiebro en el último momento, los demás se quedan a cámara lenta {instante_dura} s. Tú no. Una vez cada {instante_cada} s."},

	# ------------------------------------------------ conquistador
	"presencia": {"nombre": "Presencia", "sitio": Vector2i(2, 2), "rangos": 3, "icono": ["presencia"], "da": {"presencia": 1.0},
		"texto": "Quien se te acerca nota quién eres: anda más despacio y pega menos, más cuanto más lo superes en puntuación. Con los tres rangos, quien no llega a la octava parte de la tuya cae redondo."},
	"mandato": {"nombre": "Mandato", "sitio": Vector2i(3, 2), "icono": ["sello"], "tecnica": true,
		"texto": "Habilidad nueva en la postura Físico: mantén para cargar y suelta. Tu voluntad cae alrededor: quien vale la cuarta parte que tú se desploma, quien se te acerca se arrodilla y a quien es más fuerte apenas lo mueve."},
	"distancia": {"nombre": "Sin tocar", "sitio": Vector2i(2, 3), "rangos": 3, "icono": ["puno", "soplo"], "uno": ["presencia", "mandato"], "de": "golpe", "da": {"lejos": 0.27},
		"texto": "Tus puñetazos llegan a donde no llega el brazo: a {lejos_metros} m, con parte de su daño."},
	"rodillas": {"nombre": "De rodillas", "sitio": Vector2i(3, 3), "rangos": 3, "icono": ["rodillas"], "uno": ["presencia", "mandato"], "da": {"rodillas": 0.15},
		"texto": "Tu voluntad pesa más y dura más: frena, afloja y aturde con más fuerza."},
	"eco": {"nombre": "Que retumbe", "sitio": Vector2i(2, 4), "icono": ["campana"], "uno": ["distancia", "rodillas"], "cierra": "seco", "de": "mandato", "da": {"eco": 1.0},
		"texto": "El Mandato llega {eco_lejos} m más lejos y, al momento, suelta una segunda onda con la mitad de fuerza."},
	"seco": {"nombre": "Sin avisar", "sitio": Vector2i(3, 4), "icono": ["rayo"], "uno": ["distancia", "rodillas"], "cierra": "eco", "de": "mandato", "da": {"seco": 1.0},
		"texto": "El Mandato se carga entero en un tercio de segundo y se recarga un tercio antes."},
	"herido": {"nombre": "Quien sangra, cede", "sitio": Vector2i(2, 5), "rangos": 2, "icono": ["gota", "sello"], "uno": ["eco", "seco"], "da": {"herido": 0.40},
		"texto": "Para tu voluntad, un rival herido vale menos: cuanta menos vida le queda, menos cuenta su puntuación."},
	"aire": {"nombre": "Aire de plomo", "sitio": Vector2i(3, 5), "rangos": 3, "icono": ["mazo_aire"], "uno": ["eco", "seco"], "da": {"aire": 0.07},
		"texto": "A quien está bajo tu voluntad todo lo tuyo le hace más daño."},
	"tributo": {"nombre": "Tributo", "sitio": Vector2i(2, 6), "rangos": 3, "icono": ["corazon", "mas"], "uno": ["herido", "aire"], "de": "mandato", "da": {"tributo": 0.025},
		"texto": "Por cada rival que se dobla ante tu Mandato recuperas parte de tu vida."},
	"sello": {"nombre": "El sello", "sitio": Vector2i(3, 6), "cumbre": true, "icono": ["sello", "mas"], "uno": ["herido", "aire"], "de": "mandato", "da": {"sello": 1.0},
		"texto": "Con la carga entera, el Mandato deja tu sello en el suelo {sello_dura} s. Dentro mandas tú: los demás siguen bajo tu voluntad, y tú pegas más y nada te aturde."},
}


static func tecnica(id: String) -> Tecnica:
	match id:
		"gancho":
			return TecnicaMamporro.new(TecnicaMamporro.GANCHO)
		"pisoton":
			return TecnicaMamporro.new(TecnicaMamporro.PISOTON)
		"plantar":
			return TecnicaGuardia.new(TecnicaGuardia.PLANTAR)
		"quiebro":
			return TecnicaQuiebro.new()
		"mandato":
			return TecnicaMandato.new()
	return null
