class_name Pirata
extends Marine
## Un pirata cualquiera: cara, ropa, arma, nombre y nivel al azar. Va a lo suyo, con su cuadrilla (Cuadrilla), y solo se defiende. Lucha como un marine raso, con
## sable o con fusil. Alguno es de renombre: mas fuerte, con el panuelo dorado.

const PREMIA := 3.0            ## veces lo que da tumbar a un marine de los que volvian: estos se acaban
const SUYO := Vector2(0.60, 0.95)      ## donde no hay nivel propio (Albada), entre que partes del de quien juega

const EL := ["Rufo", "Cosme", "Ginés", "Anselmo", "Bruno", "Lope", "Matías", "Nuño", "Quintín", "Ramón", "Tadeo", "Ulises", "Zoilo", "Jacobo", "Ismael", "Froilán"]
const ELLA := ["Nela", "Petra", "Lupe", "Marta", "Olalla", "Sabina", "Tecla", "Inés", "Brígida", "Carmela", "Dorotea", "Engracia", "Leonor", "Rita", "Úrsula", "Vera"]
## para los dos; y los que cambian, primero el de ellos
const MOTES := ["Malasombra", "Patacorta", "Media Suela", "Cuatro Dedos", "Sinmigas", "Buenas Noches", "Tresnudos", "Salmuera", "Cara de Luna", "Ni Hablar", "Pocas Prisas", "Remolacha",
	"Siete Mantas", "Medio Pan", "Cuello Duro", "Mal Café", "Barlovento", "Escorbuto", "Tapón", "Ayer Mismo"]
const APODOS := [["el Zurdo", "la Zurda"], ["el Seco", "la Seca"], ["el Mudo", "la Muda"], ["el Fino", "la Fina"], ["el Largo", "la Larga"], ["el Tuerto", "la Tuerta"], ["el Rubio", "la Rubia"],
	["el Formal", "la Formal"], ["el Tranquilo", "la Tranquila"], ["el Sordo", "la Sorda"]]

var suyo := {}                 ## como va: `ropa`, `tinte` y lo que `lleva` puesto (Uniforme.pirata_al_azar)
var nivel := 1

var _r := RandomNumberGenerator.new()


## `como`: el aspecto que le ha tocado; {}, uno cualquiera
func _init(semilla := -1, como := {}, de_renombre := false) -> void:
	super()
	_r.seed = semilla if semilla >= 0 else randi()
	mando = de_renombre
	premia = PREMIA
	suyo = como if not como.is_empty() else Uniforme.pirata_al_azar(_r)
	nombre = _se_llama()


func otro_nombre() -> void:
	nombre = _se_llama()


func _se_llama() -> String:
	var ella: bool = Uniforme.es_ella(suyo["ropa"])
	var n: String = (ELLA if ella else EL)[_r.randi() % (ELLA if ella else EL).size()]
	if _r.randf() < 0.35:
		return "%s %s" % [n, APODOS[_r.randi() % APODOS.size()][int(ella)]]
	return "%s %s" % [n, MOTES[_r.randi() % MOTES.size()]]


func _carga_modelo() -> void:
	ropa = suyo["ropa"]
	_piel = Uniforme.pintura(ropa)
	_piel.set_shader_parameter("color_zona", _panuelo())
	_modelo = Uniforme.viste(_piel, ropa)
	for c: String in suyo["lleva"]:
		Uniforme.cuelga(_modelo, c, ropa, _panuelo())
	_pinturas = [_piel]
	arsenal.cuelga(_modelo)


func _panuelo() -> Color:
	return Escalafon.ORO if mando else suyo["tinte"]


func _sortea(_tenia: String) -> String:
	var de_aqui: String = Islas.ficha(Escenario.actual.datos.id).get("arma", "") if Escenario.actual != null and Escenario.actual.datos != null else ""
	return de_aqui if de_aqui != "" else "fusil" if _r.randf() < 0.4 else "sable"


## Los de una isla son de su nivel; donde no lo hay, algo por debajo de quien juega. Uno de renombre sabe pelear, como los mandos (Escalafon)
func se_prepara() -> void:
	var ficha := Islas.ficha(Escenario.actual.datos.id) if Escenario.actual != null else {}
	var de_aqui: Vector2i = ficha.get("nivel", Vector2i.ZERO)
	if de_aqui != Vector2i.ZERO:
		nivel = de_aqui.y if mando else _r.randi_range(de_aqui.x, de_aqui.y)
	else:
		var tuyo := humano.talentos.nivel if humano != null and humano.talentos != null else 1
		nivel = maxi(1, roundi(tuyo * (Escalafon.MANDO if mando else _r.randf_range(SUYO.x, SUYO.y))))
	Escalafon.pon(self, nivel)


func color() -> Color:
	return (suyo["tinte"] as Color).lerp(OCRE, 0.35)


func rotulo() -> String:
	return nombre


## Encima de la barra, mientras pelea: solo los de renombre
func cargo() -> String:
	return nombre if mando else ""
