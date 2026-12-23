class_name TecnicaPuntada
extends Tecnica
## Puntada: estocadas con una aguja de coser de 1,8 m, hasta tres seguidas: por abajo, por encima del hombro y a fondo. Cada una deja puntadas
## rojas en el aire, y al que acierta le va cosiendo una cruz en el pecho.

## animacion del cuerpo (el brazo lo lleva HilvanBrazo); segundo del golpe, del que ya encadena y en que acaba; dano; empuje; sacudida
const PASOS := [["tajo1", 0.18, 0.31, 0.42, 6.0, 1.4, 0.014], ["tajo2", 0.18, 0.31, 0.44, 6.0, 1.4, 0.014], ["golpe2", 0.29, 9.0, 0.64, 9.0, 6.5, 0.04]]
const ALCANCE := 2.5           ## metros, hasta el borde del rival
const GRUESO := 0.42           ## lo que perdona a los lados
const BUSCA := 3.6             ## se vuelve hacia el rival mas cercano que haya a esta distancia
const PINCHA := 0.06           ## segundos que tarda el brazo en estirarse
const SALE := 0.14             ## segundos antes del golpe en que ya cuenta como ataque
const GUARDA := 0.95           ## segundos sin tocar hasta que la aguja desaparece; mientras, la lleva en guardia
const ENCADENA := 0.5          ## tras una estocada, lo que espera al siguiente toque antes de volver a la primera
const AVANZA := Vector2(0.18, 1.0)   ## metros que se echa encima: sin nadie, y como mucho
const CERCA := 1.85            ## no se arrima mas que esto
const PASO := 0.3

var mano: HilvanEnMano
var _paso := -1
var _t := 0.0
var _dado := false
var _otros := 0
var _pausa := 0.0
var _sin_tocar := 99.0
var _ficha: Choque.Ataque
var _salia := Vector3.ZERO     ## donde estaba la punta al empezar a estirarse


func _init() -> void:
	super("puntada", "Puntada")


func puede() -> bool:
	return lista   # un toque durante una estocada encadena la siguiente


func pulsa(quien: Luchador) -> void:
	_sin_tocar = 0.0
	if activa:
		_otros = mini(_otros + 1, maxi(1, PASOS.size() - 1 - _paso))
	else:
		_empieza(quien as Jugador, _paso + 1 if _pausa > 0.0 else 0)


func _empieza(j: Jugador, i: int) -> void:
	_paso = i % PASOS.size()
	_t = 0.0
	_dado = false
	_salia = Vector3.ZERO
	activa = true
	if not is_instance_valid(mano) or not mano.puesta():
		mano = HilvanEnMano.saca(j)
	_ficha = Choque.nuevo(j, "puntada", _anula.bind(j), Choque.GOLPE)
	_encara(j)
	j.gesto(PASOS[_paso][0])


## Hacia el rival cercano; si no hay, hacia donde diga el joystick
func _encara(j: Jugador) -> void:
	j.encara(BUSCA)
	var e := _cerca(j)
	var v := j.entrada.vector if j.entrada else Vector2.ZERO
	if e == null and v.length() > 0.0:
		var d := Vector3(v.x, 0.0, v.y).rotated(Vector3.UP, j.camara.guinada)
		j._encarar = atan2(d.x, d.z)
	var falta := AVANZA.x
	var hacia := Vector3(sin(j._encarar), 0.0, cos(j._encarar))
	if e != null:
		falta = clampf(HilvanPiezas.llano(e.global_position - j.global_position).dot(e.global_position - j.global_position) - CERCA, 0.0, AVANZA.y)
	j.empuje += hacia * sqrt(2.0 * 16.0 * falta)


func _cerca(j: Jugador) -> Luchador:
	var mejor: Luchador = null
	var hasta := BUSCA
	for e in HilvanPiezas.rivales(j, j.global_position, BUSCA):
		var d := e.global_position.distance_to(j.global_position)
		if d < hasta:
			hasta = d
			mejor = e
	return mejor


