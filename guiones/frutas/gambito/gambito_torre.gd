class_name GambitoTorre
extends Barrera
## Torre que crece bajo los pies de quien la usa. Mientras esta en pie es un obstaculo: nadie la atraviesa y los golpes de cerca se quedan en ella.
## Al soltarla embiste en linea recta y se lleva por delante a los que pilla. Se borra sola.

enum Fase { CRECE, EN_PIE, TOMA, EMBISTE, SE_HUNDE }

const CRECE := 0.30
const ANCHO := 0.95            ## radio del obstaculo
const TOMA := 0.16             ## se echa hacia atras antes de salir
const LARGO := 10.0
const SALE_A := 7.0            ## m/s con que arranca
const ACELERA := 46.0
const TOPE := 23.0
const RADIO := 1.05
const DANO := 24.0
const EMPUJE := 9.5
const HUNDE := 0.36
const CASILLA := 2.0

var fase := Fase.CRECE
var hacia := Vector3.FORWARD
var avance := 0.0
var _t := 0.0
var _v := 0.0
var _luz := 0.0
var _y := -GambitoTalla.ALTO["torre"]
var _pieza: GambitoPieza
var _suelo: GambitoCasillas
var _camino: GambitoCasillas
var _ficha: Choque.Ataque
var _dados := {}


static func alza(quien: Luchador, mira: Vector3) -> GambitoTorre:
	var g := GambitoTorre.new()
	g.duenno = quien
	g.position = GambitoMano.llano(quien.global_position)
	g.rotation.y = atan2(mira.x, mira.z)
	g._pieza = GambitoPieza.crea("torre", 0.0, true)
	g._pieza.position.y = g._y
	g.add_child(g._pieza)
	quien.get_parent().add_child(g)
	g._suelo = GambitoCasillas.crea(quien.get_parent(), [[g.position, 2.9, g.rotation.y, GambitoCasillas.MARFIL, 0.0, 999.0]])
	Efectos.humo(quien.get_parent(), g.position + Vector3.UP * 0.1, Color(0.86, 0.80, 0.70), 8, 0.26, 3.6, 0.6, 0.6)
	return g


## Una que ya estaba de pie: sale hacia alli sin que nadie se haya subido (Torreon)
static func suelta(quien: Luchador, donde: Vector3, mira: Vector3, claro: float, talla: float) -> GambitoTorre:
	var g := GambitoTorre.new()
	g.duenno = quien
	g.position = GambitoMano.llano(donde)
	g.fase = Fase.EN_PIE
	g._y = 0.0
	g._pieza = GambitoPieza.crea("torre", claro, true)
	g._pieza.scale = Vector3.ONE * talla
	g.add_child(g._pieza)
	quien.get_parent().add_child(g)
	g.embiste(mira)
	return g


## Altura a la que tiene los pies quien va encima
func piso() -> float:
	return maxf(0.0, _y + GambitoTalla.PISO)


func arriba() -> bool:
	return fase == Fase.EN_PIE


func bloquea() -> bool:
	return fase == Fase.CRECE or fase == Fase.EN_PIE


func expulsa(pos: Vector3, radio_: float) -> Vector3:
	var d := Vector2(pos.x - global_position.x, pos.z - global_position.z)
	var tope := ANCHO + radio_
	if not bloquea() or pos.y > _y + GambitoTalla.ALTO["torre"] - 0.2 or d.length_squared() >= tope * tope:
		return pos
	d = d.normalized() if d.length() > 0.01 else Vector2(0.0, 1.0)
	return Vector3(global_position.x + d.x * tope, pos.y, global_position.z + d.y * tope)


## Cilindro de radio ANCHO hasta las almenas: lo que viene de cerca y de abajo da en ella; lo que viene de lejos o de arriba, pasa
func corta(a: Vector3, b: Vector3, radio_: float) -> Dictionary:
	var r := ANCHO + radio_
	var o := Vector2(a.x - global_position.x, a.z - global_position.z)
	var d := Vector2(b.x - a.x, b.z - a.z)
	var t := 0.0
	if o.length_squared() > r * r:
		var aa := d.length_squared()
		var bb := o.dot(d)
		var det := bb * bb - aa * (o.length_squared() - r * r)
		if aa < 1e-9 or det < 0.0:
			return {}
		t = (-bb - sqrt(det)) / aa
		if t < 0.0 or t > 1.0:
			return {}
	var p := a.lerp(b, t)
	if p.y > _y + GambitoTalla.ALTO["torre"] or p.y < -0.1:
		return {}
	var n := Vector3(p.x - global_position.x, 0.0, p.z - global_position.z)
	n = n.normalized() if n.length() > 0.01 else Vector3.BACK
	return {"punto": Vector3(global_position.x, p.y, global_position.z) + n * 0.8, "normal": n}


func impacto(punto: Vector3, fuerza := 1.0) -> void:
	super(punto, fuerza)
	_luz = 1.0
	var n := GambitoMano.llano(punto - global_position).normalized()
	Efectos.chispas(get_parent(), punto, n, GambitoPieza.COLOR_MARFIL, 8)
	if duenno and duenno.marcador:
		duenno.marcador.texto(punto + n * 0.2 + Vector3.UP * 0.2, "BLOQUEADO", GambitoPieza.COLOR_GRANATE)


