class_name CamaraTercera
extends Node3D
## Camara en tercera persona: sigue al jugador con suavidad, se gira arrastrando y acompana los giros al correr.

const DISTANCIA := 3.6
const ALTURA := 1.22
const CAMPO := 52.0            ## grados que abarca de arriba abajo
const CAMPO_ALTO := 66.0       ## y con la pantalla en vertical: con 52, a los lados solo se verian 12 grados
const SENSIBILIDAD := 0.0052   ## radianes por unidad de pantalla
const CABECEO_MIN := -0.16
const CABECEO_MAX := 1.05
# Con una pared detras no cabe a la espalda del jugador. Pegarse a el no vale: por dentro de un cuerpo solo se ve su contorno de tinta y la
# pantalla queda en negro. Se acerca un poco y, si no basta, entra en la casa, que desde dentro no se ve, y no dibuja lo que hay hasta la pared
const CERCA := 0.74            ## parte de su distancia que guarda siempre...
const CERCA_MAX := 2.7         ## ...sin pasar de estos metros: mas lejos, el suelo no deja quitar todo lo que hay hasta la pared
const HONDO := 1.2             ## metros que se mete como mucho mientras se va acercando: si dobla una esquina de golpe, da un salto
const HONDO_LANZADO := 8.0     ## y los que se mete ademas a toda carrera: las esquinas llegan tan deprisa que todas serian de golpe
const CERCANO := 0.08          ## desde donde se dibuja cuando no estorba nada
const SALIENTE := 0.10         ## metros que se quitan ademas de la pared: marcos, faroles y canalones
const ESPALDA := 0.60          ## y lo que se deja siempre por detras del centro del jugador
const ROZA := 0.14             ## holgura de los cuerpos: quien tenga la lente encima no se dibuja
const LANZADO_ABRE := 15.0     ## grados que se abre yendo a todo lo que se puede correr...
const LANZADO_ALEJA := 2.4     ## ...y metros que se queda atras
const SE_QUEDA := 8.0          ## con el boton Auto y a esa velocidad, lo que tira de ella quien corre (14 siempre): llega un poco despues que el
const CORREA := 5.0            ## y metros que se le puede escapar
const APRIETA := 90.0          ## lo que tira de mas de ella si se le esta saliendo por un lado
# En la pelea con un dueno, mas alta y mas atras: en vertical quien juega lo taparia, y hay que ver lo que marca en el suelo. El dedo sigue mandando: es de mas
const DUELO_SUBE := 0.24       ## radianes
const DUELO_ALEJA := 1.35      ## metros
const SE_PIERDE := 12.0        ## metros en un cuadro que no son correr: ha aparecido en otro lado
# Girar sola, con el boton Auto puesto: arranca y frena con suavidad, y nunca de golpe aunque el rival este a la espalda
const GIRA := 3.3              ## radianes por segundo, como mucho
const GIRA_ARRANCA := 13.0     ## lo que gana o pierde en un segundo
const GIRA_LLEGA := 3.8        ## cuanto mas alto, menos se demora al final

var objetivo: Node3D
var guinada := 0.0
var cabeceo := 0.20
var distancia := DISTANCIA
var lente := Camera3D.new()

var _sin_tocar := 99.0
var _foco := Vector3.ZERO
var _extra := 0.0
var aleja := 0.0            ## metros de mas, para que quepa el domo
var _aleja := 0.0
var lado := 0.0             ## metros que se aparta a la derecha, para apuntar por encima del hombro
var _lado := 0.0
var _sacude := 0.0
var _sacude_dura := 0.3
var _reloj := 0.0
var _tope := 99.0           ## metros que dejan las paredes de la villa
var _sobra := 0.0           ## metros que la lente esta metida en una pared
var _ocultos := {}          ## luchador -> piezas que no se dibujan mientras la lente esta dentro de el
var busca := NAN            ## guinada hacia la que gira sola; NAN: se queda donde la dejen
var _gira := 0.0            ## radianes por segundo que esta girando sola
var lanzado := 0.0          ## de 0 a 1, cuanto corre de mas de lo que corre cualquiera: se abre para que se note y se vea venir lo que haya delante
var suelta := false         ## con el boton Auto: puede llegar despues que el personaje, y entre carrera y carrera no vuelve a cerrarse
var _lanzado := 0.0
var duelo := 0.0            ## 1 en la pelea con un dueno (Duelo)
var mece := 0.0             ## radianes que se inclina hacia un lado: en la cubierta de un barco (Abordaje)
var _duelo := 0.0
var _rastro := PackedVector2Array()      ## por donde ha ido pasando quien corre mas que cualquiera, lo ultimo al final
var _atras := 0.0                        ## y metros que le saca a la camara por ahi


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	lente.fov = CAMPO
	lente.near = CERCANO
	lente.far = 520.0       # el monte y el horizonte del mar
	add_child(lente)
	lente.current = true


