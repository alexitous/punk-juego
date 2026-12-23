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
	var g := maxf(3.0, r * 0.11)
	# el planeta y su anillo de rocas, que pasa por delante y por detras
	lienzo.draw_circle(c, r * 0.44, col)
	for i in 14:
		var a := TAU * i / 14.0
		var p := c + Vector2(cos(a) * r * 1.08, sin(a) * r * 0.40).rotated(-0.32)
		if sin(a) < 0.0 and absf(cos(a)) < 0.45:   # detras del planeta
			continue
		lienzo.draw_circle(p, g * (1.25 if i % 3 == 0 else 0.85), col)
	return true
