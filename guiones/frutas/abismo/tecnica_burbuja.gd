class_name TecnicaBurbuja
extends Tecnica
## Burbuja: mientras se mantiene, lo que le hagan se queda en ella (70 como mucho) y se hincha. Al soltar, o al llenarse, revienta y devuelve la mitad a 4 m.

const RECARGA := 9.0
const CABE := 70.0
const DEVUELVE := 0.5
const MINIMO := 12.0
const ALCANCE := 4.0
const EMPUJE := 8.0
const PASO := 0.62
const ALEJA := 1.5
const FLOTA := 0.24            ## metros que lo levanta la burbuja

var burbuja: AbismoBurbuja
var devuelto := 0.0            ## dano del ultimo reventon
var _j: Jugador
var _radio := 0.34             ## el del cuerpo, para devolverselo
var _sale := -1.0              ## segundos desde que va a reventar
var _aparte := 0.0             ## lo que tenia guardado cuando otra habilidad (la Pausa) ha puesto la cuenta a cero
var _visto := 0.0
var _reloj := 0.0
var _posa := false             ## todavia baja hasta el suelo
var _ficha: Choque.Ataque


func _init() -> void:
	super("burbuja", "Burbuja")
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	_j = quien as Jugador
	activa = true
	_posa = false
	_sale = -1.0
	_ficha = null
	_radio = _j.radio
	_j.retenido = 0.0
	_aparte = 0.0
	_visto = 0.0
	_pone(0.0)
	_j.golpeado.connect(_le_dan)
	_j.postura(true, ALEJA, "cruz")
	_j.en_aire(true, "cruz")
	burbuja = AbismoBurbuja.new()
	burbuja.quien = _j
	_j.get_parent().add_child(burbuja)


## Dentro no pierde vida, no lo empujan y los golpes topan con la burbuja, no con su cuerpo. crece: de 0 a 1 mientras se forma
func _pone(crece := 1.0) -> void:
	_j.retiene = true
	_j.aplomo = 0.0
	_j.radio = lerpf(_radio, burbuja.radio() * 0.92, crece) if is_instance_valid(burbuja) else _radio


func guardado() -> float:
	return _aparte + _j.retenido


## Llega antes de que se reste la vida: si otra habilidad ha quitado `retiene`, lo vuelve a poner a tiempo
func _le_dan(cantidad: float, direccion: Vector3) -> void:
	if _sale < 0.0:
		_j.retiene = true
	if cantidad > 0.0 and is_instance_valid(burbuja):
		burbuja.golpea(direccion)


func suelta(quien: Luchador) -> void:
	if not activa or _sale >= 0.0:
		return
	# un aturdimiento tambien llama aqui: la burbuja se lo queda, y el dedo sigue puesto
	if _j._aturdido > 0.0 and not quien.preso:
		_j._aturdido = 0.0
		_j._sube = 0.0
		return
	_empieza()


func _empieza() -> void:
	_sale = 0.0
	_ficha = Choque.nuevo(_j, "burbuja", _anula)
	if is_instance_valid(burbuja):
		burbuja.encoge()


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		if _posa:   # vuelve al suelo sin dar un salto
			var m: Node3D = (quien as Jugador)._modelo
			m.position.y = move_toward(m.position.y, 0.0, 1.8 * dt)
			_posa = m.position.y > 0.0
		return
	if _sale < 0.0:
		if _j.retenido < _visto:
			_aparte += _visto
		_visto = _j.retenido
		_pone(burbuja.crecida() if is_instance_valid(burbuja) else 0.0)
		_reloj += dt
		_j._modelo.position.y = lerpf(_j._modelo.position.y, FLOTA + 0.06 * sin(_reloj * 2.6), 1.0 - exp(-9.0 * dt))
		if is_instance_valid(burbuja):
			burbuja.lleno = clampf(guardado() / CABE, 0.0, 1.0)
		if guardado() >= CABE:
			_empieza()
		return
	_sale += dt
	_ficha.disco(_j.global_position, ALCANCE, 2.6)
	if _sale >= AbismoBurbuja.ENCOGE:
		_revienta()


func _revienta() -> void:
	var cuanto := maxf(MINIMO, minf(guardado(), CABE) * DEVUELVE)
	var bien := _ficha.ahora()
	if not activa:   # lo acaban de anular
		return
	var de := _j
	_quita(bien)
	if not bien:
		return
	devuelto = cuanto
	_ficha.vivo = false
	Efectos.aro(de.get_parent(), Vector3(de.global_position.x, 0.0, de.global_position.z), ALCANCE + 0.4, AbismoMalla.PIEL.lightened(0.15), 0.45, 0.24)
	de.camara.sacude(0.06 + 0.06 * cuanto / 35.0, 0.35)
	for n in de.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == de.bando or not e.en_pie() or e.intocable:
			continue
		var d := e.global_position - de.global_position
		d.y = 0.0
		if d.length() > ALCANCE + e.radio or e.global_position.y > 3.0:
			continue
		if Barrera.detiene(de.get_tree(), de.pecho(), e.pecho(), 0.05, de, 1.5) != null:
			continue
		e.recibe(cuanto, d, EMPUJE)
		Efectos.chispas(de.get_parent(), e.pecho(), d.normalized() + Vector3.UP * 0.4, AbismoCorona.LUZ, 10)


## El reventon ha perdido contra un ataque mas fuerte
func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	_quita(false)


func _quita(bien: bool) -> void:
	if not activa:
		return
	activa = false
	recarga = espera
	if is_instance_valid(burbuja):
		burbuja.revienta(bien)
	burbuja = null
	if is_instance_valid(_j):
		_j.retiene = false
		_j.retenido = 0.0
		_j.aplomo = 1.0
		_j.radio = _radio
		_j.postura(false)
		_j.en_aire(false)
		_posa = true
		if _j.golpeado.is_connected(_le_dan):
			_j.golpeado.disconnect(_le_dan)


func deja() -> void:
	_quita(false)
	if _posa and is_instance_valid(_j):
		_j._modelo.position.y = 0.0
	_posa = false
	_j = null


func paso() -> float:
	return PASO if _sale < 0.0 else 0.1


func muestra(padre: Node3D) -> void:
	AbismoBurbuja.muestra(padre)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# burbuja grande con su reflejo, alguien dentro y dos pequenas
	var g := maxf(3.0, r * 0.13)
	var o := c + Vector2(-r * 0.06, r * 0.06)
	l.draw_arc(o, r * 0.88, 0.0, TAU, 40, col, g, true)
	l.draw_arc(o, r * 0.62, PI * 1.05, PI * 1.42, 12, col, g * 1.2, true)
	l.draw_circle(o + Vector2(r * 0.06, -r * 0.16), r * 0.17, col)
	l.draw_line(o + Vector2(r * 0.06, r * 0.06), o + Vector2(r * 0.06, r * 0.44), col, r * 0.27, true)
	l.draw_arc(c + Vector2(r * 0.86, -r * 0.82), r * 0.20, 0.0, TAU, 20, col, g * 0.9, true)
	l.draw_circle(c + Vector2(r * 1.10, -r * 0.42), r * 0.08, col)
	return true