## Sale hacia alli en cuanto ha terminado de crecer
func embiste(hacia_: Vector3) -> void:
	if fase > Fase.EN_PIE:
		return
	hacia = hacia_
	fase = Fase.TOMA
	_t = 0.0
	rotation.y = atan2(hacia.x, hacia.z)
	_ficha = Choque.nuevo(duenno, "torre", _anula)
	if is_instance_valid(_suelo):
		_suelo.cambia(0, GambitoCasillas.MARFIL, -1.0, _suelo.reloj + 0.35)
		_suelo.fin = _suelo.reloj + 0.7
	_camino = GambitoCasillas.crea(get_parent(), fila(hacia))


## Las casillas por las que va a pasar si sale hacia ahi, cada una con el segundo en que se enciende
func fila(va: Vector3) -> Array:
	var lista := []
	for i in int(LARGO / CASILLA) + 1:
		var x := CASILLA * i
		var cuando := TOMA + (sqrt(SALE_A * SALE_A + 2.0 * ACELERA * x) - SALE_A) / ACELERA
		lista.append([global_position + va * x, CASILLA, atan2(va.x, va.z), (i + 1) % 2, maxf(0.0, cuando - 0.20), cuando + 0.55])
	return lista


func _physics_process(dt: float) -> void:
	if not is_instance_valid(duenno):
		quita()
		return
	_t += dt
	_pieza.despeja(dt, false, 24.0)
	match fase:
		Fase.CRECE:
			var u := clampf(_t / CRECE, 0.0, 1.0)
			_y = -GambitoTalla.ALTO["torre"] * (1.0 - (1.0 - pow(1.0 - u, 3.0)))
			_pieza.position.y = _y
			aparta()
			if u >= 1.0:
				fase = Fase.EN_PIE
				_t = 0.0
				if duenno is Jugador:
					(duenno as Jugador).camara.sacude(0.03, 0.25)
		Fase.EN_PIE:
			aparta()
		Fase.TOMA:
			var u := clampf(_t / TOMA, 0.0, 1.0)
			_pieza.position.z = -0.45 * sin(u * PI * 0.5)
			_pieza.rotation.x = -0.13 * sin(u * PI * 0.5)
			if u >= 1.0:
				fase = Fase.EMBISTE
				_t = 0.0
				_v = SALE_A
				Efectos.humo(get_parent(), global_position + Vector3.UP * 0.1, Color(0.86, 0.80, 0.70), 7, 0.26, 3.4, 0.55, 0.6)
		Fase.EMBISTE:
			_anda(dt)
		Fase.SE_HUNDE:
			var u := clampf(_t / HUNDE, 0.0, 1.0)
			_pieza.rotation.x = 0.17 * (1.0 - u) * (1.0 - u)
			_pieza.position.y = -(GambitoTalla.ALTO["torre"] + 0.1) * u * u
			if u >= 1.0:
				queue_free()


func _anda(dt: float) -> void:
	_v = minf(TOPE, _v + ACELERA * dt)
	var paso := minf(_v * dt, LARGO - avance)
	var a := global_position
	var cabe := GambitoMano.libre(duenno, a, hacia, paso, 0.9)
	avance += paso
	var b := a + hacia * minf(paso, cabe)
	global_position = b
	_pieza.position.z = move_toward(_pieza.position.z, 0.0, dt * 6.0)
	_pieza.rotation.x = lerpf(_pieza.rotation.x, 0.17, 1.0 - exp(-14.0 * dt))
	_pieza.rotation.z = 0.035 * sin(_t * 46.0)
	var alto := Vector3.UP * 1.3
	if Barrera.detiene(get_tree(), a + alto, b + alto, 0.75, duenno, 1.6, _ficha) != null:
		_rompe()
		return
	_ficha.frente(a, b, hacia.cross(Vector3.UP) * RADIO * 0.55, RADIO * 0.45, 3.0)
	for e in GambitoMano.rivales(duenno):
		if _dados.has(e) or e.global_position.y > 2.8 or GambitoMano.lejos(e, a, b) > RADIO + e.radio:
			continue
		if not _ficha.ahora():
			return
		_dados[e] = true
		e.recibe(DANO, hacia, EMPUJE)
		Efectos.chispas(get_parent(), e.pecho() - hacia * 0.3, Vector3.UP + hacia, GambitoPieza.COLOR_GRANATE, 13)
		if duenno is Jugador:
			(duenno as Jugador).camara.sacude(0.06, 0.3)
	if cabe < paso - 0.001:
		_ficha.disco(b + hacia * 0.6, RADIO, 3.0)      # se estrella, y se lo lleva lo que la ha parado
		if _ficha.ahora():
			_rompe()
	elif avance >= LARGO - 0.001:
		_ficha.vivo = false
		fase = Fase.SE_HUNDE
		_t = 0.0
		_pieza.rotation.z = 0.0
		Efectos.aro(get_parent(), global_position + Vector3.UP * GambitoCasillas.ENCIMA, 2.1, GambitoPieza.COLOR_GRANATE, 0.36, 0.2)
		Efectos.humo(get_parent(), global_position + hacia * 0.8 + Vector3.UP * 0.1, Color(0.86, 0.80, 0.70), 8, 0.28, 3.4, 0.6, 0.6)


func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	_rompe()


## Se parte contra una barrera, una pared o un ataque mas fuerte
func _rompe() -> void:
	if _ficha != null:
		_ficha.vivo = false
	set_physics_process(false)
	_pieza.astilla(18, 5.0, -hacia * 1.5)
	quita()


## Se borra sin mas, con lo suyo del suelo
func quita() -> void:
	for c in [_suelo, _camino]:
		if is_instance_valid(c):
			c.recoge()
	queue_free()


func _process(dt: float) -> void:
	if _luz > 0.0:
		_luz = maxf(0.0, _luz - dt * 5.0)
		_pieza.destella(_luz * 0.6)
