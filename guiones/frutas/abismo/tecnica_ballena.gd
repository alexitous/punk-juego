class_name TecnicaBallena
extends Tecnica
## Ballena: un toque. Una sombra enorme crece bajo el rival, sale la ballena y cae de costado encima. Lo mas fuerte de la fruta.

const ALCANCE := 13.0
const RECARGA := 18.0
const DELANTE := 7.0           ## sin nadie a quien apuntar, sale ahi
const ALZA := 0.80             ## segundos con los brazos en alto; despues puede hacer otra cosa

var ballena: AbismoBallena
var _t := 0.0
var _angulo := NAN


func _init() -> void:
	super("ballena", "Ballena")
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	recarga = espera
	_t = 0.0
	var frente := Vector3(-sin(j.camara.guinada), 0.0, -cos(j.camara.guinada))
	var e := j.blanco(ALCANCE)
	var donde := e.global_position if e != null else j.global_position + frente * DELANTE
	var d := donde - j.global_position
	_angulo = atan2(d.x, d.z) if Vector2(d.x, d.z).length() > 0.2 else j.rumbo
	j.apunta = _angulo
	ballena = AbismoBallena.new()
	ballena.quien = j
	ballena.blanco = e
	ballena.position = Vector3(donde.x, 0.0, donde.z)
	j.postura(true, 1.0, "invoca")
	j.get_parent().add_child(ballena)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	if _t >= ALZA:
		_baja(quien as Jugador)


func _baja(j: Jugador) -> void:
	activa = false
	j.postura(false)
	if j.apunta == _angulo:
		j.apunta = NAN


func paso() -> float:
	return 0.35


func muestra(padre: Node3D) -> void:
	AbismoBallena.muestra(padre)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# ballena saliendo del agua, de perfil: morro arriba, aleta abierta y dos olas
	var p := PackedVector2Array()
	for q: Vector2 in [Vector2(-0.42, 0.62), Vector2(-0.58, 0.20), Vector2(-0.56, -0.26), Vector2(-0.36, -0.72), Vector2(-0.02, -1.02), Vector2(0.26, -1.00), Vector2(0.42, -0.74),
			Vector2(0.46, -0.30), Vector2(0.40, 0.14), Vector2(0.26, 0.62)]:
		p.append(c + r * q)
	l.draw_colored_polygon(p, col)
	l.draw_colored_polygon(PackedVector2Array([c + r * Vector2(0.40, -0.20), c + r * Vector2(0.86, -0.06), c + r * Vector2(1.10, 0.34), c + r * Vector2(0.70, 0.26), c + r * Vector2(0.34, 0.14)]), col)
	l.draw_colored_polygon(PackedVector2Array([c + r * Vector2(-0.50, -0.10), c + r * Vector2(-0.92, 0.02), c + r * Vector2(-1.06, 0.36), c + r * Vector2(-0.52, 0.22)]), col)
	for k in 2:
		var ola := PackedVector2Array()
		for i in 17:
			var u := i / 16.0
			ola.append(c + r * Vector2(lerpf(-1.10, 1.10, u), 0.72 + 0.26 * k - 0.10 * absf(sin(u * PI * 3.0 + k * PI * 0.5))))
		l.draw_polyline(ola, col, maxf(3.0, r * 0.15), true)
	return true
