class_name TecnicaHonda
extends Tecnica
## Honda: su gravedad agarra al rival elegido, le hace dar una vuelta a su alrededor y lo lanza hacia donde mira la camara.

const ESPERA := 7.0
const ALCANCE := 8.0
const COLA := 0.20             ## segundos que tarda en poder hacer otra cosa tras soltarlo

var honda: HondaOrbita
var _cola := 0.0
var _j: Jugador


func _init() -> void:
	super("honda", "Honda")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	var b := j.blanco(ALCANCE)
	if b == null:
		j.avisa("SIN OBJETIVO")
		return
	_j = j
	activa = true
	recarga = ESPERA
	_cola = COLA
	honda = HondaOrbita.new()
	honda.quien = j
	honda.preso = b
	honda.position = j.global_position
	j.get_parent().add_child(honda)
	var d := b.global_position - j.global_position
	j.apunta = atan2(d.x, d.z)
	j.postura(true, 3.4, "apunta")


func _tirando() -> bool:
	return is_instance_valid(honda) and honda.hace in [HondaOrbita.AGARRA, HondaOrbita.GIRA]


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa or _tirando():
		return
	var j := quien as Jugador
	if _cola == COLA and is_instance_valid(honda) and honda.hace == HondaOrbita.VUELO:
		j.gesto("lanza")
		var h := PiezasOrbita.frente(j)
		j.apunta = atan2(h.x, h.z)
	_cola -= dt
	if _cola <= 0.0:
		_acaba(j)


func _acaba(j: Jugador) -> void:
	activa = false
	honda = null
	j.postura(false)
	j.apunta = NAN


func deja() -> void:
	if activa:
		if is_instance_valid(honda):
			honda.corta()
		_acaba(_j)


func paso() -> float:
	return 0.0


## Plantado mientras le da la vuelta: ni anda ni lo empujan
func mueve(_quien: Luchador, v: Vector3, _dt: float) -> Vector3:
	return Vector3(0.0, v.y, 0.0)


func muestra(padre: Node3D) -> void:
	HondaOrbita.muestra(padre)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var g := maxf(3.0, r * 0.13)
	# una vuelta casi entera que acaba saliendo de lado, con flecha
	lienzo.draw_circle(c, r * 0.22, col)
	var p := PackedVector2Array()
	for i in 25:
		var a := -2.6 + 4.4 * i / 24.0
		p.append(c + Vector2.from_angle(a) * r * (0.66 + 0.012 * i))
	p.append(c + Vector2(-r * 0.62, r * 0.92))
	lienzo.draw_polyline(p, col, g, true)
	var fin := p[p.size() - 1]
	var d := (fin - p[p.size() - 2]).normalized()
	lienzo.draw_colored_polygon(PackedVector2Array([fin + d * r * 0.42, fin + d.orthogonal() * r * 0.30, fin - d.orthogonal() * r * 0.30]), col)
	lienzo.draw_circle(p[0], r * 0.20, col)
	return true
