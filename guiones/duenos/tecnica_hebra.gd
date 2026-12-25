class_name TecnicaHebra
extends Tecnica
## Lo suyo de la sastra: el hilo largo (Hebra). Lo tira y se queda recogiendolo; desde la segunda fase lo lleva en la mano y anda, para que las tijeras no queden en medio.
## Si la aturden, se le cae.

const RECARGA := 7.5
const ANDA := 2.2              ## m/s, con el hilo en la mano
const PISTA := 9.5             ## metros al centro de los que no pasa andando

var hebra: Hebra

var _de: Sastra


func _init() -> void:
	super("hebra", "Hilo largo")
	rama = Autoria.FRUTA
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	_de = quien as Sastra
	if _de.presa == null:
		return
	activa = true
	hebra = Hebra.tira(_de, _de.presa, _de.fase)
	hebra.corta.connect(_termina)
	hebra.corta.connect(_de.latigazo)      # aunque la aturdan mientras le vuelve el cabo
	hebra.acaba.connect(func(cosido: bool) -> void:
		if cosido:
			_de.cosidos += 1
			_de.dice("Le queda estrecho.", 1.3)
		_termina())
	_de.gesto("lanza")


func suelta(quien: Luchador) -> void:
	if activa and not (quien as Jugador).puede_actuar():
		deja()


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	if not is_instance_valid(hebra):
		_termina()
	elif hebra.fase == Hebra.Fase.SUJETA:
		_de.recoge_hilo(true)
		var d := hebra.a.global_position - _de.global_position
		_de.apunta = atan2(d.x, d.z)


func _termina() -> void:
	if activa:
		recarga = RECARGA
	activa = false
	hebra = null
	if is_instance_valid(_de):
		_de.apunta = NAN
		_de.recoge_hilo(false)


func deja() -> void:
	if is_instance_valid(hebra):
		var h := hebra
		_termina()
		h.suelta()
	else:
		_termina()


func paso() -> float:
	return 0.0


## Con el hilo clavado en el suelo, quieta. En la mano, de lado: hacia donde las tijeras que tenga mas cerca el hilo le queden mas lejos
func mueve(_quien: Luchador, v: Vector3, _dt: float) -> Vector3:
	var quieta := Vector3(0.0, v.y, 0.0)
	if not is_instance_valid(hebra) or hebra.fase != Hebra.Fase.SUJETA or not hebra.en_mano:
		return quieta
	var o := _de.global_position
	var hacia := HilvanPiezas.llano(hebra.a.global_position - o)
	var lado := hacia.cross(Vector3.UP)
	var cerca := INF
	var va := 1.0
	for s in hebra.tijeras:
		var x := (s - o).dot(lado)
		if absf(x) < cerca:
			cerca = absf(x)
			va = -signf(x)
	var meta := o + lado * va * 0.6
	if _de.pista.is_finite() and Vector2(meta.x - _de.pista.x, meta.z - _de.pista.z).length() > PISTA:
		return quieta
	return quieta + lado * va * ANDA


func icono(l: CanvasItem, p: Vector2, r: float, col: Color) -> bool:
	return TecnicaEnhebra.new().icono(l, p, r, col)
