class_name TecnicaGrieta
extends Tecnica
## Grieta: un punetazo al suelo y una fila de puas de cristal corre al frente, o hacia el blanco.

const ESPERA := 5.0
const PEGA := 0.46             ## segundo del mazazo en que el puno llega al suelo
const LIBRE := 0.82            ## segundo en que ya puede hacer otra cosa
const ALEJA := 1.3             ## la camara se retira para que se vea correr la fila
const DELANTE := 0.75          ## metros de los pies al punto en que se abre

var _t := 0.0
var _dado := false
var _guantes: GeodaGuantes


func _init() -> void:
	super("grieta", "Grieta")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = 0.0
	_dado = false
	_guantes = GeodaGuantes.pon(j, PEGA + 0.5)
	j.gesto("mazazo")
	j.camara.aleja = ALEJA
	_encara(j)


func _encara(j: Jugador) -> Vector3:
	var d := Vector3(-sin(j.camara.guinada), 0.0, -cos(j.camara.guinada))
	var e := j.blanco(GeodaGrieta.LARGO + 1.5)
	if e != null:
		d = e.global_position + e.velocity * 0.2 - j.global_position
		d.y = 0.0
		d = d.normalized() if d.length() > 0.05 else j.global_basis.z
	j.apunta = atan2(d.x, d.z)
	return d


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	if not _dado:
		var d := _encara(j)
		if _t >= PEGA:
			_dado = true
			recarga = ESPERA
			var donde := j.global_position + d * DELANTE
			GeodaGrieta.lanza(j, donde, d)
			if is_instance_valid(_guantes):
				_guantes.rompe()
			Efectos.aro(j.get_parent(), donde, 1.4, GeodaCristal.COLOR_AMATISTA, 0.36, 0.15)
			Efectos.humo(j.get_parent(), donde + Vector3.UP * 0.1, Color(0.70, 0.64, 0.72), 7, 0.20, 2.6, 0.55, 0.6)
			j.camara.sacude(0.06, 0.35)
	if _t >= LIBRE:
		activa = false
		j.apunta = NAN
		j.camara.aleja = 0.0
		j.deja_gesto("mazazo")


func paso() -> float:
	return 0.0


func muestra(padre: Node3D) -> void:
	var g := GeodaRaja.linea(padre, padre.global_position, Vector3.BACK, 1.0, 9.0)
	g.set_process(false)
	g.position = Vector3.ZERO   # la raja nace a ras de suelo, y ahi la camara no la ve


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# puas cada vez mas altas, vencidas hacia delante
	for i in 4:
		var x := r * (-0.86 + 0.44 * i)
		var alto: float = r * [0.52, 0.86, 1.18, 1.58][i]
		GeodaCristal.dibuja(lienzo, c + Vector2(x, r * 0.74), c + Vector2(x + alto * 0.36, r * 0.74 - alto), r * [0.26, 0.32, 0.38, 0.46][i], col)
	lienzo.draw_line(c + Vector2(-r * 1.12, r * 0.80), c + Vector2(r * 1.12, r * 0.80), col, maxf(3.0, r * 0.12), true)
	return true
