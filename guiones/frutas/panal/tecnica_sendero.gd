class_name TecnicaSendero
extends Tecnica
## Sendero: mientras se mantiene pulsado corre por el aire sobre baldosas que nacen bajo sus pies. Al soltar cae en picado y golpea alrededor.

const ALTURA := 2.6            ## metros sobre el suelo a los que corre
const SUBIDA := 0.5            ## segundos que tarda en llegar
const DURACION := 6.0          ## segundos que aguanta arriba, contando la subida
const AVISO := 1.4             ## segundos antes del final en que las baldosas empiezan a parpadear
const RECARGA := 6.0

const RAPIDEZ := 7.0           ## m/s corriendo por el aire
const RAPIDEZ_MIN := 3.0       ## con el joystick apenas movido; de ahi sube hasta el trote
const PLENO := 0.5             ## desde este punto del joystick corre a tope (1 es el borde del anillo)
const ACELERA := 20.0
const FRENA := 17.0
const GIRO_BRUSCO := 1.0       ## radianes que le faltan por girar: con mas, baja al trote
const SUBE_DELANTE := 4.2      ## m/s hacia delante mientras sube, aunque no se toque el joystick
const CADENCIA := 3.4          ## ciclos de dos pasos por segundo en la escalera
const SALTO := 0.09            ## segundos del impulso antes de empezar a pisar

const CARGA := 0.10            ## se encoge un instante antes de caer
const CARGA_SUBE := 1.6        ## m/s
const CARGA_DELANTE := 3.0
const CAIDA := 9.0             ## m/s hacia abajo al empezar a caer
const CAIDA_MAS := 70.0        ## m/s2
const CAIDA_TOPE := 19.0
const SESGO := 0.62            ## metros que avanza por cada metro que baja
const CAIDA_MAXIMA := 1.5      ## si en este tiempo no hay suelo, vuelve la gravedad normal
const VUELCO := -0.42          ## inclinacion del cuerpo al caer: los pies por delante
const CLAVADO := 0.26          ## segundos sin poder moverse tras el golpe

const DANO := 24.0
const DANO_BORDE := 0.4        ## parte del dano y del empujon que queda en el borde del alcance
const PLENO_HASTA := 1.1       ## metros hasta los que hace todo el dano
const EMPUJON := 9.5
const FUERZA_MIN := 0.25       ## soltando nada mas pulsar
const ALEJA := 1.3             ## la camara se aparta para que se vea el suelo
const ALEJA_ALTO := 2.2        ## con la pantalla en vertical
const CHISPA := Color(0.95, 0.55, 0.10)       ## al golpear a alguien
const TIEMPO := Color(0.10, 0.48, 0.44)       ## arco del boton: lo que le queda arriba
const TIEMPO_FIN := Color(0.86, 0.26, 0.05)

enum Fase { NADA, SUBE, CORRE, PICA, ATERRIZA }

var sendero: Sendero

var _fase := Fase.NADA
var _t := 0.0                  ## segundos en esta fase
var _total := 0.0              ## segundos desde que se pulso
var _base := 0.0               ## altura del suelo del que salio
var _rapidez := 0.0
var _rumbo := 0.0
var _zancada := {}             ## metros por ciclo de sus animaciones, para devolverlos al acabar la escalera
var _levanta := 0.0            ## segundos que le quedan a la animacion de aterrizar


func _init() -> void:
	super("sendero", "Sendero")
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_pasa(Fase.SUBE)
	_total = 0.0
	_base = j.global_position.y
	_rapidez = j.rapidez
	_zancada = j.ciclo.duplicate()
	sendero = Sendero.new()
	sendero.jugador = j
	j.get_parent().add_child(sendero)
	_apunta(j)
	j.deja_gesto("aterriza")
	j.gesto("salto")
	j.camara.aleja = ALEJA_ALTO if Sendero.en_vertical(j) else ALEJA


func suelta(quien: Luchador) -> void:
	if _fase == Fase.SUBE or _fase == Fase.CORRE:
		_pica(quien as Jugador)


func paso() -> float:
	return 0.0 if _fase == Fase.ATERRIZA else 1.0


