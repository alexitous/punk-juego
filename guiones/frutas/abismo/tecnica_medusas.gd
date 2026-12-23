class_name TecnicaMedusas
extends Tecnica
## Medusas: toques seguidos. Cada toque suelta una que persigue despacio, pica 10 y frena. Cinco vivas como mucho; las que no ven a nadie hacen de mina.

const ALCANCE := 12.0
const OCUPA := 0.20            ## segundos sin poder hacer otra cosa
const ESPERA := 0.16           ## y hasta la siguiente
const ABRE := [0.52, -0.52, 0.24, -0.24, 0.0]   ## radianes a los que sale cada una: rodean, y asi no las tapa quien las suelta

var banco: AbismoMedusas
var _t := 0.0
var _van := 0


func _init() -> void:
	super("medusas", "Medusas")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = 0.0
	recarga = OCUPA + ESPERA
	var e := j.blanco(ALCANCE)
	var hacia := Vector3(-sin(j.camara.guinada), 0.0, -cos(j.camara.guinada))
	if e != null:
		hacia = e.global_position - j.global_position
		hacia.y = 0.0
		hacia = hacia.normalized() if hacia.length() > 0.1 else j.global_basis.z
	j._encarar = atan2(hacia.x, hacia.z)
	j.gesto("lanza")
	if not is_instance_valid(banco):
		banco = AbismoMedusas.new()
		banco.quien = j
		j.get_parent().add_child(banco)
	var sale := hacia.rotated(Vector3.UP, -float(ABRE[_van % ABRE.size()]))
	_van += 1
	banco.suelta(j.global_position + Vector3.UP * 1.35 + hacia * 0.30 + sale * 0.35, sale + Vector3.UP * 0.06)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	if _t >= OCUPA:
		activa = false


func paso() -> float:
	return 0.75


func muestra(padre: Node3D) -> void:
	AbismoMedusas.muestra(padre)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# campana con el borde ondulado y cuatro brazos que ondean
	var p := PackedVector2Array()
	for i in 15:
		var a := PI + PI * i / 14.0
		p.append(c + r * Vector2(cos(a) * 0.86, -0.06 + sin(a) * 0.88))
	for i in 9:
		var u := i / 8.0
		p.append(c + r * Vector2(lerpf(0.86, -0.86, u), 0.02 + 0.13 * absf(sin(u * PI * 4.0))))
	l.draw_colored_polygon(p, col)
	for k in 4:
		var x := -0.54 + 0.36 * k
		var q := PackedVector2Array()
		for i in 7:
			var u := i / 6.0
			q.append(c + r * Vector2(x + 0.10 * sin(u * 5.5 + k), 0.12 + u * (0.92 if k % 3 != 0 else 0.70)))
		l.draw_polyline(q, col, maxf(3.0, r * 0.15), true)
	return true
