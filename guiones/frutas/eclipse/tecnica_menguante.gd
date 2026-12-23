class_name TecnicaMenguante
extends Tecnica
## Media luna de 3 m que sale girando 10 m y vuelve. Mientras vuela ya se puede hacer otra cosa.

const ALCANCE := 12.0
const ESPERA := 5.0
const OCUPA := 0.40            ## segundos que tarda en rehacerse tras lanzarla

var luna: EclipseLuna
var _t := 0.0
var _angulo := NAN


func _init() -> void:
	super("menguante", "Menguante")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	recarga = ESPERA
	_t = 0.0
	var a := j.blanco(ALCANCE)
	var d := EclipseComun.llano(a.global_position - j.global_position) if a != null else EclipseComun.frente(j)
	d = d.normalized() if d.length() > 0.05 else EclipseComun.frente(j)
	_angulo = atan2(d.x, d.z)
	j.apunta = _angulo
	luna = EclipseLuna.lanza(j, d)
	j.gesto("lanza")


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	if _t >= OCUPA:
		activa = false
		if j.apunta == _angulo:
			j.apunta = NAN


func paso() -> float:
	return 0.7


func muestra(padre: Node3D) -> void:
	EclipseLuna.muestra(padre)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var g := maxf(3.0, r * 0.13)
	EclipseComun.luna(lienzo, c, r * 0.86, col, -0.5)
	# dos arcos: gira
	lienzo.draw_arc(c, r * 1.12, -0.95, 0.05, 14, col, g, true)
	lienzo.draw_arc(c, r * 1.12, PI - 0.95, PI + 0.05, 14, col, g, true)
	return true