func mueve(quien: Luchador, v: Vector3, dt: float) -> Vector3:
	var j := quien as Jugador
	_t += dt
	_total += dt
	match _fase:
		Fase.SUBE:
			return _sube(j, dt)
		Fase.CORRE:
			return _corre(j, dt)
		Fase.PICA:
			return _cae(j)
	_lleva(j, 0.0)
	return Vector3(0.0, v.y, 0.0)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	var j := quien as Jugador
	match _fase:
		Fase.PICA:
			if j.is_on_floor() and _t > CARGA:
				_golpea(j)
			elif _t > CAIDA_MAXIMA:
				_acaba(j)
		Fase.ATERRIZA:
			if _t > CLAVADO:
				_acaba(j)
	if _levanta > 0.0:
		_levanta -= dt
		# si echa a andar o ataca, no espera a terminar de levantarse
		if not activa and (j.rapidez > 0.4 or j.repertorio.en_marcha() != null):
			_levanta = 0.0
			j.deja_gesto("aterriza")


func _pasa(f: Fase) -> void:
	_fase = f
	_t = 0.0


# ---- arriba --------------------------------------------------------------------------------------------------------

func _sube(j: Jugador, dt: float) -> Vector3:
	_acelera(j, SUBE_DELANTE, dt)
	# pasos cortos y rapidos: con menos metros por ciclo, la misma animacion da mas pisadas
	for k: String in j.ciclo:
		j.ciclo[k] = _rapidez / CADENCIA
	if _t > SALTO and not sendero.pisa:
		sendero.pisa = true
		j.deja_gesto("salto")
	# sube a saltos: despacio con un pie apoyado y deprisa entre pisada y pisada, y llega arriba con suavidad
	var falta := maxf(0.0, _base + ALTURA - j.global_position.y)
	var sube := ALTURA / SUBIDA * (0.62 if sendero.apoyado() else 1.28)
	sube = minf(sube, sqrt(80.0 * falta) + 0.5)
	if falta < 0.01:
		_arriba(j)
	_apunta(j)
	return _rumbo_de(j) * _rapidez + j.empuje + Vector3.UP * minf(sube, falta / dt)


func _arriba(j: Jugador) -> void:
	_pasa(Fase.CORRE)
	j.ciclo = _zancada


func _corre(j: Jugador, dt: float) -> Vector3:
	_acelera(j, 0.0, dt)
	var queda := DURACION - _total
	sendero.aviso = 1.0 - maxf(0.0, queda) / AVISO if queda < AVISO else -1.0
	sendero.quieto = _dedo(j) == Vector2.ZERO
	sendero.parada = j.global_position + _rumbo_de(j) * (_rapidez * _rapidez / (2.0 * FRENA) + 0.05)
	_apunta(j)
	if queda <= 0.0:
		_pica(j)
	return _rumbo_de(j) * _rapidez + j.empuje + Vector3.UP * clampf((_base + ALTURA - j.global_position.y) / dt, -4.0, 4.0)


func _dedo(j: Jugador) -> Vector2:
	return j.entrada.vector if j.entrada else Vector2.ZERO


func _rumbo_de(j: Jugador) -> Vector3:
	return Vector3(sin(j.rumbo), 0.0, cos(j.rumbo))


## Rapidez que pide el joystick, sin bajar de `minima`. Entre el trote y la carrera no se queda nunca: ahi las dos animaciones pisan a destiempo
func _acelera(j: Jugador, minima: float, dt: float) -> void:
	var v := _dedo(j)
	var meta := 0.0
	if v != Vector2.ZERO:
		var falta := wrapf(atan2(v.x, v.y) + j.camara.guinada - j.rumbo, -PI, PI)
		if v.length() < PLENO:
			meta = remap(v.length(), EntradaTactil.MUERTA, PLENO, RAPIDEZ_MIN, Jugador.TROTA)
		else:
			meta = RAPIDEZ if absf(falta) < GIRO_BRUSCO else Jugador.TROTA
	meta = maxf(meta, minima)
	_lleva(j, move_toward(_rapidez, meta, (ACELERA if meta > _rapidez else FRENA) * dt))


## La mezcla de animaciones y la inclinacion del jugador dependen de su rapidez
func _lleva(j: Jugador, r: float) -> void:
	_rapidez = r
	j.rapidez = r


# ---- picado --------------------------------------------------------------------------------------------------------

## Metros que avanza hasta tocar el suelo si suelta a esa altura
static func alcance(altura: float) -> float:
	return CARGA * CARGA_DELANTE + SESGO * (altura + CARGA * CARGA_SUBE)


