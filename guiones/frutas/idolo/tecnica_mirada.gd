class_name TecnicaMirada
extends Tecnica
## Mirada: la mascara sale de detras y se pone por encima, abre los ojos y dos chorros de lava barren el suelo hacia donde se mira mientras se mantiene pulsado.

const DURA := 2.5
const ESPERA := 12.0           ## recarga si se gasta entera; si no, en proporcion
const MINIMA := 3.0
const PASO := 0.30
const ALEJA := 5.0             ## para que quepa la mascara entera
const LADEA := 1.0             ## metros que se aparta la camara, para que el cuerpo no tape al rival
const LADEA_VERTICAL := 1.7    ## con la pantalla en vertical la camara solo aplica la tercera parte

var mirada: IdoloMirada
var _t := 0.0


func _init() -> void:
	super("mirada", "Mirada")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	activa = true
	_t = 0.0
	var j := quien as Jugador
	j.postura(true, ALEJA, "cruz")
	var v := quien.get_viewport().get_visible_rect().size
	j.camara.lado = LADEA if v.x >= v.y else LADEA_VERTICAL
	mirada = IdoloMirada.crea(j)
	mirada.ficha = Choque.nuevo(quien, "mirada", _anula.bind(quien))


## Un ataque mas fuerte corta los chorros: se apaga y empieza la recarga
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
	j.camara.lado = 0.0
	j.apunta = NAN
	if is_instance_valid(mirada):
		mirada.cierra_ya()
	mirada = null


func paso() -> float:
	return PASO


func muestra(padre: Node3D) -> void:
	var g := IdoloMirada.new()
	g._monta()
	padre.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g._mascara.suelta = 0.0
	g._corona.visible = true
	g._chorros.multimesh.visible_instance_count = 1
	g._chorros.multimesh.set_instance_transform(0, Transform3D())
	g._chorros.multimesh.set_instance_custom_data(0, Color(0.2, 0.0, 1.0, 0.0))
	g._manchas.multimesh.visible_instance_count = 1
	g._manchas.multimesh.set_instance_transform(0, Transform3D())


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# la mascara con los ojos abiertos y dos chorros que se juntan
	IdoloIcono.cara(lienzo, c + Vector2(0.0, -r * 0.30), r * 0.72, col)
	var g := maxf(3.0, r * 0.15)
	for s: float in [-1.0, 1.0]:
		lienzo.draw_polyline(PackedVector2Array([c + Vector2(s * r * 0.62, -r * 0.22), c + Vector2(s * r * 0.80, r * 0.30), c + Vector2(s * r * 0.10, r * 1.0)]), col, g, true)
	return true