## Radianes que se ven a cada lado del centro de la pantalla
func medio_ancho() -> float:
	var v := get_viewport().get_visible_rect().size
	return atan(tan(deg_to_rad(lente.fov * 0.5)) * v.x / maxf(1.0, v.y))


func coloca() -> void:
	_rastro.clear()
	_foco = objetivo.global_position + Vector3.UP * ALTURA
	_actualiza(0.0)


func arrastra(d: Vector2) -> void:
	guinada -= d.x * SENSIBILIDAD
	_gira = 0.0
	cabeceo = clampf(cabeceo + d.y * SENSIBILIDAD, CABECEO_MIN, CABECEO_MAX)
	_sin_tocar = 0.0


func acerca(factor: float) -> void:
	distancia = clampf(distancia * factor, 2.0, 8.0)
	_sin_tocar = 0.0


## lado: componente lateral del joystick; ritmo: 0 parado, 1 trotando
func acompana(lado: float, ritmo: float, dt: float) -> void:
	_sin_tocar += dt
	if _sin_tocar > 0.6:
		guinada -= lado * ritmo * 0.95 * dt * smoothstep(0.6, 1.4, _sin_tocar)
	_extra = lerpf(_extra, clampf(ritmo - 0.4, 0.0, 1.0), 1.0 - exp(-3.0 * dt))


## Sacudida corta. fuerza en metros: 0.02 un golpe, 0.05 un remate, 0.12 una explosion cercana
func sacude(fuerza: float, dura := 0.3) -> void:
	if fuerza >= _sacude:
		_sacude = fuerza
		_sacude_dura = dura


func _process(dt: float) -> void:
	_gira_sola(dt)
	_actualiza(dt)


## Hacia `busca`, por el lado mas corto. Al dejar de buscar acaba de frenar en vez de clavarse
func _gira_sola(dt: float) -> void:
	if is_nan(busca) and _gira == 0.0:
		return
	var quiere := 0.0 if is_nan(busca) else clampf(wrapf(busca - guinada, -PI, PI) * GIRA_LLEGA, -GIRA, GIRA)
	_gira = move_toward(_gira, quiere, GIRA_ARRANCA * dt)
	guinada = wrapf(guinada + _gira * dt, -PI, PI)


