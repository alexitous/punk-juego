class_name TecnicaPunos
extends Tecnica
## Punos de cristal: cada toque da un golpe, hasta tres seguidos; el tercero levanta al enemigo y saca puas del suelo.

## animacion, mano, segundo del impacto, segundo en que ya se encadena, dano, empuje
const PASOS := [["golpe1", "hand_l", 0.18, 0.36, 10.0, 2.4], ["golpe2", "hand_r", 0.26, 0.44, 10.0, 2.8], ["gancho", "hand_r", 0.20, 0.46, 20.0, 3.2]]
const ALCANCE := 1.9           ## hasta el borde del enemigo
const CONO := 0.30             ## coseno del angulo que barre
const ELEVA := 5.0
const DURAN := 1.5             ## segundos que quedan los guanteletes desde el ultimo toque
const SALE := 0.15             ## segundos antes del impacto en que el puno ya va hacia delante
const ENCADENA := 0.55         ## tras un golpe, lo que se espera al siguiente toque antes de volver al primero

var guantes: GeodaGuantes

var _paso := -1
var _t := 0.0
var _dado := false
var _otros := 0                ## golpes pedidos mientras daba este
var _pausa := 0.0
var _ficha: Choque.Ataque


func _init() -> void:
	super("punos", "Puños")


func puede() -> bool:
	return lista   # pulsar durante un golpe encadena el siguiente


func pulsa(quien: Luchador) -> void:
	guantes = GeodaGuantes.pon(quien as Jugador, DURAN)
	if activa:
		_otros = mini(_otros + 1, maxi(1, PASOS.size() - 1 - _paso))
	else:
		_empieza(quien as Jugador, _paso + 1 if _pausa > 0.0 else 0)


func _empieza(j: Jugador, i: int) -> void:
	_paso = i % PASOS.size()
	_t = 0.0
	_dado = false
	activa = true
	_ficha = Choque.nuevo(j, "punos", _anula.bind(j), Choque.GOLPE)
	j.encara(3.2)
	j.gesto(PASOS[_paso][0])
	# se echa encima lo justo para llegar
	var falta := 0.12
	var e := _cerca(j, 3.2)
	if e != null:
		var d := e.global_position - j.global_position
		d.y = 0.0
		falta = clampf(d.length() - 1.12, 0.05, 1.0)
		j.empuje += d.normalized() * sqrt(2.0 * 16.0 * falta)
	else:
		j.empuje += j.global_basis.z * sqrt(2.0 * 16.0 * falta)


## Otro ataque se lo ha llevado: el golpe no llega
func _anula(punto: Vector3, _por: Choque.Ataque, j: Jugador) -> void:
	_dado = true
	Choque.recula(j, punto)


func _cerca(j: Jugador, hasta: float) -> Luchador:
	var mejor: Luchador = null
	for n in j.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == j.bando or not e.en_pie():
			continue
		var d := e.global_position.distance_to(j.global_position)
		if d < hasta:
			hasta = d
			mejor = e
	return mejor


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	_pausa = maxf(0.0, _pausa - dt)
	if not activa:
		return
	_t += dt
	var p: Array = PASOS[_paso]
	if not _dado and _t >= p[2] - SALE:
		_ficha.arco(quien.global_position, quien.global_basis.z, ALCANCE + 0.2, CONO)
	if not _dado and _t >= p[2]:
		_dado = true
		if _ficha.ahora():
			_ficha.vivo = false
			_pega(quien as Jugador, p)
	if _t >= p[3]:
		if _otros > 0:
			_otros -= 1
			_empieza(quien as Jugador, _paso + 1)
		else:
			activa = false
			_pausa = ENCADENA


