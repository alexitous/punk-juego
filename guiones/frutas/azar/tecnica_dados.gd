class_name TecnicaDados
extends AzarTecnica
## Dados: un toque y sale rodando un dado de marfil. Pega lo que diga la cara que ensenna al caer.

const SALE := 0.10           ## del toque a que lo suelta la mano
const LIBRE := 0.30          ## y a que ya puede lanzar otra cosa

var _t := 0.0
var _hecho := false


func _init() -> void:
	super("dados", "Dados")
	espera = 1.2


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	recarga = espera
	_t = 0.0
	_hecho = false
	_vuelve(j, AzarPiezas.frente(j, AzarDado.ALCANCE + 2.0))
	j.gesto("lanza")


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	if not _hecho and _t >= SALE:
		_hecho = true
		var j := quien as Jugador
		var d := AzarPiezas.frente(j, AzarDado.ALCANCE + 2.0)
		_vuelve(j, d)
		# sale por su derecha, para que no lo tape el, y va recto hacia el rival
		var desde := AzarPiezas.sale(j, j.global_position + d * 0.55 + d.cross(Vector3.UP) * 0.65 + Vector3.UP * 0.5) - Vector3.UP * 0.5
		var b := j.blanco(AzarDado.ALCANCE + 2.0)
		if b != null:
			var a := b.global_position + b.velocity * 0.12 - desde
			a.y = 0.0
			d = a.normalized() if a.length() > 0.3 else d
		AzarDado.lanza(j, desde, d)
	if _t >= LIBRE:
		activa = false


func paso() -> float:
	return 0.6


func muestra(padre: Node3D) -> void:
	AzarDado.muestra(padre)


## Dado en perspectiva: tres caras con sus puntos
func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var g := maxf(3.0, r * 0.11)
	var fuera := PackedVector2Array()
	for p: Vector2 in [Vector2(0.0, -1.0), Vector2(0.88, -0.52), Vector2(0.88, 0.48), Vector2(0.0, 0.98), Vector2(-0.88, 0.48), Vector2(-0.88, -0.52), Vector2(0.0, -1.0)]:
		fuera.append(c + p * r)
	lienzo.draw_polyline(fuera, col, g, true)
	for p: Vector2 in [Vector2(-0.88, -0.52), Vector2(0.88, -0.52), Vector2(0.0, 0.98)]:
		lienzo.draw_line(c, c + p * r, col, g, true)
	for p: Vector2 in [Vector2(0.0, -0.51), Vector2(-0.62, 0.02), Vector2(-0.26, 0.44), Vector2(0.44, 0.23)]:
		lienzo.draw_circle(c + p * r, r * 0.14, col)
	return true
