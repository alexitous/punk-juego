class_name Duelo
extends Node3D
## La pelea con el dueno de una isla (Islas: `dueno` y `pista`). Espera en el centro de su pista y llama a quien pasa cerca. Al entrar quien juega, o al herirlo
## desde fuera, los demas enemigos se apartan, o se ponen a sus ordenes si es de los que mandan (Cabo), y empieza. Si quien juega se va lejos, lo deja y recupera la vida. Al tumbarlo se gana, la primera vez, un punto de
## talento; y no vuelve a su pista hasta que se desembarque otra vez.

enum Fase { NADIE, ESPERA, PELEA, HECHO }

const CLASES := {"pregonera": "res://guiones/duenos/pregonera.gd", "cabo": "res://guiones/duenos/cabo.gd", "encuadernadora": "res://guiones/duenos/encuadernadora.gd",
	"comandante": "res://guiones/duenos/comandante.gd", "sereno": "res://guiones/duenos/sereno.gd", "sastra": "res://guiones/duenos/sastra.gd", "herrera": "res://guiones/duenos/herrera.gd", "crupier": "res://guiones/duenos/crupier.gd",
	"minero": "res://guiones/duenos/minero.gd", "alcaide": "res://guiones/duenos/alcaide.gd", "capitana": "res://guiones/duenos/capitana.gd"}
const ENTRA := 9.5             ## metros al centro a los que empieza
const SE_VA := 27.0            ## y a los que lo deja: el doble de la pista...
const AL_LADO := 10.0          ## ...si no lo tiene a menos de estos
const OYE := 26.0              ## desde donde se le oye llamar
const LLAMA := 7.0             ## segundos entre dos llamadas
const VUELVEN := 5.0           ## segundos despues de acabar hasta que vuelven los demas
const CONFETI: Array[Color] = [Color(0.86, 0.15, 0.47), Color(1.0, 0.80, 0.18), Color(0.10, 0.64, 0.66)]

var juego: Node3D              ## principal.gd
var isla := ""
var dueno: Dueno
var fase := Fase.NADIE
var _t := 0.0
var _dicho := false            ## a la isla, si ya no manda nadie en ella


## Le deja sitio en esa isla, si tiene dueno. El sale con los demas enemigos (principal.puebla)
static func pon(juego_: Node3D, isla_: String) -> Duelo:
	var f := Islas.ficha(isla_)
	if not f.has("dueno") or not f.has("pista"):
		return null
	var d := Duelo.new()
	d.juego = juego_
	d.isla = isla_
	d.position = f["pista"]
	juego_.add_child(d)
	return d


## El dueno, en su sitio. Si ya lo han tumbado en esta visita, no
func prepara() -> void:
	if fase == Fase.HECHO or is_instance_valid(dueno):
		return
	var suya: Dictionary = Islas.ficha(isla)["dueno"]
	dueno = load(CLASES[suya["es"]]).new()
	dueno.nivel = suya["nivel"]
	dueno.pista = global_position
	if dueno is Cabo:      # hay muchos: cada uno se llama, viste y habla como el de su isla
		dueno.nombre = suya["quien"]
		dueno.corto = " ".join(dueno.nombre.split(" ").slice(0, 2))      # «El encargado de la grada»: «¡Has tumbado al encargado!»
		dueno.ropa = suya.get("ropa", "marine")
		dueno.llamadas = suya.get("llama", Cabo.LLAMADAS)
	dueno.humano = juego.jugador
	dueno.marcador = juego.marcador
	dueno.position = global_position
	juego.add_child(dueno)
	dueno.reset_physics_interpolation()
	dueno.molestado.connect(_empieza)
	juego.bots.append(dueno)
	juego.barra_dueno.escucha(dueno)
	juego.minimapa.dueno = dueno
	fase = Fase.ESPERA
	_t = 1.0


func _lejos() -> float:
	var d: Vector3 = juego.jugador.global_position - global_position
	return Vector2(d.x, d.z).length()


