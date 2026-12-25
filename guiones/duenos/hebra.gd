class_name Hebra
extends Node3D
## El hilo largo de la sastra: va de la cintura de su presa a una aguja clavada en el suelo o, desde la segunda fase, a su propia mano. No deja alejarse y se va
## acortando; cuando se acaba, ella lo recoge de un tiron y da la puntada. Se corta con sus propias tijeras, clavadas alli al lado: hay que dar la vuelta hasta que el
## hilo pase por ellas. Entonces el cabo suelto le vuelve como un latigo y la deja vendida.

signal corta                   ## lo ha cortado con unas tijeras y el latigazo ya le ha llegado a ella
signal acaba(cosido: bool)     ## se ha acabado sin cortarlo: con la puntada, o porque se ha soltado

enum Fase { VUELA, SUJETA, RECOGE, CORTADA, CAE }

const RAPIDEZ := 20.0          ## m/s de la aguja
const ALCANCE := 15.0          ## metros
const TOCA := 0.45             ## a los que da
const PASADA := 2.2            ## y a los que se clava, delante de el: detras no la veria, ni a las tijeras
const SESGO := 0.35            ## radianes que se tuerce
const LARGO: Array[Vector2] = [Vector2(6.5, 1.7), Vector2(7.6, 2.4), Vector2(7.2, 2.2)]      ## metros de hilo al empezar y al acabar, en cada fase
const DURA: Array[float] = [5.6, 5.4, 4.6]
const TIJERAS: Array[int] = [2, 2, 1]
const APARTE := 2.3            ## metros de la aguja a las tijeras
const A_LOS_LADOS := 1.85      ## y radianes, desde donde esta el
const APARTE_MANO := 2.1       ## o de la linea que los une, si lleva el hilo en la mano
const CORTE := 0.36            ## a los que tiene que pasar el hilo
const TRAS := 0.45             ## segundos hasta que se puede cortar: que se vea antes lo que es
const ROMPE := 3.5             ## metros de mas con los que se parte: ha cambiado de sitio de golpe
const TIRON := 5.0
const CADA := 0.42
const RECOGE := 0.26
const DANO := 16.0
const EMPUJE := 3.0
const LATIGO := 0.24           ## lo que tarda el cabo suelto en llegarle a ella
const CAE := 0.40
const TALLA := 0.44            ## las tijeras, respecto a las que suelta la fruta
const TORNILLO := 1.15         ## metros a los que queda el tornillo: clavadas de punta, con las anillas arriba
const CAEN := 0.16             ## segundos que tardan en caer
const ABIERTAS := 0.30         ## radianes a cada lado
const LAZO := 0.33

static var tendidas: Array[Hebra] = []

var de: Sastra
var a: Luchador
var numero := 0                ## la fase en que se tiro
var en_mano := false
var clavo := Vector3.INF
var fase := Fase.VUELA
var tijeras: Array[Vector3] = []

var _t := 0.0
var _punta := Vector3.ZERO
var _dir := Vector3.BACK
var _ido := 0.0
var _largo := 6.5
var _tensa := 0.0
var _ultimo := 9.0
var _desde := Vector3.ZERO
var _por := Vector3.ZERO       ## las tijeras que lo han cortado
var _avisa := 0.0
var _elegida := -1             ## por que tijeras va a cortarlo quien pregunta (`salida`)
var _ondea := 0.0
var _c_a := Vector3.ZERO
var _esq_a: Skeleton3D
var _esq_de: Skeleton3D
var _hilo: HilvanHilo
var _lazo: HilvanHilo
var _corro: HilvanHilo
var _aguja: MeshInstance3D
var _pares: Array[Node3D] = []
var _marcas: Array[HilvanSuelo] = []


static func tira(de_: Sastra, a_: Luchador, numero_: int) -> Hebra:
	var h := Hebra.new()
	h.de = de_
	h.a = a_
	h.numero = clampi(numero_, 0, 2)
	h.en_mano = h.numero > 0
	de_.get_parent().add_child(h)
	return h


func _enter_tree() -> void:
	tendidas.append(self)