func _pega(j: Jugador, p: Array) -> void:
	var ultimo := _paso == PASOS.size() - 1
	var frente := j.global_basis.z
	var arbol := j.get_tree()
	var dio := false
	if is_instance_valid(guantes):
		guantes.late(p[1])
	# una barrera delante se lleva el golpe entero
	var tope := ALCANCE
	var e := _cerca(j, ALCANCE + 0.5)
	if e != null:
		tope = minf(tope, Vector2(e.global_position.x - j.global_position.x, e.global_position.z - j.global_position.z).length())
	if Barrera.detiene(arbol, j.pecho(), j.pecho() + frente * tope, 0.12, j, 1.0, _ficha) != null:
		j.camara.sacude(0.02, 0.18)
		return
	for n in arbol.get_nodes_in_group(Luchador.GRUPO):
		var q := n as Luchador
		if q.bando == j.bando or not q.en_pie():
			continue
		var d := q.global_position - j.global_position
		d.y = 0.0
		if d.length() > ALCANCE + q.radio or d.normalized().dot(frente) < CONO or absf(q.global_position.y - j.global_position.y) > 1.6:
			continue
		if Barrera.detiene(arbol, j.pecho(), q.pecho(), 0.0, j, 1.0, _ficha) != null:
			continue
		dio = true
		q.recibe(p[4], d, p[5])
		if ultimo:
			q.eleva(ELEVA)
		var donde := q.pecho() - d.normalized() * q.radio
		GeodaRamillete.abre(j.get_parent(), donde, -d.normalized() + Vector3.UP * (0.9 if ultimo else 0.25), 0.85 if ultimo else 0.62)
		Efectos.chispas(j.get_parent(), donde, -d.normalized(), Color(0.90, 0.35, 0.72), 8)
	if ultimo:
		_puas(j, frente)
	j.camara.sacude(0.045 if ultimo else (0.022 if dio else 0.008), 0.25)


## Puas pequenas en abanico delante de los pies
func _puas(j: Jugador, frente: Vector3) -> void:
	var lado := frente.cross(Vector3.UP).normalized()
	var lista := []
	for par: Array in [[0.0, 0.95, 0.52], [-0.34, 1.10, 0.62], [0.36, 1.12, 0.58], [0.05, 1.42, 0.86], [-0.62, 1.38, 0.50], [0.66, 1.42, 0.55], [-0.27, 1.78, 0.66], [0.32, 1.82, 0.60]]:
		var donde: Vector3 = j.global_position + frente * par[1] + lado * par[0]
		donde.y = 0.0
		var sale: float = (par[1] - 0.95) * 0.07
		lista.append([GeodaPuas.pua(donde, frente + lado * par[0] * 1.3, randf_range(12.0, 26.0), par[2] * 0.17, par[2], randf() * TAU), sale, sale + 0.55, GeodaCristal.MAGENTA if randf() < 0.3 else GeodaCristal.AMATISTA])
	GeodaPuas.crea(j.get_parent(), lista)
	GeodaRaja.crater(j.get_parent(), j.global_position + frente * 1.35, 1.25, 0.62)


func paso() -> float:
	return 0.25


func muestra(padre: Node3D) -> void:
	for h: String in GeodaGuantes.MANOS:
		padre.add_child(GeodaGuantes.pieza(h))
	var flor := GeodaRamillete.abre(padre, padre.global_position, Vector3.UP)
	flor.set_process(false)
	var g := GeodaPuas.crea(padre, [[Transform3D(), 0.0, 9.0, GeodaCristal.AMATISTA]])
	g.pintura.set_shader_parameter("reloj", 1.0)
	g.set_process(false)
	GeodaTrozos.lanza(padre, [[padre.global_position, Vector3.ZERO, 0.1, 0.3, GeodaCristal.AMATISTA]]).set_process(false)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# un puno cerrado con un cristal en cada nudillo
	for i in 4:
		var x := c.x + r * (-0.66 + 0.36 * i)
		var y: float = c.y + r * [0.02, -0.06, -0.04, 0.06][i]
		lienzo.draw_rect(Rect2(x, y, r * 0.31, r * 0.46), col)
		var m := Vector2(x + r * 0.155, y - r * 0.05)
		GeodaCristal.dibuja(lienzo, m, m + Vector2(r * (-0.14 + 0.09 * i), -r * [0.72, 0.92, 0.86, 0.64][i]), r * 0.30, col, 0.42)
	lienzo.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.66, r * 0.58), c + Vector2(r * 0.73, r * 0.58), c + Vector2(r * 0.60, r * 1.0), c + Vector2(-r * 0.46, r * 1.0)]), col)
	lienzo.draw_line(c + Vector2(-r * 0.84, r * 0.40), c + Vector2(r * 0.06, r * 0.52), col, maxf(5.0, r * 0.22), true)
	return true
