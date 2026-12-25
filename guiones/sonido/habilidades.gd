class_name SonidoHabilidades
extends RefCounted
## Que suena con cada habilidad, por su id: el de Tecnica o, si lo que sale lleva otro nombre, el que se le dio a Choque.nuevo. Solo los momentos que hagan falta:
##   pulsa  al lanzarla                          sale   cuando el ataque sale de verdad (Choque.nuevo o suelto): la bola, el tajo, la ola
##   cae    justo cuando va a herir, de o no de  da     a quien le da, ademas del golpe, que suena siempre segun lo fuerte que sea
##   acaba  al dejar de estar en marcha          cada   [sonido, segundos, los que tarda el primero]: lo que se repite mientras dura
##   corta  al acabar se calla lo de `pulsa`, que dura mas     hueco  segundos entre dos iguales, si no son los de siempre     calla  la ficha que aqui no suena
## `cae` y `sale` pueden ser una lista: uno para cada vez que pasa, y el ultimo para las demas. Lo gordo se tiene que oir antes de que caiga: con `pulsa` o `sale`.

const TODAS := {
	# --- Panal: cristal y zumbido
	"domo": {"pulsa": "panal_sale", "acaba": "panal_acaba"},
	"muro": {"pulsa": "panal_sale", "acaba": "panal_acaba"},
	"ariete": {"pulsa": "panal_lanza", "da": "panal_da"},
	"prensa": {"pulsa": "panal_prensa", "acaba": "panal_aplasta", "corta": true},
	"tenaza": {"pulsa": "panal_lanza", "cae": "panal_aplasta"},
	# --- Forja: hierro
	"filo": {"pulsa": "forja_filo", "da": "forja_da"},
	"rafaga": {"pulsa": "forja_gira", "cada": ["forja_tiro", 0.1, 0.2]},      # sus fichas salen todas de una vez: los tiros se cuentan aqui
	"bombarda": {"pulsa": "forja_carga", "sale": "forja_canon"},
	"torbellino": {"pulsa": "forja_vuelta", "cada": ["forja_vuelta", 0.42], "da": "forja_da"},
	"arpon": {"sale": "forja_cadena", "da": "forja_da"},
	# --- Tinta: liquido espeso
	"trazo": {"sale": "tinta_trazo", "da": "tinta_da"},
	"charco": {"pulsa": "tinta_charco"},
	"buceo": {"pulsa": "tinta_bucea", "sale": "tinta_brota"},
	"doble": {"pulsa": "tinta_doble"},
	"marea": {"sale": "tinta_marea", "da": "tinta_da", "hueco": 1.0},
	# --- Zarza: madera que cruje
	"latigo": {"pulsa": "zarza_latigo", "da": "zarza_da"},
	"vaina": {"pulsa": "zarza_brota", "sale": "zarza_tiro"},
	"cepo": {"pulsa": "zarza_brota", "cae": "zarza_cepo"},
	"jardin": {"pulsa": "zarza_jardin"},
	"fauces": {"pulsa": "zarza_abre", "cae": ["zarza_cepo", "zarza_muerde"]},      # sale del suelo y, dos decimas despues, muerde
	# --- Pendulo: tictac y campana
	"aguja": {"sale": "pendulo_aguja", "da": "pendulo_da"},
	"remanso": {"pulsa": "pendulo_remanso"},
	"rebobina": {"pulsa": "pendulo_rebobina"},
	"pausa": {"pulsa": "pendulo_pausa"},
	"campanada": {"pulsa": "pendulo_carga", "sale": "pendulo_campanada", "corta": true},
	# --- Nimbo: trueno
	"chispazo": {"pulsa": "nimbo_chispa", "da": "nimbo_da"},
	"vendaval": {"pulsa": "nimbo_viento", "cada": ["nimbo_viento", 0.85]},
	"centella": {"pulsa": "nimbo_centella", "da": "nimbo_da"},
	"nube": {"pulsa": "nimbo_nube", "cae": "nimbo_rayo"},
	"tormenta": {"pulsa": "nimbo_nube", "cae": "nimbo_tormenta", "hueco": 0.6},
	# --- Geoda: piedra y vidrio
	"punos": {"pulsa": "geoda_puno", "da": "geoda_da"},
	"grieta": {"sale": "geoda_grieta", "da": "geoda_da"},
	"coraza": {"pulsa": "geoda_crece"},
	"prisma": {"pulsa": "geoda_prisma", "cada": ["geoda_prisma", 1.0], "corta": true},
	"menhir": {"pulsa": "geoda_cae", "cae": "geoda_menhir", "hueco": 0.6},
	# --- Orbita: un hueco grave
	"satelite": {"sale": "orbita_lanza", "da": "orbita_da"},
	"anillo": {"pulsa": "orbita_anillo", "sale": "orbita_suelta", "da": "orbita_da"},
	"honda": {"pulsa": "orbita_honda", "da": "orbita_da"},
	"ingravidez": {"pulsa": "orbita_flota", "cae": "orbita_cae", "hueco": 0.6},
	"colapso": {"pulsa": "orbita_traga", "cae": "orbita_estalla", "hueco": 0.6},
	# --- Verbena: trompetillas y petardos
	"matasuegras": {"pulsa": "verbena_soplo", "da": "verbena_da"},
	"confeti": {"pulsa": "verbena_soplo", "cae": "verbena_petardo"},
	"globos": {"pulsa": "verbena_globo"},
	"pinata": {"pulsa": "verbena_pinata"},
	"tarta": {"sale": "verbena_soplo", "cae": "verbena_tarta"},
	# --- Hilvan: hilo y tijera
	"puntada": {"pulsa": "hilvan_puntada", "da": "hilvan_da"},
	"enhebra": {"sale": "hilvan_hilo", "da": "hilvan_tensa"},
	"remiendo": {"pulsa": "hilvan_parche"},
	"acerico": {"sale": "hilvan_alfiler", "da": "hilvan_da", "hueco": 0.3},
	"tijera": {"pulsa": "hilvan_abre", "cae": "hilvan_corta", "hueco": 0.6},
	# --- Pliego: papel
	"avion": {"pulsa": "pliego_dobla", "sale": "pliego_avion", "da": "pliego_da"},
	"abanico": {"pulsa": "pliego_abanico", "da": "pliego_da"},
	"caja": {"pulsa": "pliego_caja", "acaba": "pliego_arruga"},
	"grulla": {"pulsa": "pliego_grulla", "da": "pliego_da"},
	"tigre": {"pulsa": "pliego_tigre", "da": "pliego_da", "acaba": "pliego_arruga"},
	# --- Siesta: blando, y un despertador
	"almohada": {"pulsa": "siesta_almohada", "da": "siesta_da"},
	"bostezo": {"pulsa": "siesta_bostezo"},
	"manta": {"pulsa": "siesta_manta"},
	"ovejas": {"sale": "siesta_oveja", "cae": "siesta_bote", "da": "siesta_da", "hueco": 0.2},
	"despertador": {"sale": "siesta_tictac", "cae": "siesta_timbre", "hueco": 0.6},
	# --- Azar: dados y naipes
	"dados": {"sale": "azar_dado", "da": "azar_da"},
	"naipes": {"sale": "azar_naipe", "da": "azar_naipe"},
	"ruleta": {"sale": "azar_ruleta", "cae": "azar_bola", "hueco": 0.6},
	"cambiazo": {"pulsa": "azar_cambiazo"},
	"bote": {"pulsa": "azar_palanca", "cae": "azar_monedas", "hueco": 0.6},
	# --- Gambito: piezas sobre un tablero
	"peon": {"pulsa": "gambito_mueve", "da": "gambito_da"},
	"alfil": {"pulsa": "gambito_alfil", "da": "gambito_da"},
	"caballo": {"pulsa": "gambito_caballo", "cae": "gambito_cae", "hueco": 0.6},
	"torre": {"pulsa": "gambito_torre", "sale": "gambito_torre", "cae": "gambito_da", "hueco": 0.4},
	"jaque": {"pulsa": "gambito_tablero", "sale": "gambito_mueve", "cae": ["gambito_cae", "gambito_cae", "gambito_jaque"], "hueco": 0.3},
	# --- Idolo: piedra enorme y un gong
	"manotazo": {"pulsa": "idolo_mano", "da": "idolo_da"},
	"palma": {"pulsa": "idolo_llama", "cae": "idolo_palma", "hueco": 0.6},
	"plegaria": {"pulsa": "idolo_mano", "sale": "idolo_plegaria"},
	"mirada": {"pulsa": "idolo_mirada", "cada": ["idolo_mirada", 0.5], "corta": true},
	"despertar": {"pulsa": "idolo_despierta", "sale": "idolo_mano", "cae": "idolo_da", "hueco": 0.3},
	# --- Abismo: agua honda
	"medusas": {"pulsa": "abismo_medusa", "da": "abismo_da"},
	"presion": {"pulsa": "abismo_brota", "cae": "abismo_presion", "hueco": 0.6},
	"tentaculos": {"pulsa": "abismo_brota", "cae": "abismo_azota", "hueco": 0.15},
	"burbuja": {"pulsa": "abismo_burbuja", "sale": "abismo_revienta"},
	"ballena": {"pulsa": "abismo_canta", "cae": "abismo_ballena", "hueco": 0.6},
	# --- Eclipse: un acorde que se apaga
	"fulgor": {"pulsa": "eclipse_rayo", "da": "eclipse_da"},
	"menguante": {"pulsa": "eclipse_luna", "da": "eclipse_da"},
	"aureola": {"pulsa": "eclipse_aureola"},
	"mediodia": {"pulsa": "eclipse_sol", "cae": "eclipse_posa", "hueco": 0.6},
	"totalidad": {"pulsa": "eclipse_oscurece", "sale": "eclipse_asoma", "cae": "eclipse_diamante", "hueco": 0.6},
	# --- Macedonia: fruta madura, cocos huecos y una ensaladera de loza
	"frutazo": {"sale": "macedonia_lanza", "cae": "macedonia_revienta", "hueco": 0.08},
	"cascaras": {"pulsa": "macedonia_lanza"},      # el resbalon lo pide ComunTumbo
	"mediasandia": {"pulsa": "macedonia_lanza", "cada": ["rompe_planta", 0.5, 0.45], "cae": "macedonia_revienta"},
	"cocotero": {"pulsa": "macedonia_lanza", "cae": "macedonia_coco"},
	"ensaladera": {"cae": "macedonia_gong", "hueco": 0.5},      # y el del cucharon lo pide ella
	# --- Derribo: motor de obra, hierro gordo y cascote
	"cazo": {"pulsa": "derribo_cazo"},
	"demoledora": {"pulsa": "derribo_motor", "cae": "derribo_bola", "hueco": 0.4},
	"martillo": {"cada": ["derribo_martillo", 0.3, 0.14]},
	"parapeto": {"pulsa": "derribo_cazo", "sale": "derribo_motor"},
	"fachada": {"pulsa": "derribo_motor", "sale": "cruje", "cae": "derrumbe", "hueco": 0.6},      # arranca la obra, y cae como una casa del pueblo
	# --- Caracol: baba, concha hueca y una tuba sin prisa. La carrera sale con el petardo de Verbena
	"babazo": {"sale": "caracol_escupe"},
	"reptar": {"pulsa": "caracol_escupe", "cada": ["caracol_repta", 0.42, 0.12]},
	"concha": {"pulsa": "caracol_concha", "acaba": "caracol_escupe"},
	"carrera": {"pulsa": "verbena_petardo"},
	"yaviene": {"pulsa": "caracol_tuba", "cae": "caracol_escupe", "hueco": 0.6},
	# --- las armas y el cuerpo
	"golpe": {"sale": "golpe_aire"},
	"gancho": {"pulsa": "gancho"},
	"pisoton": {"pulsa": "gancho", "cae": "pisoton"},
	"plantar": {"pulsa": "plantar"},
	"quiebro": {"pulsa": "quiebro"},
	"mandato": {"pulsa": "mandato_carga", "corta": true},      # el golpe, al salir la onda (SelloTemple.onda)
	"sable": {"pulsa": "sable", "da": "sable_da"},
	"carga": {"pulsa": "carga", "da": "sable_da"},
	"quite": {"pulsa": "sable"},                              # si para algo, Sonido.para
	"remolino": {"pulsa": "remolino", "cada": ["remolino", 0.3], "da": "sable_da"},
	"tajofinal": {"pulsa": "tajofinal_aviso", "cae": "tajofinal", "da": "sable_da", "hueco": 0.5},
	"medialuna": {"sale": "media_luna", "da": "sable_da"},
	"fusil": {"pulsa": "fusil_apunta"},
	"bala": {"sale": "fusil"},
	"culatazo": {"pulsa": "gancho", "da": "culatazo"},
	"perdigones": {"pulsa": "fusil_apunta"},
	"perdigon": {"sale": "perdigones"},
	"petardo": {"pulsa": "mecha", "calla": "perdigon"},      # lo tira con la mano
	"plomo": {"pulsa": "fusil_apunta"},
	"bola": {"sale": "golpe_aire"},
	# --- lo que solo hacen los duenos
	"hebra": {"pulsa": "hilvan_hilo", "da": "hilvan_tensa"},      # el hilo largo de la sastra mayor, de Ovillo
	"alagua": {"pulsa": "forja_carga"},      # la herrera de Yunque, a templarse: el resto lo pide ella
	"ascua": {"da": "forja_da"},
	"envite": {},      # el del crupier de Cubilete: lo que suena lo piden el dado y las monedas
	"monedas": {"da": "azar_da"},
	"cargado": {"da": "golpe_fuerte"},
	"topetazo": {"pulsa": "geoda_crece", "sale": "carga", "da": "golpe_fuerte"},      # el del capitan de la mina de Luna Cobre
	"arria": {"da": "golpe_fuerte"},      # las de la capitana de los cables: lo demas lo hacen sonar ellas
	"tensa": {"da": "golpe_medio"},
	"garfio": {"da": "golpe_medio"},
	"enroque": {"da": "golpe_fuerte"},      # el del capitan de la Aldaba: lo demas lo hacen sonar sus torres
	"afondo": {"sale": "carga", "da": "sable_da"},
	"derodillas": {"pulsa": "mandato_carga", "corta": true},
	"lunas": {"sale": "media_luna", "da": "sable_da", "hueco": 0.2},
	"ronda": {"pulsa": "ronda"},
}

## A que suena darle a quien va cubierto con esa fruta, o a lo que esa fruta ha levantado
const CUBRE := {
	"": "golpe_bronce", "panal": "golpe_cristal", "geoda": "golpe_cristal", "forja": "golpe_bronce", "tinta": "tinta_da", "zarza": "golpe_madera", "pendulo": "golpe_bronce", "nimbo": "parado",
	"orbita": "golpe_piedra", "verbena": "golpe_tela", "hilvan": "golpe_tela", "pliego": "golpe_papel", "siesta": "golpe_tela", "azar": "golpe_papel", "gambito": "golpe_madera", "idolo": "golpe_piedra",
	"abismo": "abismo_da", "eclipse": "golpe_bronce", "macedonia": "macedonia_revienta", "derribo": "golpe_bronce", "caracol": "caracol_concha",
}
