class_name TecnicaTenaza
extends Tecnica
## Tenaza: un toque y dos barreras aparecen a los lados del enemigo elegido, se cierran y lo aplastan.

const ALCANCE := 16.0
const RECARGA := 6.0           ## cuenta desde que las losas se rompen
const PASO := 0.5
const ALEJA := 0.8
const LADEA := 0.9             ## metros que se aparta la camara, para que el cuerpo no tape a la presa
const LADEA_VERTICAL := 1.7    ## con la pantalla en vertical la camara solo aplica la tercera parte

var tenaza: Tenaza

var _palmada := false


func _init() -> void:
	super("tenaza", "Tenaza")
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	var e := j.seleccion.objetivo(ALCANCE)
	if e == null:
		j.avisa("DEMASIADO LEJOS" if j.seleccion.elegido else "SIN OBJETIVO")
		return
	if e.preso:
		j.avisa("YA ESTÁ ATRAPADO")
		return
	activa = true
	_palmada = false
	tenaza = Tenaza.new()
	tenaza.quien = quien
	tenaza.presa = e
	tenaza.position = Losa.al_suelo(quien, e.global_position)
	quien.get_parent().add_child(tenaza)
	j.postura(true, ALEJA, "cruz")   # abre los brazos y, al cerrarse las losas, los junta
	var v := quien.get_viewport().get_visible_rect().size
	j.camara.lado = LADEA if v.x >= v.y else LADEA_VERTICAL


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	if not _palmada and (not is_instance_valid(tenaza) or tenaza._t > Tenaza.AVISA + Tenaza.CIERRA * 0.45):
		_palmada = true
		j.postura(false)
		j.camara.aleja = ALEJA
		j.gesto("lanza")
	if not is_instance_valid(tenaza) or tenaza.abierta():
		activa = false
		recarga = RECARGA
		tenaza = null
		j.camara.aleja = 0.0
		j.camara.lado = 0.0
		return
	# parado, da la cara a la presa; con el joystick anda hacia donde quiera
	if j.entrada == null or j.entrada.vector == Vector2.ZERO:
		var d := tenaza.global_position - j.global_position
		j.rumbo = lerp_angle(j.rumbo, atan2(d.x, d.z), 1.0 - exp(-16.0 * dt))


func paso() -> float:
	return PASO


func muestra(padre: Node3D) -> void:
	var t := Tenaza.new()
	padre.add_child(t)
	t.set_process(false)
	t.set_physics_process(false)
	for l in t._losas:
		l.remove_from_group(Barrera.GRUPO)
		l.set_process(false)
		l.set_physics_process(false)
