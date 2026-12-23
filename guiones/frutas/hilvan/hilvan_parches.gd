class_name HilvanParches
extends Node
## Tres parches de tela cosidos al cuerpo. Cada uno para un golpe entero de hasta TOPE y se descose; de un golpe mayor, pasa lo que sobra.
## Es un nodo del personaje: devuelve los estados aunque se cambie de fruta o caiga.
## Mientras quede alguno, `encaja` es casi cero; con eso la senal `golpeado` dice de cuanto era el golpe y aqui se decide que pasa.

const DURA := 10.0
const TOPE := 15.0
const NADA := 0.001            ## lo que se deja pasar por `encaja`: sirve para saber el golpe entero
const ROCE := 0.5              ## menos dano que esto no gasta un parche
const APLOMO := 0.35
const AVISA := 1.6             ## segundos finales en que se van aflojando
const CADA := 0.10             ## segundos entre un parche y el siguiente al coserlos

## hueso, tela, lado en metros y donde va en los ejes del hueso (+Y hacia la mano o el pie, +Z al frente, +X hacia fuera en la derecha)
const SITIOS := [
	["spine_03", 0, 0.40, Vector3(0.02, 0.03, -0.175), Vector3(-6.0, 180.0, 8.0)],
	["upperarm_l", 2, 0.27, Vector3(-0.085, 0.10, -0.015), Vector3(0.0, -105.0, 12.0)],
	["thigh_r", 1, 0.30, Vector3(0.075, 0.20, -0.075), Vector3(0.0, 140.0, -10.0)]]

signal acabados

var quien: Jugador
var queda := DURA
var puestos: Array[int] = []   ## los que siguen cosidos, en orden

var _t := 0.0
var _piezas := {}
var _marcador: Marcador
var _antes := {}
var _calla := 0                ## pasos en que se corta el gesto de dolor: el parche se ha llevado el golpe
var _hilo: HilvanHilo


static func pon(j: Jugador) -> HilvanParches:
	var p := HilvanParches.new()
	p.quien = j
	p._antes = {"encaja": j.encaja, "aplomo": j.aplomo}
	p._marcador = j.marcador
	j.encaja = NADA
	j.aplomo = APLOMO
	j.golpeado.connect(p._al_golpe)
	j.fruta_cambiada.connect(p.deshace)
	j.add_child(p)
	return p


static func de(e: Luchador) -> HilvanParches:
	if is_instance_valid(e):
		for n in e.get_children():
			if n is HilvanParches and not n.is_queued_for_deletion():
				return n
	return null


func _ready() -> void:
	for i in SITIOS.size():
		puestos.append(i)
	_hilo = HilvanHilo.nuevo(self, 0.034)


func _exit_tree() -> void:
	_devuelve()


func _devuelve() -> void:
	if _antes.is_empty() or not is_instance_valid(quien):
		return
	quien.encaja = _antes["encaja"]
	quien.aplomo = _antes["aplomo"]
	_antes.clear()


## Llega con `encaja` ya aplicado: lo que falta hasta el golpe entero se lo lleva el parche
func _al_golpe(cantidad: float, direccion: Vector3) -> void:
	if puestos.is_empty() or _antes.is_empty():
		return
	var entero := cantidad / NADA
	if entero < ROCE:
		return
	var pasa := maxf(0.0, entero - TOPE)
	if pasa > 0.0:
		if quien.retiene:
			quien.retenido += pasa
		else:
			quien.vida = maxf(0.0, quien.vida - pasa)
			if _marcador:
				_marcador.texto(quien.global_position + Vector3.UP * (quien.alto + 0.15), "-%d" % roundi(pasa), Color(0.93, 0.27, 0.2))
	else:
		_calla = 3
	# el numero de siempre diria «-0»: por este golpe, calla
	quien.marcador = null
	quien.set_deferred("marcador", _marcador)
	if _marcador and pasa <= 0.0:
		_marcador.texto(quien.global_position + Vector3.UP * (quien.alto + 0.15), "PARCHE", HilvanPiezas.VAQUERO)
	var cual := _mas_cerca(direccion)
	puestos.erase(cual)
	_descose(cual, HilvanPiezas.llano(direccion, -quien.global_basis.z))
	if puestos.is_empty():
		_acaba.call_deferred()


