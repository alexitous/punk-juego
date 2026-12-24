class_name TecnicaFulgor
extends Tecnica
## Lanza de luz recta que atraviesa a todos los que pille en 14 m. Se repite andando; la tercera seguida es mas gruesa y empuja.

const ALCANCE := 14.0
const DANO := 12.0
const DANO_GRUESA := 20.0
const CADA := 0.40            ## segundos entre lanzas
const ANUNCIA := 0.10         ## el eclipse que se enciende en la mano antes de soltarla
const SEGUIDAS := 3           ## cada cuantas sale la gruesa
const OLVIDA := 1.1           ## con esta pausa la cuenta vuelve a empezar
const ANCHO := 0.36
const ANCHO_GRUESA := 0.78
const ALCANZA := 0.24         ## metros a cada lado, ademas de lo que ocupe el rival
const ALCANZA_GRUESA := 0.50
const EMPUJE := 1.4
const EMPUJE_GRUESA := 5.5

var seguidas := 0             ## lanzas encadenadas; en la tercera sale la gruesa
var ultimo_fin := Vector3.ZERO
var _t := 99.0
var _pide := false            ## un toque durante la espera vale para la siguiente
var _dado := false
var _brazo := false
var _angulo := NAN
var _blanco: Luchador
var _j: Jugador
var _hilo := -1               ## numero de la lanza que sale de la mano
var _lumbre := -1             ## y del disco que la anuncia
var _ficha: Choque.Ataque


func _init() -> void:
	super("fulgor", "Fulgor")


func puede() -> bool:
	return lista


func gruesa() -> bool:
	return seguidas == SEGUIDAS


func pulsa(quien: Luchador) -> void:
	if activa or _t < CADA:
		_pide = true
	else:
		_dispara(quien as Jugador)


func _dispara(j: Jugador) -> void:
	_j = j
	seguidas = seguidas % SEGUIDAS + 1 if _t < OLVIDA else 1
	_t = 0.0
	_pide = false
	_dado = false
	activa = true
	_brazo = true
	_hilo = -1
	_blanco = j.blanco(ALCANCE)
	_ficha = Choque.nuevo(j, "fulgor", Callable(), Choque.RAYO)
	_apunta(j)
	j.postura(true, 0.0, "apunta")
	var m := _boca(j)
	_lumbre = EclipseRayos.de(j.get_parent()).rayo(m, m, 0.0, 0.0, 0.0, ANUNCIA + 0.22, 0.30 if gruesa() else 0.19)


func _apunta(j: Jugador) -> void:
	var d := _blanco.global_position - j.global_position if is_instance_valid(_blanco) else EclipseComun.frente(j)
	_angulo = atan2(d.x, d.z)
	j.apunta = _angulo


## Sale de un eclipse pequeno que flota sobre su hombro derecho: desde la mano, de espaldas a la camara, la taparia el propio cuerpo
func _boca(j: Jugador) -> Vector3:
	var va := Vector3(sin(_angulo), 0.0, cos(_angulo))
	return j.global_position + va.cross(Vector3.UP) * 0.62 + va * 0.30 + Vector3.UP * (j.alto - 0.02)


## Punta de la lanza si nada la para. Va al pecho del rival y sigue de largo, sin meterse en el suelo
func _punta(a: Vector3) -> Vector3:
	var dir := EclipseComun.frente(_j)
	if is_instance_valid(_blanco):
		dir = (_blanco.pecho() - a).normalized()
	var fin := a + dir * ALCANCE
	fin.y = maxf(fin.y, 0.45) if absf(dir.y) < 0.35 else fin.y
	return fin


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	_t += dt
	var j := quien as Jugador
	var otra := j.repertorio.en_marcha()
	if activa:
		_apunta(j)
		if _t < ANUNCIA + 0.2:
			var m := _boca(j)
			EclipseRayos.de(j.get_parent()).ajusta(_lumbre, m, m)
		if not _dado:   # con el brazo en alto ya cuenta contra golpes y otros rayos
			var de := _boca(j)
			_ficha.tramo(de, _punta(de), ALCANZA)
		if not _dado and _t >= ANUNCIA:
			_dado = true
			_suelta(j)
		elif _dado and _t >= ANUNCIA + 0.12:
			activa = false
	if _hilo >= 0 and _t < ANUNCIA + 0.2:
		EclipseRayos.de(j.get_parent()).ajusta(_hilo, _boca(j), ultimo_fin)
	if _pide and _t >= CADA:
		_pide = false
		if otra == null or otra == self:
			_dispara(j)
	if _brazo and (_t > CADA + 0.22 or (otra != null and otra != self)):
		_baja(otra == null)


