class_name TecnicaPausa
extends Tecnica
## Pausa: congela a un enemigo; lo que le peguen entre tanto le llega junto al acabar. Sin objetivo no gasta la recarga.

const ALCANCE := 14.0
const SALE := 0.07           ## del toque a que se congela
const SUELTA := 0.28         ## a partir de aqui ya se puede lanzar otra cosa

var _t := 0.0
var _a_quien: Luchador
var _hecho := false
var _angulo := NAN


func _init() -> void:
	super("pausa", "Pausa")
	espera = 9.0


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	var b := j.blanco(ALCANCE)
	if b == null:
		if j.marcador:
			j.marcador.texto(j.global_position + Vector3.UP * (j.alto + 0.2), "SIN OBJETIVO", PenduloPiezas.NOCHE)
		return
	activa = true
	recarga = espera
	_t = 0.0
	_hecho = false
	_a_quien = b
	var d := b.global_position - j.global_position
	_angulo = PenduloPiezas.mira(j, atan2(d.x, d.z))
	j.gesto("lanza")


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	if not _hecho and _t >= SALE:
		_hecho = true
		_congela(j)
	if _t >= SUELTA:
		activa = false
		_a_quien = null
		PenduloPiezas.deja_de_mirar(j, _angulo)


func _congela(j: Jugador) -> void:
	if not is_instance_valid(_a_quien) or not _a_quien.en_pie() or _a_quien.intocable:
		recarga = 0.0   # se ha escapado antes de empezar
		return
	if Barrera.detiene(j.get_tree(), j.pecho(), _a_quien.pecho(), 0.0, j) != null:
		return
	var p := PenduloPausa.new()
	p.quien = j
	p.preso = _a_quien
	p.position = _a_quien.global_position
	j.get_parent().add_child(p)
	Efectos.aro(j.get_parent(), _a_quien.global_position, 1.6, PenduloPiezas.AZUL, 0.40, 0.3)
	j.camara.sacude(0.02)


func paso() -> float:
	return 0.6


func muestra(padre: Node3D) -> void:
	PenduloPausa.muestra(padre)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var g := maxf(3.0, r * 0.11)
	lienzo.draw_arc(c, r * 0.98, 0.0, TAU, 44, col, g, true)
	for i in 4:
		var d := Vector2.from_angle(PI / 2.0 * i)
		lienzo.draw_line(c + d * r * 0.72, c + d * r * 0.94, col, g, true)
	for k: float in [-1.0, 1.0]:
		lienzo.draw_rect(Rect2(c + Vector2(k * r * 0.24 - r * 0.13, -r * 0.42), Vector2(r * 0.26, r * 0.84)), col)
	return true