## El que este del lado del golpe
func _mas_cerca(direccion: Vector3) -> int:
	var mejor: int = puestos[0]
	var nota := -INF
	var va := HilvanPiezas.llano(direccion)
	for i in puestos:
		var mira := quien.global_basis * (Basis.from_euler((SITIOS[i][4] as Vector3) * PI / 180.0).z)
		var v := -va.dot(HilvanPiezas.llano(mira))
		if v > nota:
			nota = v
			mejor = i
	return mejor


## Sale volando como un trapo, con sus hilos sueltos
func _descose(i: int, va: Vector3) -> void:
	var sitio: Array = SITIOS[i]
	var p: MeshInstance3D = _piezas.get(i)
	if not is_instance_valid(p):
		return
	var mundo: Node3D = quien.get_parent()
	var donde := quien.transforma.get_skeleton().global_transform * p.transform
	var s := HilvanSuelto.lanza(mundo, p.mesh, Transform3D(donde.basis.orthonormalized(), donde.origin), va * 2.6 + Vector3.UP * 3.8 + HilvanPiezas.llano(donde.basis.z) * 1.5, 1.1, 1.4)
	s.giro *= 1.3
	var puntadas := HilvanPuntadas.de(mundo)
	for k in 3:
		var o := donde.origin + Vector3(randf_range(-0.2, 0.2), randf_range(-0.1, 0.2), randf_range(-0.2, 0.2))
		puntadas.pon(o, o + Vector3(randf_range(-0.2, 0.2), 0.22, randf_range(-0.2, 0.2)), 0.0, 0.16, 0.7)
	Efectos.chispas(mundo, donde.origin, donde.basis.z.normalized() + Vector3.UP * 0.5, HilvanPiezas.ROJO, 9)
	quien.camara.sacude(0.03, 0.22)
	_piezas.erase(i)
	p.visible = false
	quien.transforma.quita(sitio[0], p)


func _physics_process(dt: float) -> void:
	_t += dt
	queda -= dt
	for i in SITIOS.size():
		if i in puestos and not _piezas.has(i) and _t >= CADA * i:
			_cose(i)
		elif _piezas.has(i) and quien.transforma.arma(SITIOS[i][0]) != _piezas[i]:   # otra cosa ha ocupado ese hueso
			_piezas.erase(i)
	if _calla > 0:
		_calla -= 1
		quien._arbol.set("parameters/toma_dano/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_ABORT)
	if queda <= 0.0 and not _antes.is_empty():
		_acaba()


func _cose(i: int) -> void:
	var s: Array = SITIOS[i]
	# la malla lleva su sitio dentro: Transforma manda sobre la colocacion de la pieza
	var p := HilvanPiezas.pieza(HilvanPiezas.parche_en(s[1], s[2], s[3], s[4]))
	_piezas[i] = p
	quien.transforma.pon(s[0], p, false)
	HilvanPiezas.viste(p)


## Se acaba el tiempo, o ya no queda ninguno: los que falten encogen
func _acaba() -> void:
	if is_queued_for_deletion():
		return
	_devuelve()
	# el nodo todavia vive hasta el final del fotograma: que no los vuelva a coser
	puestos.clear()
	set_physics_process(false)
	set_process(false)
	for i: int in _piezas:
		if is_instance_valid(_piezas[i]):
			(_piezas[i] as MeshInstance3D).visible = true
			quien.transforma.quita(SITIOS[i][0], _piezas[i])
	_piezas.clear()
	acabados.emit()
	queue_free()


func deshace() -> void:
	_acaba()


## El hilo que los cose: da dos vueltas al cuerpo mientras salen, y al final tiembla el que queda
func _process(_dt: float) -> void:
	var u := clampf(_t / 0.55, 0.0, 1.0)
	_hilo.visible = false
	if u < 1.0:
		var o := quien.get_global_transform_interpolated().origin
		_hilo.enrolla(o + Vector3.UP * 0.95, 0.62 - 0.22 * u, 2.6, 1.3, _t * 9.0)
		_hilo.tramo(maxf(0.0, u * 1.7 - 0.7), minf(1.0, u * 1.7))
		_hilo.gasta = smoothstep(0.75, 1.0, u)
	if queda < AVISA:
		for i: int in _piezas:
			if is_instance_valid(_piezas[i]):
				(_piezas[i] as MeshInstance3D).visible = fmod(queda, 0.26) > 0.07
