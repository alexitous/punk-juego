class_name TecnicaVendaval
extends Tecnica
## Viento en cono desde las dos manos mientras se mantiene: empuja, desgasta y devuelve los proyectiles a quien los lanzo.

const DURA := 3.0
const ESPERA := 6.0           ## recarga tras gastarlo entero; si se suelta antes, la parte que toque
const ALCANCE := 7.5
const MEDIO_CONO := 30.0      ## grados a cada lado del frente
const CERCA := 8.5            ## metros por segundo con que empuja a quien esta pegado
const LEJOS := 1.8            ## y al borde del alcance: con mas, salen del cono antes de que los desgaste
const CADA := 0.4
const DANO := 2.0

var viento: VientoNimbo
var devueltos := 0
var _t := 0.0
var _toca := 0.0
var _angulo := NAN
var _ficha: Choque.Ataque


func _init() -> void:
	super("vendaval", "Vendaval")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = 0.0
	_toca = 0.12
	_mira(j)
	j.postura(true, 1.5, "guardia")
	viento = VientoNimbo.crea(j, ALCANCE)
	_ficha = Choque.nuevo(j, "vendaval", _anula.bind(j))
	_ficha.vence = _vence.bind(j)


## Un ataque mas fuerte atraviesa el viento y lo deshace
func _anula(_punto: Vector3, _por: Choque.Ataque, j: Jugador) -> void:
	suelta(j)


## Los proyectiles con los que puede no se rompen: se los devuelve
func _vence(otro: Choque.Ataque, _punto: Vector3, j: Jugador) -> bool:
	var p := otro.pierde.get_object() as Proyectil
	if p == null or not is_instance_valid(p.de):
		return false
	_devuelve(j, p)
	return true


func suelta(quien: Luchador) -> void:
	if not activa:
		return
	var j := quien as Jugador
	activa = false
	recarga = maxf(0.6, ESPERA * minf(1.0, _t / DURA))
	viento.suelta()
	viento = null
	if j.apunta == _angulo:
		j.apunta = NAN
	j.postura(false)


func _mira(j: Jugador) -> void:
	var f := TrazosNimbo.frente(j)
	_angulo = atan2(f.x, f.z)
	j.apunta = _angulo


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	_toca -= dt
	_mira(j)
	var f := TrazosNimbo.frente(j)
	_ficha.arco(j.global_position, f, ALCANCE, cos(deg_to_rad(MEDIO_CONO)))
	var golpea := _toca <= 0.0
	if golpea:
		_toca += CADA
		j.camara.sacude(0.010, 0.4)
	for e in TrazosNimbo.cerca(j, j.global_position, ALCANCE):
		var d := TrazosNimbo.llano(e.global_position - j.global_position)
		if e.preso or not _dentro(d, f) or TrazosNimbo.tapado(j, j.pecho(), e.pecho()):
			continue
		var dir := d.normalized() if d.length() > 0.05 else f
		var v := dir * lerpf(CERCA, LEJOS, d.length() / ALCANCE) * e.aplomo
		e.empuje = e.empuje.move_toward(v, 60.0 * dt)
		if golpea:
			if not _ficha.ahora():
				return
			e.recibe(DANO, dir, 0.0)
	if golpea:   # el viento tambien choca contra las barreras
		Barrera.detiene(j.get_tree(), j.pecho() + f * 0.3, j.pecho() + f * ALCANCE, 0.1, j, 0.4, _ficha)
	for n in j.get_tree().get_nodes_in_group(Proyectil.GRUPO) if not Choque.activo else []:
		var p := n as Proyectil
		if not is_instance_valid(p.de) or p.de.bando == j.bando:
			continue
		var d := p.global_position - j.global_position
		if TrazosNimbo.llano(d).length() < ALCANCE and _dentro(d, f) and not TrazosNimbo.tapado(j, j.pecho(), p.global_position):
			_devuelve(j, p)
	if _t >= DURA:
		suelta(j)


func _dentro(d: Vector3, f: Vector3) -> bool:
	d.y = 0.0
	return d.length() < 0.6 or d.normalized().dot(f) > cos(deg_to_rad(MEDIO_CONO))


func _devuelve(j: Jugador, p: Proyectil) -> void:
	var hacia := p.de.pecho() - p.global_position
	# un poco alto: por el camino cae
	hacia.y += 1.6 * pow(hacia.length() / 13.0, 2.0)
	p.devuelve(j, hacia)
	devueltos += 1
	if j.marcador:
		j.marcador.texto(p.global_position + Vector3.UP * 0.3, "¡DEVUELTO!", Color(0.16, 0.34, 0.86))


func paso() -> float:
	return 0.5


func muestra(padre: Node3D) -> void:
	VientoNimbo.muestra(padre)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var g := maxf(3.0, r * 0.15)
	for q: Array in [[-0.42, 0.34, 0.30, -1.0], [0.0, 0.62, 0.24, -1.0], [0.36, 0.20, 0.26, 1.0]]:
		TrazosNimbo.soplo(lienzo, c + Vector2(-r * 0.92, r * q[0]), r * (0.92 + q[1]), r * q[2], q[3], col, g)
	if activa:
		TrazosNimbo.queda(lienzo, c, r, col, 1.0 - _t / DURA)
	return true
