class_name TecnicaBote
extends AzarTecnica
## Bote: un toque y le cae al lado una tragaperras; baja la palanca y ya puede irse a otra cosa mientras los rodillos se paran.

const LIBRE := 0.62          ## lo que esta ocupado con la palanca
const ALEJA := 2.2           ## la camara se retira para que quepa

var _t := 0.0


func _init() -> void:
	super("bote", "Bote")
	espera = 14.0


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	recarga = espera
	_t = 0.0
	var b := j.blanco(AzarBote.ALCANCE)
	var d := AzarPiezas.frente(j, AzarBote.ALCANCE)
	_vuelve(j, d, LIBRE)
	j.gesto("tira")
	var m := AzarBote.lanza(j, b, d)
	_retira(j, ALEJA, m._acaba - 0.4)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	if _t >= LIBRE:
		activa = false
		(quien as Jugador).deja_gesto("tira")


func paso() -> float:
	return 0.3


func muestra(padre: Node3D) -> void:
	AzarBote.muestra(padre)


## Tragaperras de frente: mueble, tres rodillos y la palanca
func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var g := maxf(3.0, r * 0.11)
	lienzo.draw_arc(c + Vector2(-0.12, -0.42) * r, r * 0.72, PI, TAU, 20, col, g, true)
	lienzo.draw_rect(Rect2(c + Vector2(-0.84, -0.42) * r, Vector2(1.44, 1.32) * r), col, false, g)
	for i in 3:
		lienzo.draw_rect(Rect2(c + Vector2(-0.66 + 0.385 * i, -0.24) * r, Vector2(0.31, 0.52) * r), col)
	lienzo.draw_line(c + Vector2(-0.55, 0.62) * r, c + Vector2(0.31, 0.62) * r, col, g * 1.3, true)
	lienzo.draw_polyline(PackedVector2Array([c + Vector2(0.62, 0.30) * r, c + Vector2(0.94, 0.30) * r, c + Vector2(0.94, -0.42) * r]), col, g, true)
	lienzo.draw_circle(c + Vector2(0.94, -0.56) * r, r * 0.17, col)
	return true
