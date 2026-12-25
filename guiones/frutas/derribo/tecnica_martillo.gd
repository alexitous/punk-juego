class_name TecnicaMartillo
extends MoldeManten
## Martillo: un martillo neumatico entre las manos. Cada tres decimas, un golpe que agrieta el suelo alrededor; cada dos, saca un trozo.

const CADA := 0.30
const RADIO := 2.6
const DANO := 4.0
const EMPUJE := 0.5
const FRENA := 0.55
const DELANTE := 0.58

var _pieza: MeshInstance3D
var _van := 0
var _tic := 0.0
var _ficha: Choque.Ataque


func _init() -> void:
	super("martillo", "Martillo")
	espera = 7.0
	dura = 2.4
	minimo = 0.32
	anda = 0.34
	postura = "empuja"
	aleja = 1.2


func _empieza(j: Jugador) -> void:
	_van = 0
	_tic = 0.14
	DerriboCascote.de(j)
	_pieza = ComunMalla.pieza(DerriboPiezas.martillo(), 0.0055)
	_pieza.position = Vector3(0.0, 0.0, DELANTE)
	_pieza.scale = Vector3.ONE * 0.01
	j.add_child(_pieza)


func _mantiene(j: Jugador, dt: float) -> void:
	if is_instance_valid(_pieza):
		_pieza.scale = Vector3.ONE * maxf(0.01, 1.12 * Comun.brinca(t / 0.14, 0.2))
		_pieza.position = Vector3(0.012 * sin(t * 83.0), 0.07 * absf(sin(t * 47.0)), DELANTE)
	_tic -= dt
	if _tic <= 0.0:
		_tic += CADA
		_golpe(j)


func _golpe(j: Jugador) -> void:
	_van += 1
	var p := Comun.llano(j.global_position) + j.global_basis.z * DELANTE
	_ficha = Choque.nuevo(j, "martillo", func(_q: Vector3, _x: Choque.Ataque) -> void: pass, Choque.GOLPE)
	_ficha.disco(p, RADIO, 1.2)
	if not _ficha.ahora():
		return
	Comun.hunde(_ficha, p, RADIO * 0.7, 0.22)
	for e in Comun.rivales(j):
		var d := Comun.llano(e.global_position - p)
		if d.length() > RADIO + e.radio or e.global_position.y > 0.7 or Barrera.detiene(j.get_tree(), Vector3(p.x, 0.5, p.z), e.pecho(), 0.0, j, 1.0, _ficha) != null:
			continue
		e.recibe(roundf(DANO * DerriboCascote.factor(j)), d, EMPUJE)
		e.frena(FRENA, 0.4)
	_ficha.vivo = false
	j.camara.sacude(0.022, 0.16)
	Efectos.aro(j.get_parent(), p + Vector3.UP * 0.02, RADIO, DerriboPiezas.AMARILLO, 0.24, 0.12)
	ComunTrozos.revienta(j.get_parent(), p, "cascote", [DerriboPiezas.PIEDRA, Comun.POLVO], 4, 0.15, 4.0)
	if _van % 2 == 1:
		var g := ComunSuelo.grieta(RADIO * randf_range(0.86, 1.0))
		g.rotation.y = randf() * TAU
		j.get_parent().add_child(g)
		g.global_position = p + Vector3.UP * (ComunSuelo.ALTO + 0.002 * (_van % 5))
		g.despide(1.0)
	else:
		DerriboCascote.de(j).suma(1, p, [DerriboPiezas.PIEDRA])


func _suelta(_j_: Jugador, _bien: bool) -> void:
	if is_instance_valid(_pieza):
		_pieza.queue_free()
	_pieza = null


func muestra(padre: Node3D) -> void:
	padre.add_child(ComunMalla.pieza(DerriboPiezas.martillo()))
	padre.add_child(ComunSuelo.grieta(1.0))


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var hueco := DerriboPiezas.calado(activa)
	l.draw_line(c + r * Vector2(-0.66, -0.80), c + r * Vector2(0.66, -0.80), col, r * 0.24, true)
	l.draw_rect(Rect2(c + r * Vector2(-0.30, -0.80), r * Vector2(0.60, 0.92)), col)
	l.draw_line(c + r * Vector2(-0.30, -0.18), c + r * Vector2(0.30, -0.46), hueco, r * 0.13, true)
	l.draw_line(c + r * Vector2(0.0, 0.10), c + r * Vector2(0.0, 0.62), col, r * 0.18, true)
	l.draw_polyline(PackedVector2Array([c + r * Vector2(-0.98, 0.70), c + r * Vector2(-0.50, 0.90), c + r * Vector2(-0.22, 0.66), c + r * Vector2(0.0, 0.92), c + r * Vector2(0.24, 0.66), c + r * Vector2(0.52, 0.90), c + r * Vector2(0.98, 0.70)]), col, r * 0.12, true)
	reloj(l, c, r, col)
	return true