func _exit_tree() -> void:
	tendidas.erase(self)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	process_physics_priority = 20      # despues de los personajes: tiene la ultima palabra sobre donde queda su presa
	_esq_a = HilvanPiezas.esqueleto(a)
	_esq_de = HilvanPiezas.esqueleto(de)
	_c_a = a.global_position + Vector3.UP
	_punta = de.global_position + Vector3.UP * 1.35
	_dir = (a.pecho() - _punta).normalized()
	_largo = LARGO[numero].x
	_hilo = HilvanHilo.nuevo(self, 0.056)
	_lazo = HilvanHilo.nuevo(self, 0.044)
	_corro = HilvanHilo.nuevo(self, 0.040)
	_aguja = HilvanPiezas.pieza(HilvanPiezas.aguja(), 0.0040)
	add_child(_aguja)


# ---------------------------------------------------------------- lo que preguntan otros

## La que tiene sujeto a ese, o null
static func sujeta(e: Luchador) -> Hebra:
	for h in tendidas:
		if h.a == e and h.fase == Fase.SUJETA:
			return h
	return null


## Donde tiene que ponerse para que el hilo pase por unas tijeras: detras de ellas, visto desde el otro cabo. Las que mas cerca le pillen, y siempre las mismas mientras
## no haya otras bastante mejores: si no, con dos a la misma distancia no se decide. INF: a ningun sitio
func salida() -> Vector3:
	var o := cabo()
	var mejor := Vector3.INF
	var cuanto := INF
	var cual := -1
	for i in tijeras.size():
		var s := tijeras[i]
		var d := HilvanPiezas.llano(s - o)
		var hay := Vector2(s.x - o.x, s.z - o.z).length()
		var p := s + d * minf(0.9, maxf(0.42, _largo - hay - 0.05))
		var lejos := p.distance_to(a.global_position) - (1.5 if i == _elegida else 0.0)
		if lejos < cuanto:
			cuanto = lejos
			mejor = p
			cual = i
	_elegida = cual
	return mejor


## El otro cabo, en el suelo
func cabo() -> Vector3:
	return de.global_position if en_mano and is_instance_valid(de) else clavo


func queda() -> float:
	return clampf(1.0 - _t / DURA[numero], 0.0, 1.0)


# ---------------------------------------------------------------- cada paso

func _physics_process(dt: float) -> void:
	if not is_instance_valid(de) or not is_instance_valid(a):
		queue_free()
		return
	_t += dt * de.tempo
	_ultimo += dt
	match fase:
		Fase.VUELA:
			_vuela(dt * de.tempo)
		Fase.SUJETA:
			_sujeta(dt)
		Fase.RECOGE:
			_recoge()
		Fase.CORTADA:
			if _t >= LATIGO:
				corta.emit()
				_pasa_a(Fase.CAE)
		Fase.CAE:
			if _t >= CAE:
				queue_free()


func _pasa_a(f: Fase) -> void:
	fase = f
	_t = 0.0


## Se suelta sin mas: no ha dado, la han aturdido, se ha ido, o se acaba la pelea
func suelta() -> void:
	if fase != Fase.CAE and fase != Fase.CORTADA:
		_pasa_a(Fase.CAE)
		acaba.emit(false)


func _vuela(dt: float) -> void:
	if not de.en_pie() or not a.en_pie():
		suelta()
		return
	var quiere := (a.pecho() - _punta).normalized()
	var falta := _dir.angle_to(quiere)
	if falta > 0.001 and falta < 0.8:      # corrige algo: hay que apartarse de verdad, y a tiempo
		_dir = _dir.slerp(quiere, minf(1.0, 1.4 * dt / falta)).normalized()
	var antes := _punta
	_punta += _dir * RAPIDEZ * dt
	_ido += RAPIDEZ * dt
	var pie := a.global_position
	var c := Geometry3D.get_closest_points_between_segments(antes, _punta, pie + Vector3.UP * 0.2, pie + Vector3.UP * (a.alto - 0.1))
	if c[0].distance_to(c[1]) < TOCA and not a.intocable and not Barrera.tapado(de, antes, _punta):
		_atrapa()
	elif _ido > ALCANCE or Barrera.tapado(de, antes, _punta) or not HilvanPiezas.pared(de, antes, _punta).is_empty():
		suelta()