## Deja la mirada libre y, si otra habilidad no ha puesto ya la suya, tambien la postura
func _baja(brazo: bool) -> void:
	_brazo = false
	if _j.apunta == _angulo:
		_j.apunta = NAN
	if brazo:
		_j.postura(false)


## Cambio de fruta con el brazo aun levantado
func deja() -> void:
	if _brazo and is_instance_valid(_j):
		_baja(true)


func _suelta(j: Jugador) -> void:
	var g := gruesa()
	var a := _boca(j)
	var rayos := EclipseRayos.de(j.get_parent())
	var fin := EclipseComun.llega(j, a, _punta(a), 0.05, 1.4 if g else 1.0, _ficha)
	_ficha.tramo(a, fin, ALCANZA)
	if not _ficha.ahora():
		fin = _ficha.corte
	_ficha.vivo = false
	ultimo_fin = fin
	var dir := EclipseComun.llano(fin - a)
	var dados := 0
	for e in EclipseComun.cerca(j, j.global_position, ALCANCE + 2.0):
		var r := EclipseComun.roza(e, a, fin)
		var alto := lerpf(a.y, fin.y, clampf(Vector2(r.x - a.x, r.z - a.z).length() / maxf(dir.length(), 0.01), 0.0, 1.0))
		if r.y > e.radio + (ALCANZA_GRUESA if g else ALCANZA) or alto < e.global_position.y - 0.3 or alto > e.global_position.y + e.alto + 0.4:
			continue
		dados += 1
		e.recibe(EclipseComun.dano(j, DANO_GRUESA if g else DANO), dir, EMPUJE_GRUESA if g else EMPUJE)
		rayos.destello(Vector3(e.global_position.x, alto, e.global_position.z), 0.85 if g else 0.55, 0.34 if g else 0.26)
	j.camara.sacude((0.05 if g else 0.02) if dados > 0 else 0.012, 0.25)
	_hilo = rayos.rayo(a, fin, ANCHO_GRUESA if g else ANCHO, float(g), 0.0 if dados > 0 else (0.5 if g else 0.32), 0.42 if g else EclipseRayos.DURA)


func muestra(padre: Node3D) -> void:
	EclipseRayos.muestra(padre)


func cara() -> Variant:
	return seguidas == SEGUIDAS - 1 and _t < OLVIDA


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# un sol pequeno que suelta una lanza; cuando toca la gruesa, crece y se enciende
	var toca := seguidas == SEGUIDAS - 1 and _t < OLVIDA
	var tono := Color(EclipseComun.ORO, col.a) if toca and not activa else col
	var k := r * (1.12 if toca else 1.0)
	var o := c + Vector2(-k * 0.46, k * 0.46)
	lienzo.draw_arc(o, k * 0.30, 0.0, TAU, 28, tono, k * 0.17, true)
	EclipseComun.astro(lienzo, o, k * 0.44, 10, k * 0.20, tono)
	var d := Vector2(1.0, -1.0).normalized()
	var n := d.orthogonal()
	lienzo.draw_colored_polygon(PackedVector2Array([o + d * k * 0.52, o + d * k * 0.86 + n * k * 0.22, o + d * k * 2.06, o + d * k * 0.86 - n * k * 0.22]), tono)
	return true