## Otro ataque se lo ha llevado: la estocada no llega
func _anula(punto: Vector3, _por: Choque.Ataque, j: Jugador) -> void:
	_dado = true
	Choque.recula(j, punto)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	_pausa = maxf(0.0, _pausa - dt)
	_sin_tocar += dt
	var j := quien as Jugador
	if is_instance_valid(mano):
		if not activa and (_sin_tocar > GUARDA or j.repertorio.en_marcha() != null):
			mano.guarda()
			mano = null
		else:
			mano.renueva()
	if not activa:
		_en_guardia(j)
		return
	_t += dt
	var p: Array = PASOS[_paso]
	_mueve_brazo(j, p)
	if not _dado and _t >= p[1] - SALE:
		_ficha.arco(j.global_position, j.global_basis.z, ALCANCE + 0.2, 0.75)
	if not _dado and _t >= p[1]:
		_dado = true
		if _ficha.ahora():
			_ficha.vivo = false
			_pega(j, p)
	if _otros > 0 and _t >= p[2]:
		_otros -= 1
		j.deja_gesto(p[0])
		_empieza(j, _paso + 1)
	elif _t >= p[3]:
		activa = false
		_otros = 0
		j.deja_gesto(p[0])
		_pausa = ENCADENA if _paso < PASOS.size() - 1 else 0.0


func _brazo(j: Jugador) -> HilvanBrazo:
	if not is_instance_valid(mano) or not mano.puesta():
		return null
	if not is_instance_valid(mano.brazo) or mano.brazo.is_queued_for_deletion():
		mano.brazo = HilvanBrazo.pon(j)
	mano.brazo.meta = 1.0
	return mano.brazo


## Entre estocadas la lleva por delante, con la punta un poco alta: con el brazo caido se clavaria en el suelo
func _en_guardia(j: Jugador) -> void:
	var b := _brazo(j)
	if b != null:
		b.atras = move_toward(b.atras, 0.72, 0.06)
		b.alza = move_toward(b.alza, 0.0, 0.08)
		b.echa = 0.0
		b.mira = j.global_position + j.global_basis.z * 3.4 + Vector3.UP * 2.3


func _mueve_brazo(j: Jugador, p: Array) -> void:
	var b := _brazo(j)
	if b == null:
		return
	b.echa = 0.38 if _paso == 2 else 0.18
	b.alza = move_toward(b.alza, 1.0 if _paso == 1 else 0.0, 0.2)
	var e := _cerca(j)
	b.mira = e.pecho() if e != null else j.global_position + j.global_basis.z * 4.0 + Vector3.UP * 1.25
	b.mira.y += float([0.18, -0.12, 0.0][_paso])   # la de abajo sale hacia arriba, y al reves
	var golpe: float = p[1]
	if _t < golpe - PINCHA:
		b.atras = move_toward(b.atras, 1.0, 0.16)
	else:
		if _salia == Vector3.ZERO:
			_salia = mano.en(HilvanPiezas.PUNTA)
		b.atras = 1.0 - smoothstep(golpe - PINCHA, golpe, _t) if _t < golpe + 0.09 else smoothstep(golpe + 0.09, golpe + 0.26, _t) * 0.7