## Le ha dado: se clava un poco mas alla, y las tijeras caen a los lados
func _atrapa() -> void:
	_pasa_a(Fase.SUJETA)
	var va := HilvanPiezas.llano(_dir)
	var p := a.global_position
	var lado := va.cross(Vector3.UP)
	if en_mano:
		var medio := p.lerp(de.global_position, 0.5)
		for k in TIJERAS[numero]:
			var s := 1.0 if k == 0 else -1.0
			if TIJERAS[numero] == 1 and randf() < 0.5:
				s = -1.0
			tijeras.append(_en_el_suelo(medio + lado * s * APARTE_MANO))
	else:
		clavo = _en_el_suelo(p - va.rotated(Vector3.UP, SESGO * (1.0 if randf() < 0.5 else -1.0)) * PASADA)
		var hacia := HilvanPiezas.llano(p - clavo)
		for k in TIJERAS[numero]:
			tijeras.append(_en_el_suelo(clavo + hacia.rotated(Vector3.UP, A_LOS_LADOS if k == 0 else -A_LOS_LADOS) * APARTE))
	for s in tijeras:
		_planta(s)
	Autoria.pon(de, Autoria.FRUTA, "hebra")
	a.recibe(1.0, va, 0.0)
	Autoria.quita()
	Efectos.chispas(get_parent(), a.pecho(), va, HilvanPiezas.ROJO, 14)
	if a.marcador != null and a is Jugador and not a is Bot:
		a.marcador.texto(p + Vector3.UP * (a.alto + 0.5), "¡Cosido!", HilvanPiezas.ROJO)
	_sacude(0.03)


## El hueco libre mas cerca, sin salirse de lo que se pisa
func _en_el_suelo(p: Vector3) -> Vector3:
	var e := Escenario.actual
	var q := e.sitio_libre(Vector3(p.x, 0.0, p.z), 0.55) if is_instance_valid(e) else Vector3(p.x, 0.0, p.z)
	return q


func _planta(donde: Vector3) -> void:
	var par := Node3D.new()
	add_child(par)
	par.global_position = donde + Vector3.UP * TORNILLO
	for grande: bool in [true, false]:
		var m := HilvanPiezas.pieza(HilvanPiezas.media_tijera(grande), 0.0036)
		m.rotation.z = PI + ABIERTAS * (-1.0 if grande else 1.0)
		par.add_child(m)
	par.scale = Vector3.ONE * 0.01
	_pares.append(par)
	var marca := HilvanSuelo.redondel(0.62, false, 0.30)
	add_child(marca)
	marca.global_position = donde + Vector3.UP * 0.018
	_marcas.append(marca)


func _sujeta(dt: float) -> void:
	if not de.en_pie() or not a.en_pie():
		suelta()
		return
	var u := clampf(_t / DURA[numero], 0.0, 1.0)
	_largo = lerpf(LARGO[numero].x, LARGO[numero].y, u)
	var o := cabo()
	var d := a.global_position - o
	d.y = 0.0
	var lejos := d.length()
	_tensa = maxf(smoothstep(_largo * 0.72, _largo, lejos), move_toward(_tensa, 0.0, dt * 3.0))
	if lejos > _largo + ROMPE:
		suelta()
		return
	if lejos > _largo and not a.intocable and not a.preso and a.aplomo > 0.0:
		var n := d / lejos
		_lleva(a.global_position - n * (lejos - _largo))
		if _ultimo > CADA:
			_ultimo = 0.0
			(a as Jugador).empuje = -n * TIRON * minf(1.0, a.aplomo)
			Efectos.chispas(get_parent(), _c_a, -n, HilvanPiezas.ROJO, 4)
	if _t > TRAS:
		for s in tijeras:
			if pasa_por(s, o, a.global_position):
				_cortala(s)
				return
	if u >= 1.0:
		_desde = a.global_position
		_pasa_a(Fase.RECOGE)


## El hilo, visto desde arriba, pasa por esas tijeras
static func pasa_por(s: Vector3, o: Vector3, p: Vector3) -> bool:
	var v := Vector2(p.x - o.x, p.z - o.z)
	var w := Vector2(s.x - o.x, s.z - o.z)
	var largo := v.length()
	if largo < 0.3:
		return false
	var t := w.dot(v) / largo
	return t > 0.25 and t < largo - 0.10 and absf(w.cross(v)) / largo < CORTE


