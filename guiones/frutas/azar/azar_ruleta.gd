class_name AzarRuleta
extends Node3D
## Ruleta en el suelo. Gira con los rivales encima, que patinan con ella, y la bola corre al reves por el borde. Al final frena y
## la bola cae en el gajo del rival: el que tenga cada uno bajo los pies se levanta de golpe y lo lanza. Rojo 24, negro 6; y si la
## bola ha caido en el cero, 24 a todos y cura a quien la lanzo.

const NACE := 0.20
const DURA := 2.2            ## de que aparece a que se para
const FRENA := 0.80          ## los ultimos segundos, en que ya va hacia el gajo que ha salido
const RAPIDEZ := 8.5         ## radianes por segundo
const CURVA := 2.2           ## exponente de la frenada
const ARRASTRA := 0.18       ## parte del giro que se llevan los pies
const APARTA := 1.55         ## el buje echa a todos por lo menos a esta distancia del centro
const DANO := [24.0, 6.0, 24.0]        ## rojo, negro y cero
const CURA := 20.0
const LEVANTA := [1.15, 0.40, 1.0]     ## metros que sube cada gajo
const LANZA := [5.6, 2.2, 5.6]
const PLANO := 0.03          ## alto de un gajo en reposo
const AVISA := 0.15          ## segundos antes de parar en que ya cuenta como ataque
const ENSENA := 0.95         ## parada, con los gajos levantados
const SE_VA := 0.40

var quien: Luchador
var principal: Luchador      ## el rival al que se apuntaba: para el es el gajo que se sortea
var ficha: Choque.Ataque
var salio := -1              ## 0 rojo, 1 negro, 2 cero
var gajo := 0                ## donde ha caido la bola
var _t := 0.0
var _giro := 0.0
var _giro_antes := 0.0
var _bola := 0.0
var _bola_antes := 0.0
var _de := 0.0               ## al empezar a frenar: el giro y la bola, y lo que les queda
var _falta := 0.0
var _bola_de := 0.0
var _bola_falta := 0.0
var _alto := PackedFloat32Array()
var _sube := PackedFloat32Array()
var _luz := PackedFloat32Array()
var _rota := false
var _gajos: MultiMeshInstance3D
var _plato: MultiMeshInstance3D
var _pieza: MultiMeshInstance3D
var _rueda := Node3D.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_alto.resize(AzarPiezas.GAJOS)
	_sube.resize(AzarPiezas.GAJOS)
	_luz.resize(AzarPiezas.GAJOS)
	_alto.fill(PLANO)
	add_child(_rueda)
	_plato = AzarPiezas.copias(AzarPiezas.plato(), 1, 0.010)
	_gajos = AzarPiezas.copias(AzarPiezas.gajo(), AzarPiezas.GAJOS, 0.010)
	for i in AzarPiezas.GAJOS:
		_gajos.multimesh.set_instance_color(i, AzarPiezas.color_gajo(i))
	_pieza = AzarPiezas.copias(AzarPiezas.bola(), 1, 0.009)
	_rueda.add_child(_plato)
	_rueda.add_child(_gajos)
	add_child(_pieza)
	_giro = randf() * TAU
	_giro_antes = _giro
	_bola = randf() * TAU
	_bola_antes = _bola
	if quien != null:
		ficha = Choque.nuevo(quien, "ruleta", _anula)
	_pinta(0.0)