func _apunta(j: Jugador) -> void:
	var p := j.global_position + _rumbo_de(j) * alcance(j.global_position.y - _base)
	sendero.destino = Vector3(p.x, _base, p.z)


func _pica(j: Jugador) -> void:
	_pasa(Fase.PICA)
	_apunta(j)
	_rumbo = j.rumbo
	j.ciclo = _zancada
	sendero.fuerza = clampf((j.global_position.y - _base) / ALTURA, FUERZA_MIN, 1.0)
	sendero.pica()
	j.deja_gesto("salto")
	j.en_aire(true)


func _cae(j: Jugador) -> Vector3:
	j.rumbo = _rumbo
	_lleva(j, 0.0)
	var frente := _rumbo_de(j)
	if _t <= CARGA:
		j.vuelco = lerpf(j.vuelco, -VUELCO * 0.6, 0.3)
		return frente * CARGA_DELANTE + Vector3.UP * CARGA_SUBE
	j.vuelco = lerpf(j.vuelco, VUELCO, 0.4)
	var baja := minf(CAIDA + CAIDA_MAS * (_t - CARGA), CAIDA_TOPE)
	return frente * baja * SESGO + Vector3.DOWN * baja


func _golpea(j: Jugador) -> void:
	_pasa(Fase.ATERRIZA)
	recarga = RECARGA
	_levanta = 1.2
	j.vuelco = 0.0
	j.en_aire(false)
	j.gesto("aterriza")
	j.camara.aleja = 0.0
	var centro := j.global_position
	sendero.golpea(centro)
	for n in j.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == j or e.bando == j.bando or not e.en_pie():
			continue
		var d := e.global_position - centro
		if absf(d.y) > e.alto:
			continue
		d.y = 0.0
		var lejos := d.length()
		if lejos >= Sendero.RADIO:
			continue
		var fuera := d / lejos if lejos > 0.05 else _rumbo_de(j)
		# una barrera ajena entre los dos se lleva el golpe
		if Barrera.detiene(j.get_tree(), centro + Vector3.UP * 0.5, e.pecho(), 0.0, j) != null:
			continue
		var parte := lerpf(1.0, DANO_BORDE, clampf(inverse_lerp(PLENO_HASTA, Sendero.RADIO, lejos), 0.0, 1.0)) * sendero.fuerza
		e.recibe(DANO * parte, fuera, EMPUJON * parte)
		sendero.salpica(e.pecho() - fuera * 0.3, fuera, CHISPA, 10)


func _acaba(j: Jugador) -> void:
	_pasa(Fase.NADA)
	activa = false
	recarga = maxf(recarga, RECARGA - CLAVADO)
	j.vuelco = 0.0
	j.en_aire(false)
	j.camara.aleja = 0.0
	sendero.acaba()
	sendero = null


# ---- interfaz ------------------------------------------------------------------------------------------------------

func muestra(padre: Node3D) -> void:
	var s := Sendero.new()
	padre.add_child(s)
	s.ensena()


## Tres baldosas en escalera y una flecha que cae desde la ultima
func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	for i in 3:
		var p := c + Vector2(r * (-0.66 + 0.47 * i), r * (0.66 - 0.60 * i))
		var losa := PackedVector2Array()
		for k in 6:
			losa.append(p + Vector2.from_angle(TAU * k / 6.0) * Vector2(r * 0.42, r * 0.27))
		lienzo.draw_colored_polygon(losa, col)
	var x := c.x + r * 0.74
	lienzo.draw_rect(Rect2(x - r * 0.10, c.y - r * 0.22, r * 0.20, r * 0.62), col)
	lienzo.draw_colored_polygon(PackedVector2Array([Vector2(x - r * 0.34, c.y + r * 0.32), Vector2(x + r * 0.34, c.y + r * 0.32), Vector2(x, c.y + r * 0.88)]), col)
	# lo que le queda arriba
	if _fase == Fase.SUBE or _fase == Fase.CORRE:
		var queda := maxf(0.0, DURACION - _total)
		lienzo.draw_arc(c, r * 1.41, -PI / 2.0, -PI / 2.0 + TAU * queda / DURACION, 40, TIEMPO if queda > AVISO else TIEMPO_FIN, 6.0, true)
	return true