## Un paso corto hacia el otro cabo, sin meterse en una pared ni en la barrera de otro
func _lleva(meta: Vector3) -> void:
	var medio := Vector3.UP * 0.6
	var va := meta - a.global_position
	var p := HilvanPiezas.pared(a, a.global_position + medio, meta + medio + va.normalized() * 0.45)
	if not p.is_empty():
		return
	for n in get_tree().get_nodes_in_group(Barrera.GRUPO):
		var q := n as Barrera
		if q.duenno != a and q.bloquea() and not q.expulsa(meta, a.radio).is_equal_approx(meta):
			return
	a.global_position = meta


func _cortala(s: Vector3) -> void:
	_por = s
	_pasa_a(Fase.CORTADA)
	var p := s + Vector3.UP * 1.0
	Sonido.toca("hilvan_corta", p)
	Efectos.chispas(get_parent(), p, Vector3.UP, HilvanPiezas.FILO, 22)
	Efectos.aro(get_parent(), s + Vector3.UP * 0.03, 1.5, HilvanPiezas.FILO, 0.4)
	HilvanPuntadas.de(get_parent()).hilera(p, _c_a, clampi(roundi(p.distance_to(_c_a) / 0.45), 2, 7), 0.0, 0.12)
	_sacude(0.05)


## Se acabo el hilo: lo trae de un tiron y lo cose
func _recoge() -> void:
	if not de.en_pie() or not a.en_pie():
		suelta()
		return
	var u := clampf(_t / RECOGE, 0.0, 1.0)
	var o := cabo()
	var hacia := HilvanPiezas.llano(a.global_position - o)
	if not a.intocable and not a.preso and a.aplomo > 0.0:
		var meta := _desde.lerp(o + hacia * 1.1, u * u)
		_lleva(Vector3(meta.x, a.global_position.y, meta.z))
	if u < 1.0:
		return
	var da := not a.intocable
	if da:
		Autoria.pon(de, Autoria.FRUTA, "hebra")
		a.recibe(DANO, -hacia, EMPUJE)
		Autoria.quita()
		if a.en_pie():
			a.aturde(0.5)
		HilvanPuntadas.de(get_parent()).hilera(a.pecho() - Vector3.UP * 0.6, a.pecho() + Vector3.UP * 0.5, 5, 0.0, 0.10)
		Efectos.aro(get_parent(), a.global_position + Vector3.UP * 0.03, 1.8, HilvanPiezas.ROJO, 0.45)
		_sacude(0.07)
	_pasa_a(Fase.CAE)
	acaba.emit(da)


func _sacude(cuanto: float) -> void:
	if is_instance_valid(a) and a is Jugador:
		(a as Jugador).camara.sacude(cuanto, 0.18)


# ---------------------------------------------------------------- lo que se ve

func _mano() -> Vector3:
	return HilvanPiezas.hueso(_esq_de, "hand_l", de.pecho()) if is_instance_valid(de) else _punta


func _process(dt: float) -> void:
	if not is_instance_valid(de) or not is_instance_valid(a):
		return
	_ondea += dt * 5.0
	_c_a = HilvanPiezas.hueso(_esq_a, "spine_01", a.global_position + Vector3.UP)
	var fin := clampf(_t / CAE, 0.0, 1.0) if fase == Fase.CAE else 0.0
	_pinta_aguja(fin)
	_pinta_hilo(fin)
	_pinta_tijeras(dt, fin)
	var atado := fase != Fase.VUELA and _ido > 0.0 and not tijeras.is_empty()
	_lazo.visible = atado
	if atado:
		var suelto := 1.0 if fase == Fase.CORTADA else fin
		_lazo.enrolla(_c_a + Vector3.DOWN * fin * 0.8, LAZO * (1.0 - 0.10 * _tensa + 0.7 * fin), 2.4, 0.24, 0.4)
		_lazo.tension = _tensa * (1.0 - suelto)
		_lazo.gasta = fin
	var cerco := fase == Fase.SUJETA and not en_mano
	_corro.visible = cerco
	if cerco:
		_corro.rodea(clavo + Vector3.UP * 0.03, _largo, clampf(_t / 0.3, 0.0, 1.0), clavo + HilvanPiezas.llano(_c_a - clavo) * _largo)
		_corro.tension = _tensa


