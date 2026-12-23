class_name TecnicaJaque
extends Tecnica
## Jaque mate: abre el tablero bajo el rival y deja que caigan las tres piezas. El queda libre enseguida.

const ESPERA := 16.0
const ALCANCE := 13.0
const SALE := 0.22             ## segundos de gesto antes de que se abra el tablero
const LIBRE := 0.60
const AL_FRENTE := 6.5         ## metros a los que lo abre si no hay nadie

var _t := 0.0
var _dado := false
var _j: Jugador


func _init() -> void:
	super("jaque", "Jaque mate")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	_j = j
	activa = true
	_t = 0.0
	_dado = false
	recarga = ESPERA
	_mira(j)
	j.postura(true, 2.6, "invoca")


func _mira(j: Jugador) -> void:
	var d := GambitoMano.hacia(j, ALCANCE, 60.0)
	j.apunta = atan2(d.x, d.z)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	if not _dado:
		_mira(j)
		if _t >= SALE:
			_dado = true
			var e := j.blanco(ALCANCE)
			GambitoJaque.lanza(j, e, e.global_position if e != null else j.global_position + GambitoMano.frente(j) * AL_FRENTE)
			j.camara.sacude(0.03, 0.25)
	if _t >= LIBRE:
		_acaba(j)


func _acaba(j: Jugador) -> void:
	activa = false
	j.apunta = NAN
	j.postura(false)


func deja() -> void:
	if activa and is_instance_valid(_j):
		_acaba(_j)


func paso() -> float:
	return 0.2


func muestra(padre: Node3D) -> void:
	padre.add_child(GambitoPieza.crea("dama"))


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# la dama sobre su casilla
	var g := maxf(3.0, r * 0.11)
	var pie := c + Vector2(0.0, r * 0.86)
	lienzo.draw_colored_polygon(PackedVector2Array([pie + Vector2(-r * 1.06, 0.0), pie + Vector2(0.0, -r * 0.42), pie + Vector2(r * 1.06, 0.0), pie + Vector2(0.0, r * 0.42)]), Color(col, col.a * 0.45))
	lienzo.draw_polyline(PackedVector2Array([pie + Vector2(-r * 1.06, 0.0), pie + Vector2(0.0, -r * 0.42), pie + Vector2(r * 1.06, 0.0), pie + Vector2(0.0, r * 0.42), pie + Vector2(-r * 1.06, 0.0)]), col, g * 0.7, true)
	GambitoTalla.dibuja(lienzo, "dama", c + Vector2(0.0, -r * 0.16), r * 1.06, col, GambitoMano.calado(activa))
	return true
