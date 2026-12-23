class_name TecnicaChispazo
extends Tecnica
## Rayo desde la mano al enemigo de delante, que salta a otros dos. Se repite andando; el cuarto seguido es doble y aturde.

const ALCANCE := 9.5          ## metros hasta el primer blanco
const RECTO := 7.0            ## lo que recorre sin blanco
const SALTA := 5.0            ## metros de un enemigo al siguiente
const DANOS := [9.0, 6.0, 4.0]
const CADA := 0.42            ## segundos entre disparos
const ANUNCIA := 0.08         ## levanta el brazo antes de soltarlo
const ENTRE := 0.05           ## segundos entre salto y salto
const SEGUIDOS := 4           ## cada cuantos sale el fuerte
const OLVIDA := 1.1           ## con esta pausa la cuenta vuelve a empezar
const ATURDE := 1.0           ## cualquier golpe ya para 0,55 s: con menos no se notaria
const ANCHO := 0.17
const ANCHO_FUERTE := 0.36

var seguidos := 0             ## disparos encadenados; en el cuarto sale el fuerte
var ultimo_fin := Vector3.ZERO
var _t := 99.0
var _pide := false            ## un toque durante la espera vale para el siguiente
var _dado := false
var _brazo := false
var _angulo := NAN
var _blanco: Luchador
var _j: Jugador
var _hilo := -1               ## numero del rayo que sale de la mano
var _lumbre := -1             ## numero de la estrella que se enciende antes en la mano
var _saltos: Array[Dictionary] = []   ## saltos que faltan: cuando, desde quien y a quien
var _ficha: Choque.Ataque


func _init() -> void:
	super("chispazo", "Chispazo")


func puede() -> bool:
	return lista


func fuerte() -> bool:
	return seguidos == SEGUIDOS


func pulsa(quien: Luchador) -> void:
	if activa or _t < CADA:
		_pide = true
	else:
		_dispara(quien as Jugador)


func _dispara(j: Jugador) -> void:
	_j = j
	seguidos = seguidos % SEGUIDOS + 1 if _t < OLVIDA else 1
	_t = 0.0
	_pide = false
	_dado = false
	activa = true
	_brazo = true
	_hilo = -1
	_blanco = j.blanco(ALCANCE)
	_ficha = Choque.nuevo(j, "chispazo", Callable(), Choque.RAYO)
	_apunta(j)
	j.postura(true, 0.0, "apunta")
	var m := TrazosNimbo.mano(j)
	_lumbre = RayosNimbo.de(j.get_parent()).rayo(m, m + Vector3.UP * 0.02, 0.0, float(fuerte()), 0.42 if fuerte() else 0.20, ANUNCIA + 0.07)


func _apunta(j: Jugador) -> void:
	var d := _blanco.global_position - j.global_position if is_instance_valid(_blanco) else TrazosNimbo.frente(j)
	_angulo = atan2(d.x, d.z)
	j.apunta = _angulo


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	_t += dt
	var j := quien as Jugador
	var otra := j.repertorio.en_marcha()
	if activa:
		_apunta(j)
		if _t < ANUNCIA + 0.07:
			var m := TrazosNimbo.mano(j)
			RayosNimbo.de(j.get_parent()).ajusta(_lumbre, m, m + Vector3.UP * 0.02)
		if not _dado:   # con el brazo en alto ya cuenta contra golpes y otros rayos
			var de := TrazosNimbo.mano(j)
			_ficha.tramo(de, _blanco.pecho() if is_instance_valid(_blanco) else de + TrazosNimbo.frente(j) * RECTO, ANCHO)
		if not _dado and _t >= ANUNCIA:
			_dado = true
			_suelta(j)
		elif _dado and _t >= ANUNCIA + 0.12:
			activa = false
	_salta(j)
	if _hilo >= 0 and _t < ANUNCIA + RayosNimbo.DURA:
		RayosNimbo.de(j.get_parent()).ajusta(_hilo, TrazosNimbo.mano(j), ultimo_fin)
	if _pide and _t >= CADA:
		_pide = false
		if otra == null or otra == self:
			_dispara(j)
	if _brazo and (_t > CADA + 0.22 or (otra != null and otra != self)):
		_baja(otra == null or otra.id not in ["vendaval", "nube", "tormenta"])