func _pinta_aguja(fin: float) -> void:
	var talla := 0.8 * (1.0 - fin * fin)
	if fase == Fase.VUELA:
		_pon_aguja(_punta, _dir, talla)
	elif en_mano:      # la ha recogido: el hilo sale de su puno
		_aguja.visible = false
	elif clavo.is_finite():
		var u := smoothstep(0.0, 1.0, _t / 0.13) if fase == Fase.SUJETA else 1.0
		var hacia := HilvanPiezas.llano(_c_a - clavo)
		var recta := (Vector3.DOWN + hacia * (0.30 - 0.34 * _tensa)).normalized()
		var eje := _dir.lerp(recta, u).normalized() if u < 1.0 else recta
		_pon_aguja(_punta.lerp(clavo + recta * 0.42, u) + Vector3.UP * fin * 0.9, eje, talla)
	else:
		_pon_aguja(_punta + Vector3.DOWN * fin * 1.0, _dir, talla)


func _pon_aguja(p: Vector3, eje: Vector3, talla: float) -> void:
	var x := eje.cross(Vector3.FORWARD if absf(eje.z) < 0.9 else Vector3.RIGHT).normalized()
	talla = maxf(talla, 0.01)
	_aguja.global_transform = Transform3D(Basis(x, eje, x.cross(eje)).scaled(Vector3.ONE * talla), p - eje * HilvanPiezas.PUNTA * talla)


func _ojo() -> Vector3:
	return _aguja.global_transform * Vector3(0.0, HilvanPiezas.OJO, 0.0)


func _pinta_hilo(fin: float) -> void:
	var uno := _c_a
	var otro := _mano() if en_mano or fase == Fase.VUELA else _ojo()
	match fase:
		Fase.VUELA:
			uno = _ojo()
		Fase.CORTADA:      # el cabo suelto, de las tijeras a ella
			var u := clampf(_t / LATIGO, 0.0, 1.0)
			uno = (_por + Vector3.UP).lerp(de.pecho(), u * u)
			otro = (_por + Vector3.UP).lerp(de.pecho(), sqrt(u))
		Fase.CAE:
			if tijeras.is_empty() or _por != Vector3.ZERO:
				_hilo.visible = false
				return
	var d := uno.distance_to(otro)
	var sobra := maxf(0.0, _largo - d) if fase == Fase.SUJETA else 0.0
	_hilo.tiende(uno, otro, minf(0.9, sqrt(0.375 * _largo * sobra)) * (1.0 - _tensa) + fin * 0.8, 0.05 * (1.0 - _tensa) + (0.35 if fase == Fase.CORTADA else 0.0), _ondea, a.global_position.y)
	_hilo.tension = maxf(_tensa, 1.0 if fase == Fase.RECOGE else 0.0) * (1.0 - fin)
	_hilo.gasta = fin
	_hilo.visible = true


## Clavadas de punta, abiertas y mirando al hilo, que tiene que entrar entre las dos hojas; al cortar, se cierran de golpe
func _pinta_tijeras(dt: float, fin: float) -> void:
	_avisa -= dt
	var late := fase == Fase.SUJETA and _avisa <= 0.0 and _t > TRAS
	if late:
		_avisa = 1.1
	for i in _pares.size():
		var par := _pares[i]
		var cae := clampf(_t / CAEN, 0.0, 1.0) if fase == Fase.SUJETA else 1.0
		var o := cabo()
		var d := HilvanPiezas.llano(tijeras[i] - o) if o.is_finite() else Vector3.BACK
		var talla := TALLA * (1.0 - fin * fin)
		par.global_transform = Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)).scaled(Vector3.ONE * maxf(0.01, talla)), tijeras[i] + Vector3.UP * (TORNILLO * (1.0 - fin * fin) + 3.0 * (1.0 - cae * cae)))
		var esta := _por != Vector3.ZERO and tijeras[i].is_equal_approx(_por)
		var cierra := clampf(_t / 0.07, 0.0, 1.0) if esta and fase == Fase.CORTADA else float(esta)
		(par.get_child(0) as Node3D).rotation.z = PI - ABIERTAS * (1.0 - cierra)
		(par.get_child(1) as Node3D).rotation.z = PI + ABIERTAS * (1.0 - cierra)
		_marcas[i].pon("nace", cae)
		_marcas[i].pon("borra", fin)
		if late:
			Efectos.aro(get_parent(), tijeras[i] + Vector3.UP * 0.04, 1.1, HilvanPiezas.FILO, 0.5, 0.20)
