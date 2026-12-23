class_name TecnicaCampanada
extends Tecnica
## Campanada: plantado, se mantiene para cargar hasta tres campanadas y al soltar suenan seguidas alrededor.

const ALEJA := 3.6           ## la camara se retira para que quepa el reloj
const COLA := 0.30           ## despues de la ultima todavia no se mueve

var reloj: PenduloCampanada
var _queda := -1.0           ## segundos que faltan para acabar, ya sonando
var _rumbo := 0.0


func _init() -> void:
	super("campanada", "Campanada")
	espera = 12.0


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_queda = -1.0
	reloj = PenduloCampanada.new()
	reloj.quien = j
	reloj.position = Vector3(j.global_position.x, maxf(j.global_position.y, 0.0), j.global_position.z)
	reloj.rotation.y = j.camara.guinada   # las doce, hacia donde mira la camara
	j.get_parent().add_child(reloj)
	reloj.campana.connect(func(_i: int) -> void: j.gesto("aterriza"))
	_rumbo = j.rumbo
	j.postura(true, ALEJA, "invoca")


func suelta(quien: Luchador) -> void:
	if not activa or _queda >= 0.0:
		return
	var n := reloj.suena()
	recarga = espera if n > 0 else espera * 0.5
	if n == 0:
		_acaba(quien as Jugador)
	else:
		_queda = PenduloCampanada.CADA * (n - 1) + COLA


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	(quien as Jugador).rumbo = _rumbo   # plantado: el joystick tampoco lo gira
	quien.rotation.y = _rumbo
	if _queda >= 0.0:
		_queda -= dt
		if _queda < 0.0:
			_acaba(quien as Jugador)


func _acaba(j: Jugador) -> void:
	activa = false
	_queda = -1.0
	reloj = null
	j.postura(false)
	j.deja_gesto("aterriza")


func paso() -> float:
	return 0.0


## Plantado: ni anda ni lo empujan
func mueve(_quien: Luchador, v: Vector3, _dt: float) -> Vector3:
	return Vector3(0.0, v.y, 0.0)


func muestra(padre: Node3D) -> void:
	PenduloCampanada.muestra(padre)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var g := maxf(3.0, r * 0.11)
	var p := PackedVector2Array()
	# campana: medio perfil y su espejo
	var perfil := [Vector2(0.0, -0.78), Vector2(0.22, -0.72), Vector2(0.38, -0.50), Vector2(0.44, -0.10), Vector2(0.56, 0.22), Vector2(0.78, 0.42)]
	for q: Vector2 in perfil:
		p.append(c + q * r)
	for i in range(perfil.size() - 1, 0, -1):
		p.append(c + Vector2(-perfil[i].x, perfil[i].y) * r)
	lienzo.draw_colored_polygon(p, col)
	lienzo.draw_circle(c + Vector2(0.0, r * 0.60), r * 0.16, col)
	lienzo.draw_arc(c + Vector2(0.0, -r * 0.84), r * 0.13, 0.0, TAU, 16, col, g * 0.8, true)
	for k: float in [-1.0, 1.0]:   # las ondas, a los lados
		lienzo.draw_arc(c + Vector2(k * r * 0.30, -r * 0.10), r * 0.78, -0.55 if k > 0.0 else PI - 0.55, 0.55 if k > 0.0 else PI + 0.55, 14, Color(col, col.a * 0.85), g * 0.9, true)
	return true