func _actualiza(dt: float) -> void:
	if objetivo == null:
		return
	var esta := objetivo.get_global_transform_interpolated().origin
	if esta.distance_squared_to(objetivo.global_position) > SE_PIERDE * SE_PIERDE:      # acaba de aparecer en otro lado: la interpolada va aun por el de antes
		esta = objetivo.global_position
	var meta := esta + Vector3.UP * ALTURA
	if dt > 0.0:
		_lanzado = lerpf(_lanzado, lanzado, 1.0 - exp(-(4.0 if lanzado > _lanzado else (0.5 if suelta else 2.2)) * dt))
		var tira := 1.0 - exp(-(lerpf(14.0, SE_QUEDA, _lanzado) if suelta else 14.0) * dt)
		if _lanzado > 0.01:
			_sigue_el_rastro(meta, tira, dt)
		else:
			_rastro.clear()
			_foco.x = lerpf(_foco.x, meta.x, tira)
			_foco.z = lerpf(_foco.z, meta.z, tira)
		_foco.y = lerpf(_foco.y, meta.y, 1.0 - exp(-9.0 * dt))
	_duelo = lerpf(_duelo, duelo, 1.0 - exp(-2.4 * dt))
	var giro := Basis(Vector3.UP, guinada) * Basis(Vector3.RIGHT, -minf(maxf(cabeceo, CABECEO_MAX), cabeceo + DUELO_SUBE * _duelo))
	_aleja = lerpf(_aleja, aleja, 1.0 - exp(-7.0 * dt))
	var lejos := distancia + _extra * 0.5 + _lanzado * LANZADO_ALEJA + _aleja + _duelo * DUELO_ALEJA
	var pantalla := get_viewport().get_visible_rect().size
	if pantalla.x < pantalla.y:
		lejos = lejos * 1.25 + _aleja * 0.8   # en vertical se ve menos a los lados
	_lado = lerpf(_lado, lado, 1.0 - exp(-7.0 * dt))
	var foco := _foco + giro.x * _lado * (0.35 if pantalla.x < pantalla.y else 1.0)   # en vertical sacaria al blanco de la pantalla
	var pos := foco + giro * Vector3(0.0, 0.0, lejos)
	pos.y = maxf(pos.y, 0.22)
	var mira := foco + Vector3.UP * 0.05 - pos      # antes de que la muevan las paredes: no cambian hacia donde se apunta
	_sobra = 0.0
	if Escenario.actual:
		pos = _sin_paredes(foco, pos, dt)
	lente.global_transform = Transform3D(Basis.looking_at(mira) * Basis(Vector3.BACK, mece), pos)
	lente.fov = (CAMPO_ALTO if pantalla.x < pantalla.y else CAMPO) + _extra * 5.0 + _lanzado * LANZADO_ABRE
	_recorta()
	_reloj += dt
	_sacude *= exp(-dt * 4.0 / _sacude_dura)
	lente.h_offset = sin(_reloj * 83.0) * _sacude
	lente.v_offset = sin(_reloj * 67.0 + 1.3) * _sacude


## A toda carrera no va hacia el en linea recta: al doblar una esquina atravesaria la casa y daria un salto. Va por donde el ha pasado, que siempre hay sitio, a los
## mismos metros que se habria quedado atras
func _sigue_el_rastro(meta: Vector3, tira: float, dt: float) -> void:
	var p := Vector2(meta.x, meta.z)
	if _rastro.is_empty():
		_rastro.append(Vector2(_foco.x, _foco.z))
		_atras = 0.0
	var n := _rastro.size()
	var anda := p.distance_to(_rastro[n - 1])
	if anda > SE_PIERDE:      # ha aparecido en otro lado
		_rastro.clear()
		_foco.x = p.x
		_foco.z = p.y
		return
	# en vertical se ve muy poco a los lados: si al doblar una esquina se le va a salir de la pantalla, aprieta
	var va := Vector2(p.x - _foco.x, p.y - _foco.z)
	var de_lado := absf(va.x * cos(guinada) - va.y * sin(guinada)) / (tan(medio_ancho()) * maxf(1.0, lente.global_position.distance_to(meta)))
	var encima := (va.x * sin(guinada) + va.y * cos(guinada)) / maxf(1.0, _tope)      # y si viene hacia ella, que no la adelante
	_atras = minf((_atras + anda) * (1.0 - tira) * exp(-APRIETA * clampf(maxf(de_lado, encima) - 0.35, 0.0, 2.5) * dt), CORREA)
	if n > 1 and _rastro[n - 2].distance_to(p) < 0.10:
		_rastro[n - 1] = p
	else:
		_rastro.append(p)
	var falta := _atras
	var i := _rastro.size() - 1
	while i > 0:
		var tramo := _rastro[i].distance_to(_rastro[i - 1])
		if tramo >= falta:
			break
		falta -= tramo
		i -= 1
	var f := _rastro[0] if i == 0 else _rastro[i].move_toward(_rastro[i - 1], falta)
	_foco.x = f.x
	_foco.z = f.y
	if i > 1:
		_rastro = _rastro.slice(i - 1)


