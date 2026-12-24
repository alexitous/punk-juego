class_name TintaDoble
extends Luchador
## Copia de tinta del personaje: los enemigos cercanos la atacan a ella. Al caer, o a los cinco segundos, revienta.
## Usa la malla sencilla que en el modelo solo proyecta la sombra (4000 triangulos), con el mismo esqueleto y animaciones.

const VIDA := 40.0
const DURA := 5.0
const LLAMA := 14.0           ## metros a los que engana
const DANO := 16.0
const ALCANCE := 2.6
const EMPUJE := 5.0
const AVISA := 0.45           ## se hincha antes de reventar por tiempo
const CAE := 0.14             ## y lo que tarda si la tumban

var quien: Luchador
var _edad := 0.0
var _fin := DURA
var _golpe := 0.0
var _mira := 0.0              ## cuenta atras para volver a llamar a los enemigos
var _q: ShaderMaterial
var _charco: TintaBorron


static func deja(j: Jugador) -> TintaDoble:
	var d := TintaDoble.new()
	d.quien = j
	d.bando = j.bando
	d.marcador = j.marcador
	d.position = j.global_position
	d.rotation.y = j.rumbo
	j.get_parent().add_child(d)
	return d


func _ready() -> void:
	vida_maxima = VIDA
	vida = VIDA
	aplomo = 0.0
	collision_layer = 0
	collision_mask = 0
	_q = Tintero.pintura("cuerpo")
	_q.set_shader_parameter("forma", 0.0)
	var m := Uniforme.viste(_q) if quien is Bot else _cuerpo(_q)   # si la deja un marine, es un marine
	add_child(m)
	var repro: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
	repro.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
	repro.play("idle")
	_charco = TintaBorron.crea(0.72)
	_charco.ondas(0.5)
	add_child(_charco)
	_charco.set_process(false)
	_llama()


## El modelo con su esqueleto y solo la malla sencilla, pintada de tinta
static func _cuerpo(pintura: Material) -> Node3D:
	var m: Node3D = load("res://personaje/punk.glb").instantiate()
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var malla := n as MeshInstance3D
		if not malla.name.begins_with("Sombra"):
			malla.free()
			continue
		malla.material_override = pintura
		malla.extra_cull_margin = 1.0
	return m


static func muestra(padre: Node3D) -> void:
	var m := _cuerpo(Tintero.pintura("cuerpo"))
	padre.add_child(m)


## Los que iban a por el personaje se vuelven contra la copia; cuando se borre, vuelven solos
func _llama() -> void:
	for e in Tintero.enemigos(self):
		if Tintero.en_plano(e.global_position, global_position) < LLAMA:
			e.distrae(self, quien)


func _al_recibir(_cantidad: float) -> void:
	_golpe = 1.0
	TintaSalpica.lanza(get_parent(), pecho(), Vector3.UP * 0.8, 3.2, 0.9, 1.1, 0.45, 0.6)
	if vida <= 0.0:
		_fin = minf(_fin, _edad + CAE)


func _physics_process(dt: float) -> void:
	_edad += dt
	_mira -= dt
	if _mira <= 0.0 and en_pie():
		_mira = 0.25
		_llama()
	if _edad >= _fin:
		_revienta()


func _revienta() -> void:
	vida = 0.0
	var pie := global_position * Vector3(1, 0, 1)
	for e in Tintero.enemigos(quien):
		var d := e.global_position - pie
		if Vector2(d.x, d.z).length() > ALCANCE or d.y > 2.2 or e.intocable:
			continue
		if Barrera.detiene(get_tree(), pecho(), e.pecho(), 0.0, quien) == null:
			Tintero.hiere(e, DANO, Vector3(d.x, 0.0, d.z), EMPUJE)
	var p := get_parent()
	TintaSalpica.lanza(p, pie + Vector3.UP * 1.0, Vector3.UP * 0.35, 6.5, 2.3, 1.2, 1.0, 1.0)
	TintaSalpica.lanza(p, pie + Vector3.UP * 0.3, Vector3.UP * 1.2, 7.5, 1.7, 1.1, 0.8, 1.0)
	TintaColumna.brota(p, pie, 1.7, 0.95)
	TintaBorron.deja(p, pie, 2.1, 0.6, 1.1, 0.10)
	Efectos.aro(p, pie + Vector3.UP * 0.02, ALCANCE, Tintero.INDIGO, 0.42, 0.18)
	if quien is Jugador:
		(quien as Jugador).camara.sacude(0.09)
	queue_free()


func _process(dt: float) -> void:
	_golpe = maxf(0.0, _golpe - dt * 4.5)
	var nace := clampf(_edad / 0.16, 0.0, 1.0)
	_q.set_shader_parameter("forma", 1.0 - (1.0 - nace) * (1.0 - nace))
	_q.set_shader_parameter("golpe", _golpe)
	_q.set_shader_parameter("hincha", clampf(1.0 - (_fin - _edad) / (AVISA if vida > 0.0 else CAE), 0.0, 1.0))
	_charco.pon(nace, 0.0)
