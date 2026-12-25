class_name Tacticas
extends RefCounted
## Como usa un bot cada habilidad. Una entrada por habilidad, con su id; lo que falte vale lo de BASE. Las de las frutas nuevas van en su propio archivo (PLAN).

## como: un toque; varios seguidos; mantener pulsado; mantener para apuntar y soltar
enum { TOQUE, SERIE, MANTEN, APUNTA }

## desde, hasta: metros al rival a los que la usa. dura: segundos con el dedo puesto. toques, ritmo: cuantos y cada cuanto.
## peso: cuanto le gusta. mueve: que hace con los pies mientras tanto (quieto, persigue, rodea).
## hace: ataca; defiende (si le estan pegando); cura (herido); rebobina (si acaba de perder mucha vida); huye (herido o acosado)
## atrapa: deja al rival sin moverse; con el jugador no se abusa
const BASE := {"desde": 0.0, "hasta": 12.0, "como": TOQUE, "dura": Vector2(0.5, 0.9), "toques": 3, "ritmo": 0.36, "peso": 1.0, "mueve": "rodea", "hace": "ataca", "atrapa": false}

const PLAN := {
	"golpe": {"hasta": 1.5, "como": SERIE, "toques": 4, "peso": 0.45, "mueve": "persigue"},
	# marines
	"sable": {"hasta": 1.7, "como": SERIE, "ritmo": 0.42, "peso": 1.5, "mueve": "persigue"},
	"carga": {"desde": 2.6, "hasta": 5.2, "peso": 1.5, "mueve": "quieto"},
	"afondo": {"desde": 2.4, "hasta": 8.0, "peso": 2.2, "mueve": "quieto"},      # las de la comandante
	"lunas": {"desde": 3.5, "hasta": 12.0, "peso": 1.4, "mueve": "quieto"},
	"ronda": {"hasta": 13.0, "peso": 2.0, "mueve": "quieto"},      # la del sereno
	"hebra": {"desde": 2.0, "hasta": 10.0, "peso": 2.0, "mueve": "quieto"},      # el hilo largo de la sastra
	"alagua": {"hasta": 60.0, "mueve": "quieto", "hace": "defiende"},      # la herrera, a templarse: no le hace falta ver a nadie
	"envite": {"hasta": 60.0, "mueve": "quieto", "hace": "defiende"},      # el del crupier: echa el dado y ya
	"topetazo": {"desde": 3.0, "hasta": 12.0, "peso": 2.0, "mueve": "quieto"},      # el del capitan de la mina
	"enroque": {"hasta": 14.0, "peso": 2.0, "mueve": "quieto"},      # el del capitan de la Aldaba
	"arria": {"hasta": 18.0, "peso": 2.0, "mueve": "persigue"},      # las de la capitana de los cables
	"tensa": {"hasta": 12.0, "peso": 1.6, "mueve": "quieto"},
	"garfio": {"desde": 3.0, "hasta": 9.5, "peso": 2.2, "mueve": "quieto"},
	"derodillas": {"hasta": 12.0, "peso": 2.0, "mueve": "quieto"},
	"fusil": {"desde": 4.5, "hasta": 15.0, "peso": 2.0, "mueve": "quieto"},
	"culatazo": {"hasta": 1.5, "peso": 3.0, "mueve": "quieto"},
	# las que dan los talentos
	"gancho": {"hasta": 2.4, "peso": 1.6, "mueve": "persigue"},
	"plantar": {"hasta": 5.0, "hace": "defiende", "mueve": "quieto"},
	"pisoton": {"hasta": 2.8, "peso": 1.8, "mueve": "quieto"},
	"golpelejos": {"hasta": 4.4, "como": SERIE, "toques": 4, "peso": 1.1, "mueve": "persigue"},
	"quiebro": {"hasta": 7.0, "hace": "defiende", "mueve": "rodea"},
	"mandato": {"hasta": 5.5, "como": APUNTA, "dura": Vector2(0.7, 1.15), "peso": 2.0, "mueve": "quieto"},
	"quite": {"hasta": 4.0, "hace": "defiende", "mueve": "quieto"},
	"remolino": {"hasta": 2.0, "peso": 1.8, "mueve": "persigue"},
	"tajofinal": {"desde": 0.5, "hasta": 8.0, "peso": 2.0, "mueve": "quieto"},
	"perdigones": {"hasta": 3.6, "peso": 1.8, "mueve": "persigue"},
	"petardo": {"desde": 2.5, "hasta": 10.0, "peso": 1.4, "mueve": "quieto"},
	"plomo": {"desde": 1.5, "hasta": 13.0, "peso": 2.4, "mueve": "quieto"},
	# Panal
	"domo": {"hasta": 6.0, "como": MANTEN, "dura": Vector2(1.3, 2.3), "hace": "defiende"},
	"muro": {"desde": 2.5, "hasta": 14.0, "como": MANTEN, "dura": Vector2(1.0, 1.8), "hace": "defiende", "mueve": "quieto"},
	"ariete": {"desde": 1.0, "hasta": 11.0, "peso": 1.4},
	"prensa": {"desde": 2.5, "hasta": 13.0, "atrapa": true},
	"tenaza": {"desde": 1.5, "hasta": 13.0, "peso": 1.2, "atrapa": true},
	# Forja
	"filo": {"hasta": 2.0, "como": SERIE, "ritmo": 0.34, "peso": 1.5, "mueve": "persigue"},
	"rafaga": {"desde": 3.0, "hasta": 14.0, "como": MANTEN, "dura": Vector2(1.2, 2.4)},
	"bombarda": {"desde": 4.5, "hasta": 14.0, "como": APUNTA, "dura": Vector2(0.7, 1.0)},
	"torbellino": {"hasta": 2.6, "como": MANTEN, "dura": Vector2(1.4, 3.0), "mueve": "persigue"},
	"arpon": {"desde": 3.0, "hasta": 12.0, "atrapa": true},
	# Tinta
	"trazo": {"desde": 1.5, "hasta": 9.0, "como": SERIE, "ritmo": 0.42, "peso": 1.4},
	"charco": {"desde": 3.0, "hasta": 12.0, "como": APUNTA, "dura": Vector2(0.4, 0.7)},
	"buceo": {"desde": 1.5, "hasta": 9.0, "como": MANTEN, "dura": Vector2(1.2, 3.2), "mueve": "persigue"},
	"doble": {"hasta": 8.0, "hace": "huye"},
	"marea": {"desde": 2.0, "hasta": 9.0},
	# Zarza
	"latigo": {"hasta": 3.8, "como": SERIE, "ritmo": 0.40, "peso": 1.5, "mueve": "persigue"},
	"vaina": {"desde": 2.5, "hasta": 11.0},
	"cepo": {"desde": 2.0, "hasta": 12.0, "atrapa": true},
	"jardin": {"hasta": 12.0, "hace": "cura"},
	"fauces": {"desde": 2.5, "hasta": 11.0, "como": APUNTA, "dura": Vector2(0.45, 0.75), "atrapa": true},
	# Pendulo
	"aguja": {"desde": 1.5, "hasta": 11.0, "como": SERIE, "toques": 4, "peso": 1.4},
	"remanso": {"desde": 2.5, "hasta": 12.0, "como": APUNTA, "dura": Vector2(0.4, 0.7)},
	"rebobina": {"hasta": 20.0, "hace": "rebobina"},
	"pausa": {"desde": 1.5, "hasta": 12.0, "atrapa": true},
	"campanada": {"hasta": 4.0, "como": APUNTA, "dura": Vector2(0.9, 1.9)},
	# Nimbo
	"chispazo": {"desde": 1.0, "hasta": 8.5, "como": SERIE, "toques": 4, "ritmo": 0.44, "peso": 1.4},
	"vendaval": {"desde": 1.0, "hasta": 6.0, "como": MANTEN, "dura": Vector2(1.0, 2.2), "peso": 0.7},
	"centella": {"desde": 3.5, "hasta": 9.5, "mueve": "persigue"},
	"nube": {"desde": 2.0, "hasta": 13.0},
	"tormenta": {"hasta": 6.0, "como": MANTEN, "dura": Vector2(1.8, 3.4), "mueve": "quieto"},
	# Geoda
	"punos": {"hasta": 1.7, "como": SERIE, "ritmo": 0.40, "peso": 1.5, "mueve": "persigue"},
	"grieta": {"desde": 1.5, "hasta": 10.5},
	"coraza": {"hasta": 5.0, "hace": "defiende"},
	"prisma": {"desde": 2.0, "hasta": 13.0, "como": MANTEN, "dura": Vector2(1.6, 3.2)},
	"menhir": {"desde": 2.5, "hasta": 11.5, "como": APUNTA, "dura": Vector2(0.45, 0.8)},
}


static func de(id: String) -> Dictionary:
	return BASE.merged(PLAN[id] if PLAN.has(id) else Frutas.plan(id), true)