func _physics_process(dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	var antes := _t
	_t += dt
	_giro_antes = _giro
	_bola_antes = _bola
	if _t < DURA:
		if _t < DURA - FRENA:
			_giro += RAPIDEZ * dt
			_bola -= RAPIDEZ * 1.15 * dt
		else:
			if antes < DURA - FRENA:
				_sortea()
			var u := 1.0 - pow(1.0 - (_t - DURA + FRENA) / FRENA, CURVA)
			_giro = _de + _falta * u
			_bola = _bola_de + _bola_falta * u
		_lleva(_giro - _giro_antes, dt)
		if _t >= DURA - AVISA:
			ficha.disco(global_position, AzarPiezas.FUERA, 1.5)
	elif antes < DURA:
		_giro = _de + _falta
		_bola = _bola_de + _bola_falta
		_canta()
	for i in AzarPiezas.GAJOS:
		# suben de golpe y bajan despacio
		var quiere := maxf(PLANO, _sube[i])
		_alto[i] = move_toward(_alto[i], quiere, dt * (16.0 if quiere > _alto[i] else 2.6))
		if _alto[i] >= quiere:
			_sube[i] = 0.0
		_luz[i] = maxf(0.0, _luz[i] - dt * 7.0)
	if _t > DURA + ENSENA + SE_VA:
		queue_free()


# ---------------------------------------------------------------- la suerte

## Que gajo hay en ese angulo del mundo con la rueda girada `giro`
static func gajo_en(angulo: float, giro: float) -> int:
	return posmod(roundi((angulo - giro) * AzarPiezas.GAJOS / TAU), AzarPiezas.GAJOS)


func _angulo(p: Vector3) -> float:
	return atan2(p.x - global_position.x, p.z - global_position.z)


func _encima() -> Array[Luchador]:
	return AzarPiezas.rivales(quien, global_position, AzarPiezas.FUERA + 0.15).filter(func(e: Luchador) -> bool: return e.global_position.y < global_position.y + 1.0)


## Decide el color y frena la rueda justo para que ese gajo acabe debajo del rival, si el no se mueve
func _sortea() -> void:
	salio = AzarSuerte.saca("ruleta")
	var lista := _encima()
	if not (is_instance_valid(principal) and principal in lista):
		principal = lista[0] if not lista.is_empty() else null
	var paso := TAU / AzarPiezas.GAJOS
	# sin nadie encima, la bola se para en el lado que mira a la camara
	var donde := _angulo(principal.global_position if principal != null else AzarPiezas.ojo(self))
	var arrastra := ARRASTRA if principal != null and _se_deja(principal) else 0.0
	var lo_suyo := RAPIDEZ * FRENA / CURVA      ## lo que giraria frenando sin mas
	var mejor := INF
	var azar := randf_range(-0.24, 0.24) * paso
	for i in AzarPiezas.GAJOS:
		if AzarPiezas.COLORES[i] != salio:
			continue
		var d := fposmod(donde - i * paso + azar - _giro, TAU) / (1.0 - arrastra)
		if absf(d - lo_suyo) < mejor:
			mejor = absf(d - lo_suyo)
			_falta = d
			gajo = i
	_de = _giro
	_bola_de = _bola
	# la bola llega al mismo sitio dando la vuelta al reves
	var fin := donde + arrastra * _falta
	var suyo := RAPIDEZ * 1.15 * FRENA / CURVA
	_bola_falta = -fposmod(_bola - fin, TAU)
	if _bola_falta > -suyo * 0.7:
		_bola_falta -= TAU


## A ese lo mueve la rueda? No si esta preso, si no hay quien lo mueva o si lo protege una barrera
func _se_deja(e: Luchador) -> bool:
	if e.preso or e.aplomo <= 0.0:
		return false
	for n in get_tree().get_nodes_in_group(Barrera.GRUPO):
		var b := n as Barrera
		if b.duenno != quien and b.bloquea() and not b.corta(global_position + Vector3.UP * 0.6, e.pecho(), 0.0).is_empty():
			return false
	return true


## Los pies se van con la rueda, y el buje los echa hacia fuera
func _lleva(cuanto: float, dt: float) -> void:
	for e in _encima():
		if not _se_deja(e):
			continue
		var d := e.global_position - global_position
		d.y = 0.0
		var r := d.length()
		if r < 0.05:   # justo en el centro: sale hacia un lado de la pantalla
			var o := AzarPiezas.ojo(self) - global_position
			d = Vector3(o.z, 0.0, -o.x).normalized() * 0.05
			r = 0.05
		var fuera := maxf(r, move_toward(r, APARTA, 5.0 * dt)) if r < APARTA else r
		AzarPiezas.lleva(e, global_position + d.rotated(Vector3.UP, cuanto * ARRASTRA) / r * fuera)


# ---------------------------------------------------------------- se para

func _canta() -> void:
	var todos: bool = AzarPiezas.COLORES[gajo] == 2
	var hiere := false
	if todos:   # la rueda entera se vuelve del color del cero
		for i in AzarPiezas.GAJOS:
			_sube[i] = LEVANTA[2] * (0.62 if i % 2 == 0 else 1.0)
			_luz[i] = 1.0
			_gajos.multimesh.set_instance_color(i, AzarPiezas.TAPETE.lightened(0.10 if i % 2 == 0 else 0.22))
	else:
		_luz[gajo] = 1.0
		_sube[gajo] = LEVANTA[AzarPiezas.COLORES[gajo]]
	for e in _encima():
		var suyo := gajo_en(_angulo(e.global_position), _giro)
		var color: int = 2 if todos else AzarPiezas.COLORES[suyo]
		if Barrera.detiene(get_tree(), global_position + Vector3.UP * 0.6, e.pecho(), 0.0, quien, 1.0, ficha) != null:
			continue
		if not ficha.ahora():
			return
		if not todos:
			_sube[suyo] = LEVANTA[color]
			_luz[suyo] = 1.0
		hiere = hiere or color != 1
		var d := e.global_position - global_position
		e.recibe(DANO[color], d if d.length() > 0.1 else Vector3.BACK, 2.5 if color == 1 else 5.0)
		e.eleva(LANZA[color])
		Efectos.chispas(get_parent(), e.pecho(), Vector3.UP, AzarPiezas.NEGRO if color == 1 else (AzarPiezas.ORO if todos else AzarPiezas.ROJO), 6 if color == 1 else 14)
	ficha.vivo = false
	var j := quien as Jugador
	if todos:
		j.cura(CURA)
		Efectos.aro(get_parent(), j.global_position + Vector3.UP * 0.02, 1.8, AzarPiezas.TAPETE.lightened(0.15), 0.6, 0.3)
		Efectos.aro(get_parent(), global_position + Vector3.UP * 0.05, AzarPiezas.BORDE * 1.35, AzarPiezas.ORO, 0.55, 0.2)
	j.camara.sacude(0.075 if todos else (0.05 if hiere else 0.018), 0.35)


## Otro ataque la ha roto: se parte y no hiere a nadie
func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	_rota = true
	_t = maxf(_t, DURA + ENSENA)
	_giro_antes = _giro
	Efectos.humo(get_parent(), global_position + Vector3.UP * 0.2, AzarPiezas.TAPETE.lightened(0.2), 12, 0.35, 4.0, 0.7)
	Efectos.chispas(get_parent(), global_position + Vector3.UP * 0.5, Vector3.UP, AzarPiezas.ORO, 16)


# ---------------------------------------------------------------- dibujo

func _process(_dt: float) -> void:
	_pinta(Engine.get_physics_interpolation_fraction())


func _pinta(f: float) -> void:
	var nace := clampf(_t / NACE, 0.0, 1.0)
	var talla := lerpf(0.15, 1.0, 1.0 - (1.0 - nace) * (1.0 - nace)) + 0.10 * sin(nace * PI)
	var se_va := clampf((_t - DURA - ENSENA) / SE_VA, 0.0, 1.0)
	_rueda.rotation.y = lerpf(_giro_antes, _giro, f)
	_rueda.scale = Vector3(talla, 1.0, talla) * lerpf(1.0, 0.82, se_va)
	_rueda.position.y = -1.0 * se_va * se_va
	var mm := _gajos.multimesh
	for i in AzarPiezas.GAJOS:
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, TAU * i / AzarPiezas.GAJOS).scaled_local(Vector3(1.0, _alto[i], 1.0)), Vector3(0.0, 0.0, 0.0)))
		mm.set_instance_custom_data(i, Color(0.0, 0.0, _luz[i] * 0.45, 0.0))
	# la bola: por el borde mientras gira y, al frenar, salta y se mete en su casilla
	var a := lerpf(_bola_antes, _bola, f)
	var k := clampf((_t - DURA + 0.45) / 0.45, 0.0, 1.0)
	var r := lerpf(AzarPiezas.FUERA - 0.02, (AzarPiezas.MEDIO + AzarPiezas.FUERA) * 0.5, k)
	var bota := absf(cos(k * PI * 2.5)) * (1.0 - k) * 0.55 if k > 0.0 else 0.0
	_pieza.position = Vector3(sin(a) * r * talla, 0.22 + bota - 1.2 * se_va * se_va + (0.16 if k <= 0.0 else 0.16 * (1.0 - k)), cos(a) * r * talla)
	_pieza.scale = Vector3.ONE * (1.0 + 0.5 * k) * (1.0 - 0.6 * se_va)


static func muestra(padre: Node3D) -> void:
	var r := AzarRuleta.new()
	padre.add_child(r)
	r.set_process(false)
	r.set_physics_process(false)
