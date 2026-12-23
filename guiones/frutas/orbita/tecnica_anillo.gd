class_name TecnicaAnillo
extends Tecnica
## Anillo: mientras se mantiene pulsado, un anillo de rocas para lo que llega. Al soltar sale despedido. Si se lo rompen antes, se acaba.

const ESPERA := 8.0
const PASO := 0.75

var anillo: AnilloOrbita
var _j: Jugador


func _init() -> void:
	super("anillo", "Anillo")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	_j = quien as Jugador
	activa = true
	anillo = AnilloOrbita.new()
	anillo.duenno = quien
	anillo.position = quien.global_position
	quien.get_parent().add_child(anillo)
	_j.postura(true, 3.1, "invoca")
	_j.camara.sacude(0.015, 0.2)


func suelta(quien: Luchador) -> void:
	if not activa:
		return
	if is_instance_valid(anillo):
		anillo.lanza()
		(quien as Jugador).gesto("lanza")
	_acaba(quien as Jugador)


func _acaba(j: Jugador) -> void:
	activa = false
	recarga = ESPERA
	anillo = null
	j.postura(false)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if activa and (not is_instance_valid(anillo) or anillo.hace == AnilloOrbita.ROTO):
		(quien as Jugador).avisa("¡ROTO!")
		_acaba(quien as Jugador)


func deja() -> void:
	if activa:
		if is_instance_valid(anillo):
			anillo.rompe()
		_acaba(_j)


func paso() -> float:
	return PASO


func muestra(padre: Node3D) -> void:
	AnilloOrbita.muestra(padre)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var g := maxf(3.0, r * 0.13)
	# el planeta y su anillo, que pasa por delante y por detras, con unas rocas encima
	lienzo.draw_circle(c, r * 0.56, col)
	var en := func(a: float, k := 1.0) -> Vector2: return c + Vector2(cos(a) * r * 1.18 * k, sin(a) * r * 0.42 * k).rotated(-0.36)
	var delante := PackedVector2Array()
	var detras := PackedVector2Array()
	for i in 21:
		delante.append(en.call(-0.30 + (PI + 0.60) * i / 20.0))
		detras.append(en.call(PI + 0.30 + (PI - 0.60) * i / 20.0))
	lienzo.draw_polyline(detras.slice(0, 7), col, g, true)
	lienzo.draw_polyline(detras.slice(14), col, g, true)
	# un filo del color del boton lo separa del planeta
	lienzo.draw_polyline(delante, FrutaOrbita.FICHA[2] if activa else FrutaOrbita.FICHA[1], g * 2.6, true)
	lienzo.draw_polyline(delante, col, g * 1.25, true)
	for q: Array in [[0.25, 0.17], [1.35, 0.13], [2.55, 0.18], [3.45, 0.12]]:
		lienzo.draw_circle(en.call(q[0]), r * q[1], col)
	return true
