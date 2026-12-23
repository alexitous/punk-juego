class_name ZarzaCepo
extends Tecnica
## Cepo: las raices corren por el suelo hasta el enemigo, lo envuelven a el y a los que tenga pegados y los aprietan sin dejarlos moverse.

const ALCANCE := 14.0
const RECARGA := 7.0
const DESDE := 0.30              ## la toma "planta", desde que ya se agacha...
const RITMO := 2.3               ## ...y mas deprisa: la mano llega al suelo en una decima
const SALE := 0.10
const ACABA := 0.55

var raices: ZarzaRaices

var _t := 0.0
var _salido := false
var _blanco: Luchador
var _aviso := 0.0


func _init() -> void:
	super("cepo", "Cepo")
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	var e := j.blanco(ALCANCE, 0.25)
	if e == null or e.preso:
		if _aviso <= 0.0 and j.marcador:
			_aviso = 0.6
			j.marcador.texto(j.global_position + Vector3.UP * (j.alto + 0.2), "SIN OBJETIVO" if e == null else "YA ESTÁ PRESO", Color(0.78, 0.27, 0.16))
		return
	_blanco = e
	activa = true
	recarga = espera
	_t = 0.0
	_salido = false
	var d := e.global_position - j.global_position
	j._encarar = atan2(d.x, d.z)
	ZarzaGesto.lanza(j, "planta", DESDE, RITMO)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	_aviso = maxf(0.0, _aviso - dt)
	if not activa:
		return
	_t += dt
	var j := quien as Jugador
	if not _salido and _t >= SALE:
		_salido = true
		if is_instance_valid(_blanco):
			raices = ZarzaRaices.new()
			raices.quien = j
			raices.blanco = _blanco
			raices.position = j.global_position + j.global_basis.z * 0.55
			j.get_parent().add_child(raices)
			Efectos.humo(j.get_parent(), raices.position + Vector3.UP * 0.08, Color(0.74, 0.66, 0.55), 5, 0.16, 1.8, 0.45)
	if _t >= ACABA:
		activa = false
		ZarzaGesto.deja(j, "planta")


func paso() -> float:
	return 0.0


func muestra(padre: Node3D) -> void:
	ZarzaRaices.muestra(padre)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# una figura con tres vueltas de raiz por delante y las espinas hacia fuera
	var fondo := Color(0.20, 0.42, 0.19) if col.get_luminance() > 0.5 else Color(0.96, 0.58, 0.70)
	l.draw_circle(c + r * Vector2(0.0, -0.74), r * 0.27, col)
	l.draw_colored_polygon(PackedVector2Array([c + r * Vector2(-0.36, -0.42), c + r * Vector2(0.36, -0.42), c + r * Vector2(0.27, 0.92), c + r * Vector2(-0.27, 0.92)]), col)
	for i in 3:
		var y := -0.16 + i * 0.41
		var p := PackedVector2Array()
		for k in 9:
			var u := k / 8.0
			p.append(c + r * Vector2(lerpf(-0.62 - 0.10 * i, 0.62 + 0.10 * i, u), y + 0.15 * sin(u * PI) - 0.10 * u))
		l.draw_polyline(p, fondo, r * 0.34, true)
		l.draw_polyline(p, col, r * 0.17, true)
		for s: float in [-1.0, 1.0]:
			var o: Vector2 = p[0] if s < 0.0 else p[8]
			l.draw_colored_polygon(PackedVector2Array([o + r * Vector2(-s * 0.05, -0.13), o + r * Vector2(s * 0.36, -0.18), o + r * Vector2(-s * 0.02, 0.13)]), col)
	return true