func _pega(j: Jugador, p: Array) -> void:
	var frente := j.global_basis.z
	var arbol := j.get_tree()
	var mundo: Node3D = j.get_parent()
	var ultimo := _paso == PASOS.size() - 1
	var dio := false
	var tope := ALCANCE
	for e in HilvanPiezas.rivales(j, j.global_position, ALCANCE + 0.6):
		var d := e.global_position - j.global_position
		d.y = 0.0
		var largo := d.dot(frente)
		if largo < -0.1 or largo > ALCANCE + e.radio or absf(d.dot(frente.cross(Vector3.UP))) > GRUESO + e.radio or absf(e.global_position.y - j.global_position.y) > 1.7:
			continue
		if Barrera.detiene(arbol, j.pecho(), e.pecho(), 0.0, j, 1.0, _ficha) != null:
			tope = minf(tope, largo * 0.6)
			continue
		dio = true
		var hacia := HilvanPiezas.llano(d, frente)
		_cose(mundo, e, hacia)
		e.recibe(p[4], hacia, p[5])
		Efectos.chispas(mundo, e.pecho() - hacia * e.radio, -hacia, HilvanPiezas.ROJO, 10 if ultimo else 6)
	if not dio and tope == ALCANCE:
		Barrera.detiene(arbol, j.pecho(), j.pecho() + frente * ALCANCE, 0.1, j, 1.0, _ficha)
	_rastro(j, frente, tope, dio)
	j.camara.sacude(p[6] if dio else p[6] * 0.4, 0.25 if ultimo else 0.18)


## Por donde ha pasado la aguja: tres puntadas que siguen de la punta en adelante (encima de ella la tapaban). Si ha dado a alguien, le salen
## por la espalda; si la ha parado una barrera, no hay
func _rastro(j: Jugador, frente: Vector3, tope: float, dio: bool) -> void:
	if tope < ALCANCE and not dio:
		return
	var o := j.pecho() + frente * 0.5
	var va := frente
	if is_instance_valid(mano) and is_instance_valid(mano.brazo):
		o = mano.en(0.0)
		va = (mano.brazo.mira - o).normalized() if mano.brazo.mira.distance_to(o) > 0.3 else frente
	HilvanPuntadas.de(j.get_parent()).hilera(o + va * HilvanPiezas.PUNTA, o + va * (HilvanPiezas.PUNTA + 1.35), 3, 0.02, 0.34)


## La cruz que le va quedando en el pecho: un aspa y, con la tercera, el travesano. Sale cuando la aguja ya se retira
func _cose(mundo: Node3D, e: Luchador, hacia: Vector3) -> void:
	var lado := hacia.cross(Vector3.UP).normalized()
	var c := e.pecho() - hacia * (e.radio + 0.05) - Vector3.UP * 0.08
	var u := Vector3.UP * 0.24
	var puntadas := HilvanPuntadas.de(mundo)
	match _paso:
		0:
			puntadas.pon(c - lado * 0.24 - u, c + lado * 0.24 + u, 0.09, 1.2, 0.9, e)
		1:
			puntadas.pon(c + lado * 0.24 - u, c - lado * 0.24 + u, 0.09, 1.0, 0.9, e)
		_:
			puntadas.pon(c - lado * 0.44, c + lado * 0.44, 0.05, 0.7, 1.15, e)


func deja() -> void:
	if is_instance_valid(mano):
		mano.guarda()
	mano = null


func paso() -> float:
	return PASO


func muestra(padre: Node3D) -> void:
	padre.add_child(HilvanPiezas.pieza(HilvanPiezas.aguja()))
	HilvanPuntadas.muestra(padre)
	HilvanHilo.muestra(padre)
	HilvanSuelo.muestra(padre)


## Una aguja en diagonal y tres puntadas que salen de su ojo
func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var d := Vector2(1.0, -1.0).normalized()
	var n := d.orthogonal()
	var g := maxf(3.0, r * 0.13)
	lienzo.draw_colored_polygon(PackedVector2Array([c + d * r * 1.12, c - d * r * 0.42 + n * r * 0.13, c - d * r * 0.42 - n * r * 0.13]), col)
	var ojo := PackedVector2Array()
	for k in 19:
		var a := TAU * k / 18.0
		ojo.append(c - d * r * 0.66 + d * cos(a) * r * 0.29 + n * sin(a) * r * 0.16)
	lienzo.draw_polyline(ojo, col, g, true)
	for i in 3:
		var o := c + n * r * 0.52 + d * r * (-0.62 + 0.52 * i)
		lienzo.draw_line(o - d * r * 0.15, o + d * r * 0.15, col, g * 1.25, true)
	return true