## Se acerca en cuanto estorba una pared y vuelve despacio, pero sin pasar de CERCA: lo que falte, dentro de ella
func _sin_paredes(foco: Vector3, pos: Vector3, dt: float) -> Vector3:
	var e := Escenario.actual
	var brazo := pos - foco
	var lejos := brazo.length()
	var pecho := objetivo.global_position + Vector3.UP * ALTURA if _rastro.is_empty() else _foco
	if (_rastro.is_empty() or absf(_lado) > 0.01) and e.tapa(pecho, foco, Escenario.OJO):   # al apartarse a un lado, o al ir muy deprisa, el foco se mete en la casa
		var c := e.corta(pecho, foco, Escenario.OJO)
		foco = c["punto"] + c["normal"] * (Escenario.OJO + 0.01)
	var v := e.vista(foco, foco + brazo)
	var cabe := maxf(v.y, minf(lejos * CERCA, CERCA_MAX))
	_tope = minf(lejos, lerpf(_tope, cabe, 1.0 - exp(-(lerpf(14.0, 9.0, _lanzado) if cabe < _tope else 3.5) * dt)) if dt > 0.0 else cabe)
	_tope = minf(_tope, maxf(cabe, v.x + HONDO + HONDO_LANZADO * _lanzado))
	_sobra = maxf(0.0, _tope - v.x)
	if lente.current:
		e.aplasta(e.corta(foco, foco + brazo, Escenario.OJO) if _sobra > 0.0 else {}, smoothstep(0.0, 0.5, _sobra))
	return foco + brazo * (_tope / lejos)


## Pone el plano desde el que se dibuja en la pared en la que esta metida la lente, sin cortar a nadie, y le dice a la villa por donde se mira
func _recorta() -> void:
	if not lente.current:
		return
	var m := lente.global_transform
	var alto := tan(deg_to_rad(lente.fov * 0.5))
	var ancho := tan(medio_ancho())
	var corte := CERCANO
	if _sobra > 0.0:
		corte = minf(_sobra + SALIENTE, _tope - ESPALDA)
		# ni el suelo que asoma por el borde de abajo: por ahi se veria el cielo
		var cae := m.basis.y.y * alto + m.basis.z.y
		if cae > 0.001:
			corte = minf(corte, m.origin.y / cae - 0.04)
	for u: Variant in _ocultos.keys():
		if not is_instance_valid(u):
			_ocultos.erase(u)
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var u := n as Luchador
		var pies := u.global_position - m.origin
		var a := -pies.dot(m.basis.z)
		var b := a - u.alto * m.basis.z.y
		var r := u.radio + ROZA
		var desde := minf(a, b) - r
		var hasta := maxf(a, b) + r
		var encima := false
		if n != objetivo and hasta > 0.0 and absf(pies.dot(m.basis.x)) < r + hasta * ancho:
			encima = desde < CERCANO
			if not encima:
				corte = minf(corte, desde)
		_oculta(u, encima)
	lente.near = maxf(CERCANO, corte)
	if Escenario.actual:
		Escenario.actual.mirilla = PackedVector3Array()
		if _sobra > 0.0:
			var centro := m.origin - m.basis.z * (_sobra + Escenario.OJO)
			var a_un_lado := m.basis.x * (_sobra + Escenario.OJO) * ancho
			Escenario.actual.mirilla = PackedVector3Array([centro, centro - a_un_lado, centro + a_un_lado])


## Un cuerpo visto por dentro es solo contorno: el de quien se cruce con la lente no se dibuja
func _oculta(u: Luchador, si: bool) -> void:
	if si == _ocultos.has(u):
		return
	if si:
		_ocultos[u] = u.find_children("*", "GeometryInstance3D", true, false).filter(func(g: GeometryInstance3D) -> bool: return g.layers == 1)
	for g: Variant in _ocultos[u]:
		if is_instance_valid(g):
			(g as GeometryInstance3D).layers = 0 if si else 1
	if not si:
		_ocultos.erase(u)
