class_name TecnicaPrensa
extends Tecnica
## Domo aplastante: encierra al enemigo seleccionado y encoge tres segundos hasta aplastarlo. Basta un toque: acaba sola.

const ALCANCE := 16.0
const RECARGA := 8.0           ## cuenta desde que aplasta
const PASO := 0.6
const ALEJA := 1.1             ## metros de mas de la camara (con el domo son 2,7)
const LADEA := 0.9             ## metros que se aparta la camara, para que el cuerpo no tape el domo
const LADEA_VERTICAL := 1.7    ## con la pantalla en vertical la camara solo aplica la tercera parte

var prensa: Prensa


func _init() -> void:
	super("prensa", "Domo aplastante")
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	var e := j.seleccion.objetivo(ALCANCE)
	if e == null or e.intocable:
		j.avisa("DEMASIADO LEJOS" if j.seleccion.elegido else "SIN OBJETIVO")
		return
	activa = true
	prensa = Prensa.new()
	prensa.quien = quien
	prensa.cautivo = e
	quien.get_parent().add_child(prensa)
	j.postura(true, ALEJA)
	var v := quien.get_viewport().get_visible_rect().size
	j.camara.lado = LADEA if v.x >= v.y else LADEA_VERTICAL
	j.gesto("lanza")


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	if not is_instance_valid(prensa) or not prensa.bloquea():
		activa = false
		recarga = espera
		prensa = null
		j.postura(false)
		j.camara.lado = 0.0
		return
	# parado, da la cara al domo; con el joystick anda hacia donde quiera
	if j.entrada == null or j.entrada.vector == Vector2.ZERO:
		var d := prensa.global_position - j.global_position
		j.rumbo = lerp_angle(j.rumbo, atan2(d.x, d.z), 1.0 - exp(-12.0 * dt))


func paso() -> float:
	return PASO


func muestra(padre: Node3D) -> void:
	var p := Prensa.new()
	padre.add_child(p)
	p.remove_from_group(Barrera.GRUPO)
	p.set_process(false)
	p.set_physics_process(false)
	Seleccion.muestra(padre)