## Deja la mirada libre y, si otra habilidad no ha puesto ya la suya, tambien la postura
func _baja(brazo: bool) -> void:
	_brazo = false
	if _j.apunta == _angulo:
		_j.apunta = NAN
	if brazo:
		_j.postura(false)


## Cambio de fruta con el brazo aun levantado: nadie va a llamar ya a `sigue`. Aqui no se puede llamar a funciones propias
func _notification(que: int) -> void:
	if que == NOTIFICATION_PREDELETE and _brazo and is_instance_valid(_j):
		_j.postura(false)
		if _j.apunta == _angulo:
			_j.apunta = NAN


func _suelta(j: Jugador) -> void:
	var a := TrazosNimbo.mano(j)
	var rayos := RayosNimbo.de(j.get_parent())
	j.camara.sacude(0.05 if fuerte() else 0.012, 0.25)
	if is_instance_valid(_blanco) and _blanco.en_pie():
		ultimo_fin = _llega(j, a, _blanco, 0, [], _ficha)
	else:
		ultimo_fin = a + TrazosNimbo.frente(j) * RECTO
		var q := Barrera.detiene(j.get_tree(), a, ultimo_fin, 0.05, j, 1.0, _ficha)
		if q != null:
			ultimo_fin = q.corta(a, ultimo_fin, 0.05).get("punto", ultimo_fin)
		_ficha.tramo(a, ultimo_fin, ANCHO)
		if not _ficha.ahora():
			ultimo_fin = _ficha.corte
	_hilo = rayos.rayo(a, ultimo_fin, ANCHO_FUERTE if fuerte() else ANCHO, float(fuerte()), 0.62 if fuerte() else 0.36, RayosNimbo.DURA * (1.35 if fuerte() else 1.0))


## El rayo llega a un enemigo, o a la barrera o el ataque que haya en medio: devuelve donde acaba y prepara el salto siguiente
func _llega(j: Jugador, a: Vector3, e: Luchador, i: int, dados: Array, ficha: Choque.Ataque) -> Vector3:
	var b := e.pecho()
	var q := Barrera.detiene(j.get_tree(), a, b, 0.05, j, 1.0, ficha)
	if q != null:
		return q.corta(a, b, 0.05).get("punto", b)
	ficha.tramo(a, b, ANCHO)
	if not ficha.ahora():
		return ficha.corte
	ficha.vivo = false
	var dano: float = DANOS[i] * (2.0 if fuerte() else 1.0)
	e.recibe(dano, b - a, 4.5 if fuerte() else 1.2)
	if fuerte():
		e.aturde(ATURDE)
		if e.en_pie():
			RayosNimbo.de(j.get_parent()).calambre(e, ATURDE)
		Efectos.chispas(j.get_parent(), b, Vector3.UP, RayosNimbo.AMARILLO, 10)
	dados.append(e)
	if i + 1 < DANOS.size():
		for otro in TrazosNimbo.cerca(j, e.global_position, SALTA):
			if otro not in dados:
				_saltos.append({"cuando": _t + ENTRE, "de": e, "a": otro, "i": i + 1, "dados": dados, "fuerte": fuerte()})
				break
	return b


func _salta(j: Jugador) -> void:
	for k in range(_saltos.size() - 1, -1, -1):
		var s := _saltos[k]
		if _t < s["cuando"]:
			continue
		_saltos.remove_at(k)
		if not is_instance_valid(s["de"]) or not is_instance_valid(s["a"]) or not (s["a"] as Luchador).en_pie():
			continue
		var a: Vector3 = (s["de"] as Luchador).pecho()
		var b := _llega(j, a, s["a"], s["i"], s["dados"], Choque.nuevo(j, "chispazo", Callable(), Choque.RAYO))
		RayosNimbo.de(j.get_parent()).rayo(a, b, (ANCHO_FUERTE if s["fuerte"] else ANCHO) * (0.9 - 0.12 * s["i"]), float(s["fuerte"]), 0.44 if s["fuerte"] else 0.28)


func muestra(padre: Node3D) -> void:
	RayosNimbo.muestra(padre)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# cuando el siguiente es el fuerte, el rayo del boton crece y se enciende
	var toca := seguidos == SEGUIDOS - 1 and _t < OLVIDA
	TrazosNimbo.rayo(lienzo, c, r * (1.12 if toca else 0.92), Color(1.0, 0.83, 0.27, col.a) if toca and not activa else col)
	return true
