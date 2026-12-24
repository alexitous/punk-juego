class_name TecnicaBombarda
extends Tecnica
## Bombarda: de la espalda brota un mortero. Mientras se mantiene pulsado se apunta con un aro en el suelo; al soltar sale la bola.

const HUESO := "spine_03"
const ALCANCE := 17.0            ## hasta aqui busca un blanco
const CERCA := 5.0               ## sin blanco, el aro va de aqui a LEJOS
const LEJOS := 15.0
const AVANZA := 6.5              ## metros por segundo que se aleja el aro
const ANTICIPA := 0.45           ## segundos de la marcha del blanco que adelanta el aro
const MINIMO := 0.35             ## segundos hasta poder disparar: lo que tarda en brotar y agacharse
const CULATAZO := 0.45           ## segundos clavado despues del disparo
const RETROCEDE := 4.2           ## metros por segundo del empujon hacia atras
const RECARGA := 7.0
const ALEJA := 1.9               ## metros que se retira la camara para ver el aro
const LADO := 0.60               ## y los que se aparta a un lado
const MIRA_CAER := 0.9           ## segundos que tarda en volver: hasta ver la explosion

var canon: Canones
var aro: Obus.Aro

var _t := 0.0
var _lejos := CERCA
var _suelto := false             ## ya ha levantado el dedo: dispara en cuanto pueda
var _tras := -1.0                ## segundos desde el disparo
var _camara: CamaraTercera       ## apartada todavia, para ver caer el obus
var _vuelve := 0.0               ## segundos que le faltan para volver a su sitio


func _init() -> void:
	super("bombarda", "Bombarda")


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_camara = null
	_t = 0.0
	_tras = -1.0
	_suelto = false
	_lejos = CERCA
	canon = Canones.mortero()
	j.transforma.pon(HUESO, canon, false)
	j.en_aire(true, "agacha")
	j.camara.aleja = ALEJA
	j.camara.lado = LADO
	aro = Obus.Aro.new()
	aro.position = _meta(j)
	j.get_parent().add_child(aro)
	aro.reset_physics_interpolation()
	_apunta(j, 0.0)


func suelta(_quien: Luchador) -> void:
	_suelto = true


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		if _camara != null:
			_vuelve -= dt
			if _vuelve <= 0.0:
				_devuelve()
		return
	var j := quien as Jugador
	_t += dt
	if _tras >= 0.0:
		_tras += dt
		j.vuelco = -0.20 * sin(PI * clampf(_tras / CULATAZO, 0.0, 1.0))
		if _tras >= CULATAZO:
			_acaba(j)
		return
	_apunta(j, dt)
	if _suelto and _t >= MINIMO:
		_dispara(j)


## Donde tendria que estar el aro: sobre el blanco, un poco adelantado, o al frente y cada vez mas lejos
func _meta(j: Jugador) -> Vector3:
	var b := j.blanco(ALCANCE)
	var p: Vector3
	if b != null:
		p = b.global_position + Vector3(b.velocity.x, 0.0, b.velocity.z) * ANTICIPA
		_lejos = clampf(p.distance_to(j.global_position), CERCA, LEJOS)
	else:
		p = j.global_position + Vector3(-sin(j.camara.guinada), 0.0, -cos(j.camara.guinada)) * _lejos
	return Vector3(p.x, 0.02, p.z)


func _apunta(j: Jugador, dt: float) -> void:
	_lejos = minf(_lejos + AVANZA * dt, LEJOS)
	if dt > 0.0:
		aro.global_position = aro.global_position.lerp(_meta(j), 1.0 - exp(-14.0 * dt))
	var d := aro.global_position - j.global_position
	if Vector2(d.x, d.z).length() > 0.3:
		j.apunta = atan2(d.x, d.z)
	canon.hacia = Obus.tiro(canon.boca.global_position, aro.global_position).normalized()


func _dispara(j: Jugador) -> void:
	_tras = 0.0
	espera = RECARGA
	recarga = RECARGA
	canon.dispara()
	canon.resopla(9)
	Obus.lanza(j.get_parent(), j, canon.boca.global_position, aro)
	aro = null
	j.empuje -= Vector3(sin(j.rumbo), 0.0, cos(j.rumbo)) * RETROCEDE
	j.camara.sacude(0.045, 0.3)


func _acaba(j: Jugador) -> void:
	activa = false
	j.vuelco = 0.0
	j.apunta = NAN
	j.en_aire(false)
	j.transforma.quita(HUESO, canon)
	canon = null
	_camara = j.camara
	_vuelve = MIRA_CAER


## Solo si la camara sigue como la dejo: otra habilidad puede haberla movido entretanto
func _devuelve() -> void:
	if is_instance_valid(_camara):
		if is_equal_approx(_camara.aleja, ALEJA):
			_camara.aleja = 0.0
		if is_equal_approx(_camara.lado, LADO):
			_camara.lado = 0.0
	_camara = null


## Si cambia de fruta antes de que caiga el obus, la devuelve ya. Con un temporizador no valia: al irse la habilidad, no llamaba a nadie
func deja() -> void:
	_devuelve()


## Clavado en el sitio: solo lo mueven los golpes y el culatazo
func paso() -> float:
	return 0.0


func muestra(padre: Node3D) -> void:
	var c := Canones.mortero()
	padre.add_child(c)
	Aspecto.forja(c)
	c.set_process(false)
	var bola := Canones.pieza(Obus.malla())
	Aspecto.forja(bola)
	padre.add_child(bola)
	padre.add_child(Obus.Aro.new())
	var x := Explosion.new()
	padre.add_child(x)
	x.set_process(false)   # si corre el tiempo, el fogonazo se apaga antes de dibujarse
	Explosion.Nube.crea(padre, Vector3.ZERO, 2, 5.5, 0.9, true).bocanada(Vector3.ZERO, Vector3.ZERO, 1.0, 1.0, 0.5)


## Bola con mecha encendida
func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var g := maxf(3.0, r * 0.13)
	var o := c + Vector2(-r * 0.16, r * 0.24)
	lienzo.draw_circle(o, r * 0.66, col)
	var d := Vector2.from_angle(-PI * 0.27)
	var n := d.orthogonal()
	lienzo.draw_colored_polygon(PackedVector2Array([o + d * r * 0.56 + n * r * 0.22, o + d * r * 0.84 + n * r * 0.22, o + d * r * 0.84 - n * r * 0.22, o + d * r * 0.56 - n * r * 0.22]), col)
	lienzo.draw_arc(o + d * r * 0.84 + Vector2(r * 0.30, 0.0), r * 0.30, PI, PI * 1.62, 10, col, g, true)
	var p := o + d * r * 0.84 + Vector2(r * 0.44, -r * 0.30)
	for i in 5:
		var e := Vector2.from_angle(-PI * 0.95 + TAU * i / 7.0)
		lienzo.draw_line(p + e * r * 0.14, p + e * r * 0.38, col, g * 0.8, true)
	return true
