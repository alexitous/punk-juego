class_name TecnicaPinata
extends Tecnica
## Pinata: tira de una cuerda que no se ve y del cielo baja una estrella de siete picos. Distrae a los rivales y, rota, suelta caramelos que curan a cualquiera.
## El tambien puede romperla: tres soplidos de matasuegras, un canonazo de confeti o un tartazo.

const RECARGA := 12.0
const LEJOS := 3.0               ## metros a los que baja
const LADEA := 20.0              ## grados a un lado: justo delante la taparia el
const SALE := 0.14               ## segundos con el brazo arriba antes de que caiga
const ACABA := 0.46

var pinata: VerbenaPinata

var _t := 0.0
var _salido := false
var _lado := 1.0


func _init() -> void:
	super("pinata", "Piñata")
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	recarga = espera
	_t = 0.0
	_salido = false
	j._encarar = j.camara.guinada + PI
	j.postura(true, 1.4, "invoca")


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	var j := quien as Jugador
	if not _salido and _t >= SALE:
		_salido = true
		_lado = -_lado
		var g := j.camara.guinada + PI
		var lejos := LEJOS
		var e := j.blanco(14.0)
		if e != null:   # a medio camino, mas cerca del rival
			var d := e.global_position - j.global_position
			g = atan2(d.x, d.z)
			lejos = clampf(Vector2(d.x, d.z).length() * 0.65, 1.7, 4.2)
		g += deg_to_rad(LADEA) * _lado
		var a := j.global_position + Vector3.UP * 1.0
		var f := Vector3(sin(g), 0.0, cos(g))
		var q := PhysicsRayQueryParameters3D.create(a, a + f * (lejos + 0.9), 1)
		var hay := j.get_world_3d().direct_space_state.intersect_ray(q)
		if not hay.is_empty():   # que no baje dentro de una casa
			lejos = maxf(0.6, a.distance_to(hay["position"]) - 0.9)
		pinata = VerbenaPinata.cuelga(j, j.global_position + f * lejos, g + PI)
	if _t >= ACABA:
		activa = false
		j.postura(false)


func deja() -> void:
	activa = false


func paso() -> float:
	return 0.35


func muestra(padre: Node3D) -> void:
	VerbenaPinata.muestra(padre)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# estrella de siete picos colgada de su cuerda
	var o := c + r * Vector2(0.0, 0.16)
	l.draw_line(c + r * Vector2(0.0, -1.08), o + r * Vector2(0.0, -0.5), col, r * 0.12, true)
	var p := PackedVector2Array()
	for q in VerbenaPiezas.estrella(7, 0.88, 0.40, -PI / 2.0):
		p.append(o + q * r)
	l.draw_colored_polygon(p, col)
	l.draw_circle(o, r * 0.20, Color(0.78, 0.16, 0.42) if col.get_luminance() > 0.5 else Color(1.0, 0.82, 0.25))
	l.draw_circle(o, r * 0.10, col)
	return true
