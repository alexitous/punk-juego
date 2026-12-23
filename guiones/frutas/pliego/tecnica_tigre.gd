class_name TecnicaTigre
extends Tecnica
## Tigre de papel: el suelo se dobla delante de el y se levanta un tigre que ruge y embiste. Mientras se pliega, el levanta los brazos; luego va solo.

const ESPERA := 12.0
const DELANTE := 2.7           ## metros por delante a los que se levanta
const LADO := 1.4              ## y a un lado, para que el no lo tape
const PERFIL := 1.95           ## radianes que se aparta del rival mientras ruge: se le ve de lado y un poco de cara
const LIBRE := 1.12            ## segundos con los brazos en alto
const ALCANCE := 14.0
const ALEJA := 2.6
const APARTA := 0.9            ## metros que la camara se echa a la derecha, para ver embestir por encima del hombro
const SIGUE_VIENDO := 2.3      ## segundos que la camara se queda asi cuando el ya esta libre

var tigre: PliegoTigre
var _t := 0.0
var _dir := Vector3.BACK
var _j: Jugador
var _camara := 0.0             ## segundos que le quedan a la camara abierta


func _init() -> void:
	super("tigre", "Tigre de papel")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	_j = quien as Jugador
	activa = true
	recarga = ESPERA
	_t = 0.0
	_dir = PliegoPapel.frente(_j, ALCANCE)
	_j.apunta = atan2(_dir.x, _dir.z)
	_j.postura(true, ALEJA, "invoca")
	_j.camara.lado = APARTA
	_camara = 0.0
	var derecha := _dir.cross(Vector3.UP)
	var a := _j.global_position + Vector3.UP * 1.0
	var donde := PliegoPapel.hasta_la_pared(_j, a, a + _dir * DELANTE + derecha * LADO, 1.6)
	tigre = PliegoTigre.pliega(_j, donde, _dir, PERFIL)
	_j.camara.sacude(0.02, 0.5)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		if _camara > 0.0:
			_camara -= dt
			if _camara <= 0.0 or _j.repertorio.en_marcha() != null:
				_devuelve_la_camara()
		return
	_t += dt
	if _t >= LIBRE or not is_instance_valid(tigre) or tigre.fase == PliegoTigre.Fase.ROTO:
		_acaba()


func _acaba() -> void:
	activa = false
	tigre = null
	if is_instance_valid(_j):
		_j.apunta = NAN
		_j.postura(false)
		_j.camara.aleja = ALEJA
		_camara = SIGUE_VIENDO


## Solo si sigue como la dejo: otra habilidad puede haberla movido entretanto
func _devuelve_la_camara() -> void:
	_camara = 0.0
	if not is_instance_valid(_j):
		return
	if is_equal_approx(_j.camara.aleja, ALEJA):
		_j.camara.aleja = 0.0
	if is_equal_approx(_j.camara.lado, APARTA):
		_j.camara.lado = 0.0


func deja() -> void:
	if activa:
		_acaba()
	_devuelve_la_camara()


func paso() -> float:
	return 0.15


func muestra(padre: Node3D) -> void:
	PliegoTigre.muestra(padre)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# cara de tigre hecha de dobleces: orejas, rayas, ojos rasgados y colmillos
	var fondo := Color(0.48, 0.13, 0.10) if col.v > 0.5 else Color(0.98, 0.93, 0.80)
	fondo.a = col.a
	for s: float in [-1.0, 1.0]:
		l.draw_colored_polygon(PackedVector2Array([c + Vector2(0.18 * s, -0.60) * r, c + Vector2(0.66 * s, -1.04) * r, c + Vector2(0.74 * s, -0.38) * r]), col)
		l.draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -0.66) * r, c + Vector2(0.72 * s, -0.42) * r, c + Vector2(1.02 * s, 0.22) * r, c + Vector2(0.60 * s, 0.30) * r, c + Vector2(0.52 * s, 0.70) * r, c + Vector2(0.0, 0.86) * r]), Color(col, col.a * (1.0 if s < 0.0 else 0.78)))
		l.draw_colored_polygon(PackedVector2Array([c + Vector2(0.16 * s, 0.06) * r, c + Vector2(0.60 * s, -0.16) * r, c + Vector2(0.50 * s, 0.10) * r]), fondo)
		l.draw_colored_polygon(PackedVector2Array([c + Vector2(0.98 * s, 0.10) * r, c + Vector2(0.92 * s, -0.04) * r, c + Vector2(0.62 * s, 0.14) * r]), fondo)
		l.draw_colored_polygon(PackedVector2Array([c + Vector2(0.14 * s, 0.50) * r, c + Vector2(0.34 * s, 0.46) * r, c + Vector2(0.24 * s, 0.74) * r]), fondo)
	l.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.08, -0.62) * r, c + Vector2(0.08, -0.62) * r, c + Vector2(0.0, -0.22) * r]), fondo)
	l.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.16, 0.26) * r, c + Vector2(0.16, 0.26) * r, c + Vector2(0.0, 0.42) * r]), fondo)
	return true