func _exit_tree() -> void:
	juego.camara.duelo = 0.0


func _physics_process(dt: float) -> void:
	_t -= dt
	if not _dicho and juego.jugador.progreso != null:
		_dicho = true
		if juego.jugador.progreso.duenos.has(isla):
			_avisa_a_la_isla(true)
	juego.camara.duelo = 1.0 if fase == Fase.PELEA else 0.0
	if fase == Fase.HECHO:
		if _t <= 0.0 and _t + dt > 0.0:
			_que_vuelvan()
		return
	if not is_instance_valid(dueno):      # se lo han llevado con los demas: han tumbado a quien juega (Derrota)
		fase = Fase.NADIE
		return
	var j: Jugador = juego.jugador
	match fase:
		Fase.ESPERA:
			if j.en_pie() and not juego.viaje.ocupado and _lejos() < ENTRA:
				_empieza()
			elif _t <= 0.0 and _lejos() < OYE:
				_t = LLAMA
				dueno.llama()
		Fase.PELEA:
			if not dueno.en_pie():
				_gana()
			elif not j.en_pie():
				dueno.gana()
				dueno.pelea = false
				dueno.espera = true
				fase = Fase.NADIE
			elif _lejos() > SE_VA and j.global_position.distance_to(dueno.global_position) > AL_LADO:
				_lo_deja()


func _empieza() -> void:
	if fase != Fase.ESPERA:
		return
	fase = Fase.PELEA
	for b: Bot in juego.bots:
		if b != dueno and dueno.a_solas:
			b.se_aparta()
		elif b != dueno:
			b.vuelve = false      # los que caigan, que esperen a que los llame
	dueno.empieza()
	juego.barra_dueno.abre()
	Efectos.aro(juego, global_position + Vector3.UP * 0.03, ENTRA, dueno.color(), 0.8, 0.30)


## Quien juega se ha ido: vuelve a su sitio, entero
func _lo_deja() -> void:
	fase = Fase.ESPERA
	_t = LLAMA
	dueno.a_su_sitio(global_position)
	juego.barra_dueno.cierra()
	dueno.lo_deja()
	_que_vuelvan()


func _gana() -> void:
	fase = Fase.HECHO
	_t = VUELVEN
	for b: Bot in juego.bots:      # sin quien los mande, los suyos se van
		if b != dueno and b.en_pie():
			b.se_aparta()
	juego.barra_dueno.cierra()
	juego.camara.sacude(0.08, 0.5)
	Efectos.aro(juego, dueno.global_position + Vector3.UP * 0.03, 7.0, CONFETI[1], 0.9, 0.30)
	for i in CONFETI.size():
		Efectos.chispas(juego, dueno.global_position + Vector3.UP * (1.1 + 0.3 * i), Vector3.UP, CONFETI[i], 26)
	var j: Jugador = juego.jugador
	if j.progreso != null and j.progreso.tumba_dueno(isla, dueno.corto):      # solo la primera vez
		_avisa_a_la_isla(false)


## Una isla puede cambiar cuando ya no manda nadie en ella: Modorra se despierta. Lo hace su vivo.gd, si tiene `libre(ya)`; `ya`, sin que se vea el cambio
func _avisa_a_la_isla(ya: bool) -> void:
	var vivo: Node = juego.get_node_or_null("Vivo")
	if vivo != null and vivo.has_method("libre"):
		vivo.call("libre", ya)


## Lo leen las pruebas
func estado() -> Dictionary:
	var e := {"fase": Fase.keys()[fase], "x": snappedf(global_position.x, 0.01), "z": snappedf(global_position.z, 0.01)}
	if is_instance_valid(dueno):
		e.merge({"vida": roundi(dueno.vida), "de": roundi(dueno.vida_maxima), "va_por": dueno.fase, "cantados": dueno.cantados, "usadas": dueno.usadas})
	return e


func _que_vuelvan() -> void:
	for b: Bot in juego.bots:
		if b != dueno:
			b.vuelve = true
