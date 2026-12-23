class_name TecnicaEnhebra
extends Tecnica
## Enhebrado: lanza la aguja con el hilo detras y cose al primero que toca: al suelo o, si tiene a otro rival cerca, el uno al otro.
## El vuelo es de HilvanLanzada y lo que dura cosido, de HilvanCostura.

const ACIERTA := 8.0           ## segundos de recarga si cose a alguien
const FALLA := 4.0
const PASO := 0.35

var aguja: HilvanLanzada


func _init() -> void:
	super("enhebra", "Enhebrado")
	espera = ACIERTA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	aguja = HilvanLanzada.new()
	aguja.quien = j
	aguja.blanco = j.blanco(HilvanLanzada.ALCANCE + 0.5)
	j.get_parent().add_child(aguja)
	j.gesto("lanza")


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa or (is_instance_valid(aguja) and not aguja.libre):
		return
	activa = false
	espera = ACIERTA if is_instance_valid(aguja) and aguja.acierto else FALLA
	recarga = espera
	(quien as Jugador).apunta = NAN
	aguja = null


func paso() -> float:
	return PASO


func muestra(padre: Node3D) -> void:
	padre.add_child(HilvanPiezas.pieza(HilvanPiezas.aguja(), 0.0040))


## Dos rivales atados por la cintura con el mismo hilo
func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var g := maxf(3.0, r * 0.13)
	for s: float in [-1.0, 1.0]:
		var o := c + Vector2(r * 0.66 * s, 0.0)
		lienzo.draw_circle(o + Vector2(0.0, -r * 0.62), r * 0.22, col)
		lienzo.draw_line(o + Vector2(0.0, -r * 0.30), o + Vector2(0.0, r * 0.88), col, r * 0.30, true)
	var p := PackedVector2Array()
	for i in 21:
		var u := i / 20.0
		p.append(c + Vector2(lerpf(-1.0, 1.0, u), 0.22 + 0.20 * sin(u * TAU * 1.5)) * r * Vector2(1.05, 1.0))
	lienzo.draw_polyline(p, Color(0.06, 0.05, 0.06, col.a), g * 2.1, true)
	lienzo.draw_polyline(p, col, g * 1.2, true)
	return true
