class_name TecnicaCambiazo
extends AzarTecnica
## Cambiazo: dos naipes gigantes tapan a los dos y, al darse la vuelta, han cambiado de sitio. El rival queda de espaldas y sin poder
## hacer nada. La camara da media vuelta con ellos, para acabar mirandolo. Sin nadie a tiro no gasta la recarga.

const ALCANCE := 14.0
const ATURDE := 0.65         ## segundos, una vez descubierto
const GIRA_DE := 0.03        ## cuando empieza y acaba de girar la camara
const GIRA_A := 0.74
const VUELVE := 0.30         ## si no sale, lo que tarda en volver
const LADEA := 1.5           ## metros que se corre la camara a la derecha en horizontal: si no, uno de los dos queda bajo los botones

var cartas: AzarCambiazo
var _t := 0.0
var _a_quien: Luchador
var _hecho := false          ## ya se ha intentado
var _cambio := false         ## y ha salido
var _guia: Node3D            ## lo que sigue la camara mientras tanto
var _de_sitio := Vector3.ZERO
var _a_sitio := Vector3.ZERO
var _guinada := 0.0


func _init() -> void:
	super("cambiazo", "Cambiazo")
	espera = 9.0


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	var b := j.blanco(ALCANCE)
	if b == null:
		j.avisa("SIN OBJETIVO")
		return
	_de = j
	activa = true
	recarga = espera
	_t = 0.0
	_hecho = false
	_cambio = false
	_a_quien = b
	_de_sitio = j.global_position
	_a_sitio = b.global_position
	cartas = AzarCambiazo.new()
	cartas.uno = j
	cartas.otro = b
	cartas.position = j.global_position
	j.get_parent().add_child(cartas)
	var d := b.global_position - j.global_position
	d.y = 0.0
	_vuelve(j, d, 0.3)
	j.gesto("lanza")
	_guinada = j.camara.guinada
	_guia = Node3D.new()
	_guia.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_guia.position = _de_sitio
	j.get_parent().add_child(_guia)
	j.camara.objetivo = _guia
	_retira(j, _lejania(j, d.length()), GIRA_A)
	var v := j.get_viewport().get_visible_rect().size
	if v.x >= v.y:
		j.camara.lado = LADEA


## Metros que hay que retirar la camara para que, vistos de lado, quepan los dos
static func _lejania(j: Jugador, entre: float) -> float:
	var pide := (entre * 0.5 + 2.2) / tan(j.camara.medio_ancho())
	var v := j.get_viewport().get_visible_rect().size
	var falta := pide - j.camara.distancia if v.x >= v.y else (pide - j.camara.distancia * 1.25) / 2.05
	return clampf(falta, 2.4, 7.0)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	if not _hecho:
		_de_sitio = j.global_position
		if is_instance_valid(_a_quien):
			_a_sitio = _a_quien.global_position
		if _t >= AzarCambiazo.TAPA:
			_hecho = true
			_cambia(j)
	_gira(j)
	if _t >= (GIRA_A if _cambio or not _hecho else AzarCambiazo.TAPA + VUELVE):
		_acaba()


func _puede(j: Jugador) -> bool:
	var b := _a_quien
	if not is_instance_valid(b) or not b.en_pie() or b.intocable or b.preso or b.aplomo <= 0.0 or j.preso or not j.en_pie():
		return false
	return Barrera.detiene(j.get_tree(), j.pecho(), b.pecho(), 0.0, j) == null


func _cambia(j: Jugador) -> void:
	if not _puede(j):
		j.avisa("NO SALE")
		return
	_cambio = true
	var b := _a_quien
	j.intocable = true
	for par: Array in [[j, _a_sitio], [b, _de_sitio]]:
		var e: Luchador = par[0]
		e.global_position = par[1]
		e.empuje = Vector3.ZERO
		e.velocity = Vector3.ZERO
		e.reset_physics_interpolation()
	# el rival, de espaldas; el, mirandolo
	var d := _de_sitio - _a_sitio
	var mira := atan2(d.x, d.z)
	if b is Jugador:
		(b as Jugador).rumbo = mira
	b.rotation.y = mira
	b.aturde(AzarCambiazo.VUELTA + ATURDE)
	j.rumbo = mira
	j.rotation.y = mira
	j.rapidez = 0.0
	_vuelve(j, d, GIRA_A - _t + 0.15)
	Efectos.aro(j.get_parent(), _de_sitio + Vector3.UP * 0.02, 1.5, AzarPiezas.NEGRO, 0.4, 0.3)
	Efectos.aro(j.get_parent(), _a_sitio + Vector3.UP * 0.02, 1.5, AzarPiezas.ROJO, 0.4, 0.3)
	j.camara.sacude(0.02)


## La camara va de un sitio al otro por fuera, mirando siempre hacia los dos, y acaba detras de el con el rival delante
func _gira(j: Jugador) -> void:
	var k := smoothstep(0.0, 1.0, (_t - GIRA_DE) / (GIRA_A - GIRA_DE))
	if _hecho and not _cambio:   # no ha salido: vuelve por donde iba
		k = smoothstep(0.0, 1.0, (AzarCambiazo.TAPA - GIRA_DE) / (GIRA_A - GIRA_DE)) * (1.0 - smoothstep(0.0, 1.0, (_t - AzarCambiazo.TAPA) / VUELVE))
	if is_instance_valid(_guia):
		_guia.global_position = _de_sitio.lerp(_a_sitio, k)
	j.camara.guinada = _guinada + PI * k


func _acaba() -> void:
	activa = false
	_a_quien = null
	cartas = null
	if not is_instance_valid(_de):
		return
	if _cambio:
		_cambio = false
		_de.intocable = false
	if is_equal_approx(_de.camara.lado, LADEA):
		_de.camara.lado = 0.0
	if _guia != null:
		if is_instance_valid(_guia):
			if _de.camara.objetivo == _guia:
				_de.camara.objetivo = _de
			_guia.queue_free()
		_guia = null


func deja() -> void:
	super()
	if activa:
		_acaba()


func paso() -> float:
	return 0.4


## Mientras las cartas giran, los dos estan clavados
func mueve(_quien: Luchador, v: Vector3, _dt: float) -> Vector3:
	return Vector3(0.0, v.y, 0.0) if _cambio else v


func muestra(padre: Node3D) -> void:
	AzarCambiazo.muestra(padre)


## Dos cartas y dos flechas que las cruzan
func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var g := maxf(3.0, r * 0.11)
	lienzo.draw_rect(Rect2(c + Vector2(-0.95, -0.42) * r, Vector2(0.62, 0.90) * r), col, false, g)
	lienzo.draw_rect(Rect2(c + Vector2(0.33, -0.42) * r, Vector2(0.62, 0.90) * r), col)
	for k: float in [-1.0, 1.0]:
		var o := c + Vector2(0.0, 0.02 * r)
		var a0 := -PI * 0.5 - 0.75 if k > 0.0 else PI * 0.5 - 0.75
		lienzo.draw_arc(o, r * 0.92, a0, a0 + 1.35, 14, col, g, true)
		var p := o + Vector2.from_angle(a0 + 1.42) * r * 0.92
		var t := Vector2.from_angle(a0 + 1.42 + PI * 0.5)
		lienzo.draw_colored_polygon(PackedVector2Array([p + t * r * 0.30, p + t.orthogonal() * r * 0.22, p - t.orthogonal() * r * 0.22]), col)
	return true
