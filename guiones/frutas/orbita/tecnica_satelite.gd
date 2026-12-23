class_name TecnicaSatelite
extends Tecnica
## Satelite: tres lunas dan vueltas a su alrededor mientras lleva la fruta. Cada toque manda una contra el rival, en arco, y vuelve.

const CADA := 0.22
const SALE := 0.05             ## del toque a que sale
const MIRA := 0.42             ## segundos que sigue vuelto hacia el blanco
const ALCANCE := 10.0
const SIN_BLANCO := 6.5        ## hasta donde llega si no hay nadie

var lunas: LunasOrbita
var _t := -1.0
var _mira := 0.0
var _angulo := NAN
var _otra := false
var _j: Jugador


func _init() -> void:
	super("satelite", "Satélite")
	espera = CADA


func puede() -> bool:
	return lista   # un toque sin lunas libres deja preparada la siguiente


func pulsa(quien: Luchador) -> void:
	if _t >= 0.0 or recarga > 0.0 or not _lista():
		_otra = true
	else:
		_empieza(quien as Jugador)


func _lista() -> bool:
	return _hay() and lunas.hay_libre()


func _hay() -> bool:
	return is_instance_valid(lunas) and not lunas.is_queued_for_deletion() and not lunas.yendose()


func _empieza(j: Jugador) -> void:
	activa = true
	recarga = espera
	_t = 0.0
	_otra = false
	var b := j.blanco(ALCANCE)
	var d := b.global_position - j.global_position if b != null else PiezasOrbita.frente(j)
	_angulo = PiezasOrbita.mira(j, atan2(d.x, d.z))
	_mira = MIRA
	j.gesto("lanza")


## Las lunas estan siempre que lleve la fruta puesta y este en pie
func _ten_lunas(j: Jugador) -> void:
	if j.en_pie():
		if not _hay():
			lunas = LunasOrbita.pon(j)
		lunas.guarda(j.repertorio.modo != Repertorio.Modo.FRUTA)
	elif _hay():
		lunas.deshace()


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	var j := quien as Jugador
	_j = j
	_ten_lunas(j)
	if _mira > 0.0:
		_mira -= dt
		if _mira <= 0.0:
			PiezasOrbita.deja_de_mirar(j, _angulo)
	if _t >= 0.0:
		_t += dt
		if _t >= SALE:
			_t = -1.0
			activa = false
			_lanza(j)
	elif _otra and recarga <= 0.0 and _lista():
		_otra = false
		if j.repertorio.en_marcha() == null and j.puede_actuar():
			_empieza(j)


func _lanza(j: Jugador) -> void:
	if not _lista():
		return
	var b := j.blanco(ALCANCE)
	lunas.lanza(b, b.pecho() if b != null else j.global_position + PiezasOrbita.frente(j) * SIN_BLANCO + Vector3.UP * 1.1)


func deja() -> void:
	if _hay():
		lunas.deshace()
	if _mira > 0.0:
		_mira = 0.0
		PiezasOrbita.deja_de_mirar(_j, _angulo)


func muestra(padre: Node3D) -> void:
	LunasOrbita.muestra(padre)
	TrozosOrbita.lanza(padre, [[padre.global_position, Vector3.ZERO, 1.0, PiezasOrbita.DE_CREMA, 0.0]], 9.0).set_process(false)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var g := maxf(3.0, r * 0.12)
	lienzo.draw_circle(c, r * 0.36, col)
	# la orbita, abierta por donde pasa la luna
	var p := PackedVector2Array()
	for i in 33:
		var a := TAU * (0.06 + 0.86 * i / 32.0)
		p.append(c + Vector2(cos(a) * r * 1.02, sin(a) * r * 0.46).rotated(-0.45))
	lienzo.draw_polyline(p, col, g, true)
	var luna := c + Vector2(r * 1.02, 0.0).rotated(-0.45)
	lienzo.draw_circle(luna, r * 0.24, col)
	# las que tiene a mano: un punto por luna, debajo
	if _hay():
		for u in lunas.todas:
			var q := c + Vector2(r * 0.42 * (u.i - 1), r * 1.02)
			if u.hace == LunasOrbita.GIRANDO and u.crece > 0.85:
				lienzo.draw_circle(q, r * 0.11, col)
			else:
				lienzo.draw_arc(q, r * 0.09, 0.0, TAU, 14, Color(col, col.a * 0.55), g * 0.4, true)
	return true
