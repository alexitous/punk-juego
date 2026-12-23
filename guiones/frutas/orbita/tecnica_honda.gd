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
	var g := maxf(3.0, r * 0.15)
	# el que tira, en medio; alrededor, una vuelta que se abre y acaba saliendo por arriba con el otro en la punta
	lienzo.draw_circle(c + Vector2(-r * 0.10, r * 0.10), r * 0.27, col)
	var p := PackedVector2Array()
	var o := c + Vector2(-r * 0.10, r * 0.10)
	for i in 25:
		var a := -2.2 - 4.1 * i / 24.0
		p.append(o + Vector2.from_angle(a) * r * (0.60 + 0.013 * i))
	p.append(c + Vector2(r * 0.86, -r * 0.52))
	lienzo.draw_polyline(p, col, g, true)
	var fin := c + Vector2(r * 0.90, -r * 0.80)
	lienzo.draw_circle(fin + Vector2(r * 0.06, -r * 0.12), r * 0.19, col)
	lienzo.draw_line(fin + Vector2(r * 0.02, r * 0.02), fin + Vector2(-r * 0.06, r * 0.42), col, r * 0.26, true)
	return true
