class_name TecnicaPrisma
extends Tecnica
## Prisma: un rayo de cristal que dura mientras se mantiene, sigue al blanco y se reparte entre los que tenga cerca.

const DURA := 3.5
const ESPERA := 7.0            ## recarga si se gasta entero; si no, en proporcion
const MINIMA := 0.8
const PASO := 0.4
const ALEJA := 1.1

var prisma: GeodaPrisma
var _t := 0.0


func _init() -> void:
	super("prisma", "Prisma")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	activa = true
	_t = 0.0
	(quien as Jugador).postura(true, ALEJA, "apunta")
	prisma = GeodaPrisma.crea(quien as Jugador)
	prisma.ficha = Choque.nuevo(quien, "prisma", _anula.bind(quien))


## Un ataque mas fuerte parte el rayo: se apaga y empieza la recarga
func _anula(_punto: Vector3, _por: Choque.Ataque, j: Jugador) -> void:
	if activa:
		_acaba(j)


func suelta(quien: Luchador) -> void:
	if activa:
		_acaba(quien as Jugador)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if activa:
		_t += dt
		if _t >= DURA:
			_acaba(quien as Jugador)


func _acaba(j: Jugador) -> void:
	activa = false
	recarga = maxf(MINIMA, ESPERA * _t / DURA)
	j.postura(false)
	j.apunta = NAN
	if is_instance_valid(prisma):
		prisma.cierra_ya()
	prisma = null


func paso() -> float:
	return PASO


func muestra(padre: Node3D) -> void:
	var g := GeodaPrisma.new()
	g._monta()
	padre.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g._cristal.scale = Vector3.ONE
	g._rayos.multimesh.visible_instance_count = 1
	g._rayos.multimesh.set_instance_transform(0, Transform3D())
	g._rayos.multimesh.set_instance_custom_data(0, Color(0.1, 0.0, 1.0, 0.0))
	g._flores.multimesh.visible_instance_count = 1
	g._flores.multimesh.set_instance_transform(0, Transform3D())


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# un rayo que entra en el cristal y sale en tres
	var g := maxf(3.0, r * 0.13)
	lienzo.draw_line(c + Vector2(-r * 1.15, r * 0.10), c + Vector2(-r * 0.30, 0.0), col, g * 1.7, true)
	for i in 3:
		lienzo.draw_line(c + Vector2(r * 0.26, 0.0), c + Vector2(r * 1.14, r * (-0.66 + 0.66 * i)), col, g, true)
	GeodaCristal.dibuja(lienzo, c, c + Vector2(-r * 0.06, -r * 0.98), r * 0.66, col, 0.42)
	GeodaCristal.dibuja(lienzo, c, c + Vector2(r * 0.06, r * 0.98), -r * 0.66, col, 0.42)
	return true
