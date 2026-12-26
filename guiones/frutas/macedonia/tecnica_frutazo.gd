class_name TecnicaFrutazo
extends MoldeToque
## Frutazo: lanza la fruta que lleva en la mano, y le aparece la siguiente. Salen las cinco, en otro orden cada vez, antes de repetir ninguna.

const ALCANCE := 10.0
const LEJOS := 7.0             ## adonde cae si no hay rival

var cual := 0
var mano: MacedoniaMano
var _bolsa: Array[int] = []
var _van := 0


func _init() -> void:
	super("frutazo", "Frutazo")
	en_serie = true
	sale = 0.12
	libre = 0.40
	anda = 0.6
	alcance = ALCANCE
	rapidez = 12.5
	_saca()


func _saca() -> void:
	if _bolsa.is_empty():
		_bolsa.assign([0, 1, 2, 3, 4])
		_bolsa.shuffle()
		if _bolsa[-1] == cual and _van > 0:      # que no salga dos veces seguidas la misma
			_bolsa.push_front(_bolsa.pop_back())
	cual = _bolsa.pop_back()
	_van += 1


## Para las pruebas: la siguiente es esa
func pon(cual_: int) -> void:
	cual = cual_
	if is_instance_valid(mano):
		mano.ensena(cual)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	var j := quien as Jugador
	if not is_instance_valid(mano):
		if j.transforma.get_skeleton() == null:
			return
		mano = MacedoniaMano.pon(j)
		mano.ensena(cual)
	var otra := j.repertorio.en_marcha()
	mano.fuera = j.repertorio.modo != Repertorio.Modo.FRUTA or (otra != null and otra != self) or j.oculto or not j.en_pie()


func _sale(j: Jugador) -> void:
	var de := mano.donde() if is_instance_valid(mano) else j.pecho()
	var e := j.blanco(ALCANCE)
	var a := j.global_position + hacia * LEJOS
	if e != null:
		a = e.global_position + Vector3.UP * e.alto * (0.62 if cual != MacedoniaPiezas.COCO else 0.92)
		a += Comun.llano(e.velocity) * clampf(de.distance_to(a) / rapidez, 0.2, 0.8) * 0.8
	# que no nazca al otro lado de una pared a la que esta pegado
	if Barrera.tapado(j, j.pecho(), de):
		de = j.pecho()
	MacedoniaLanzada.lanza(j, cual, de, a)
	_saca()
	if is_instance_valid(mano):
		mano.ensena(cual)


func deja() -> void:
	super()
	if is_instance_valid(mano):
		mano.queue_free()
	mano = null


func muestra(padre: Node3D) -> void:
	Comun.muestra(padre)
	MacedoniaPiezas.muestra(padre)


func cara() -> Variant:
	return cual


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	MacedoniaPiezas.dibuja(l, cual, c, r, col, MacedoniaPiezas.calado(activa))
	return true
