class_name TecnicaNube
extends Tecnica
## Lanza una nube de tormenta sobre el enemigo de delante: lo persigue lloviendo y soltando rayos. Una a la vez.

const ALCANCE := 15.0
const ESPERA := 8.0
const CRECE := 0.26           ## segundos que tarda en formarse en la mano
const ACABA := 0.52           ## el brazo vuelve a su sitio

var nube: NubeNimbo
var _t := 0.0
var _lanzada := false
var _angulo := NAN


func _init() -> void:
	super("nube", "Nube")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	var a := j.blanco(ALCANCE)
	if a == null:
		if j.marcador:
			j.marcador.texto(j.global_position + Vector3.UP * (j.alto + 0.25), "Sin enemigo delante", Color(0.22, 0.38, 0.66))
		return
	if is_instance_valid(nube):
		nube.acaba()
	activa = true
	recarga = ESPERA
	_t = 0.0
	_lanzada = false
	var d := a.global_position - j.global_position
	_angulo = atan2(d.x, d.z)
	j.apunta = _angulo
	j.postura(true, 0.8, "alza")
	nube = NubeNimbo.crea(j, a, _palma(j))


## Encima de la mano y algo hacia fuera: justo delante del pecho, desde la camara no se veria nacer
func _palma(j: Jugador) -> Vector3:
	return TrazosNimbo.mano(j) + Vector3.UP * 0.30 + Vector3(sin(j.rumbo), 0.0, cos(j.rumbo)) * 0.10 + Vector3(-cos(j.rumbo), 0.0, sin(j.rumbo)) * 0.24


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	if not _lanzada:
		nube.global_position = _palma(j)
		nube.scale = Vector3.ONE * lerpf(0.12, 0.40, clampf(_t / CRECE, 0.0, 1.0))
		if _t >= CRECE:
			_lanzada = true
			nube.suelta()
			j.postura(false)
			j.gesto("lanza")
	elif _t >= ACABA:
		activa = false
		if j.apunta == _angulo:
			j.apunta = NAN


func paso() -> float:
	return 0.7


func muestra(padre: Node3D) -> void:
	NubeNimbo.muestra(padre)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	TrazosNimbo.nube(lienzo, c + Vector2(0.0, r * 0.10), r * 1.05, col)
	TrazosNimbo.rayo(lienzo, c + Vector2(0.0, r * 0.58), r * 0.44, Color(1.0, 0.83, 0.27, col.a) if not activa else col)
	for x: float in [-0.52, 0.52]:
		var p := c + Vector2(r * x, r * 0.28)
		lienzo.draw_line(p, p + Vector2(-r * 0.10, r * 0.34), col, maxf(2.5, r * 0.10), true)
	return true
