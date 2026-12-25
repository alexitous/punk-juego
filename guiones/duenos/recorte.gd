class_name Recorte
extends Bot
## Un recorte de papel de la encuadernadora: tiene su figura y sus gestos, pero es plano, sin color, y de un golpe se arruga. Solo sabe tirar aviones. No es nadie: ni da
## experiencia ni cuenta como tumbado. Espera fuera, ya hecho, hasta que salta de una caja (Trile): fabricarlo en plena pelea seria un tiron.

const GRUESO := 0.05           ## parte de lo que abulta ella de delante a atras
const DURA := 13.0             ## segundos que aguanta sin que lo rompan
const PAPEL := Color(1.0, 0.97, 0.88)

var ella: Encuadernadora
var _queda := 0.0
var _donde := Vector3.ZERO


func _init() -> void:
	super()
	bando = Marine.BANDO
	salud = 1.0
	primera = "pliego"
	vuelve = false
	de_papel = true
	pesa = {"avion": 0.55, "golpe": 0.5}


func _ready() -> void:
	super()
	_fuera()


func _carga_modelo() -> void:
	_piel = Uniforme.pintura("encuadernadora")
	_piel.set_shader_parameter("papel", 1.0)
	_piel.set_shader_parameter("tinte", PAPEL)
	_modelo = Uniforme.viste(_piel, "encuadernadora")
	_pinturas = [_piel]


func _equipa(id: String) -> void:
	repertorio.come(id)
	for i in range(1, repertorio.fruta.size()):
		repertorio.fruta[i].lista = false


func _sortea(_tenia: String) -> String:
	return primera


func _sitio() -> Vector3:
	return _donde


func rotulo() -> String:
	return "Recorte"


## Sin un ruido: aun no ha salido
func _fuera() -> void:
	vida = 0.0
	_caido_t = SE_VA
	esconde(true)


func salta(p: Vector3) -> void:
	_donde = Vector3(p.x, 0.0, p.z)
	_queda = DURA
	_vuelve()
	esconde(false)
	cabeza.presa = ella.presa if ella.presa != null else ella.humano


func arruga() -> void:
	if not en_pie():
		return
	PliegoRestos.revienta(get_parent(), pecho(), 6, 3.0, 0.15, [PliegoPapel.CREMA, PliegoPapel.CREMA, PliegoPapel.BERMELLON])
	Efectos.chispas(get_parent(), pecho(), Vector3.UP, PliegoPapel.CREMA, 12)
	vida = 0.0
	_suelta_boton()
	_corta()
	cabeza.olvida()
	entrada.vector = Vector2.ZERO
	_caido_t = SE_VA
	esconde(true)


func _al_recibir(_cantidad: float) -> void:
	vida = 1.0      # arruga() recoge todo lo suyo, y para eso tiene que estar en pie
	arruga()


## Siempre de cara a quien juega: de canto no se lo veria
func _physics_process(dt: float) -> void:
	var ante := humano if is_instance_valid(humano) else null
	if en_pie() and ante != null:
		var d := ante.global_position - global_position
		apunta = atan2(d.x, d.z)
	super(dt)
	if en_pie():
		_queda -= dt
		if _queda <= 0.0 or not is_instance_valid(ella) or not ella.en_pie():
			arruga()


func _process(dt: float) -> void:
	super(dt)
	_modelo.scale.z = _modelo.scale.x * GRUESO
