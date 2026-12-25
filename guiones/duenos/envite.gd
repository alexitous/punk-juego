class_name Envite
extends Node3D
## El envite del crupier: un dado del tamano de una persona que cae en la pista y se queda bailando de punta, cada vez mas despacio. De un golpe cae en uno; si nadie le da, en
## seis. Desde la segunda fase son dos: el de marfil y uno rojo, cargado, que revienta en la cara de quien le de. En la tercera se cambian de sitio.

signal acaba

enum Fase { VUELA, BAILA, CAE, FIN }

const UNO := 0                 ## las caras, como en AzarPiezas.cara
const SEIS := 5
const VUELA := 0.62            ## segundos por el aire...
const BAILA: Array[float] = [4.6, 4.3, 4.0]       ## ...los que hay para darle, en cada fase...
const CAE := 0.40              ## ...los que tarda en volcarse...
const QUEDA := 1.10            ## ...y los que se queda con la cara a la vista
const HUNDE := 0.25
const TALLA := 1.35            ## de AzarPiezas.LADO_DADO
const TINTA := 0.010
const DE_PUNTA := 1.06         ## altura del centro mientras baila...
const TUMBADO := 0.56          ## ...y al caer
const CERCA := 2.6             ## metros a los que cae de quien juega, hacia el crupier
const SEPARA := 1.7            ## metros del medio a cada uno, si son dos
const CABEN := 10.5            ## metros al centro de la pista hasta los que se ponen
const CAMBIA := 1.15           ## en la tercera, cada cuanto se cambian de sitio...
const TARDA := 0.45            ## ...y lo que tardan
const REVIENTA := 2.5          ## metros a los que alcanza el rojo...
const QUITA := 13.0            ## ...lo que quita...
const EMPUJA := 9.0
const LATE := 0.6              ## segundos entre dos ondas en el suelo
const ROJO := Color(0.88, 0.20, 0.17)

var el: Crupier
var fase := Fase.VUELA
var dados: Array[Dado] = []
var bueno: Dado
var salio := -1                ## la cara, cuando ya ha caido

var _t := 0.0
var _va_por := 0               ## fase de la pelea al echarlo
var _late := 0.0
var _cambio := -1.0            ## el cambio de sitio que hay en marcha; negativo, ninguno
var _otro_en := CAMBIA


## Uno de los dados. No es nadie: de un golpe se vuelca
class Dado extends Luchador:
	var envite: Envite
	var cargado := false
	var pieza: MultiMeshInstance3D
	var mano := Vector3.ZERO   ## de donde sale
	var sitio := Vector3.ZERO  ## donde baila
	var va := Vector3.ZERO     ## y, si se esta cambiando, de donde viene
	var giro := 0.0
	var desde := Quaternion.IDENTITY

	func _init() -> void:
		vida_maxima = 1.0
		vida = 1.0
		radio = 0.66
		alto = 1.75
		de_papel = true
		collision_mask = 0
		guarda(true)

	func _ready() -> void:
		var forma := CollisionShape3D.new()
		var capsula := CapsuleShape3D.new()
		capsula.radius = 0.6
		capsula.height = alto
		forma.shape = capsula
		forma.position.y = alto * 0.5
		add_child(forma)
		pieza = AzarPiezas.copias(AzarPiezas.dado(), 1, Envite.TINTA)
		pieza.multimesh.set_instance_color(0, Envite.ROJO if cargado else Color.WHITE)
		add_child(pieza)

	## Aun no se le puede dar, o ya no
	func guarda(si: bool) -> void:
		intocable = si
		sin_senas = si
		collision_layer = 0 if si else 2

	func _al_recibir(_cantidad: float) -> void:
		envite.da(self)

	## De punta y girando. `tiembla`: lo que se bambolea, mas cuanto mas despacio va
	func baila(dt: float, rapidez: float, tiembla: float, alto_: float) -> void:
		giro += rapidez * dt
		var de_punta := Basis(Quaternion(Vector3.ONE.normalized(), Vector3.UP))
		var ladea := Basis(Vector3.RIGHT.rotated(Vector3.UP, giro * 0.37), tiembla)
		pieza.transform = Transform3D((ladea * Basis(Vector3.UP, giro) * de_punta).scaled(Vector3.ONE * Envite.TALLA), Vector3(0.0, alto_, 0.0))

	## No se borra enseguida: puede llevar clavado algo que aun lo mire, como los remaches de Forja
	func se_va() -> void:
		vida = 0.0
		guarda(true)
		pieza.visible = false
		get_tree().create_timer(4.0).timeout.connect(queue_free)


static func echa(de: Crupier) -> Envite:
	var e := Envite.new()
	e.el = de
	e._va_por = mini(de.fase, BAILA.size() - 1)
	de.get_parent().add_child(e)
	e._reparte()
	return e


## Cerca de quien juega y hacia el crupier: que tenga que decidir a quien le da
func _reparte() -> void:
	var a: Luchador = el.presa if el.presa != null else el.humano
	var suelo := Vector3(el.global_position.x, 0.0, el.global_position.z)
	var alli := Vector3(a.global_position.x, 0.0, a.global_position.z) if a != null else suelo + el.global_basis.z * 5.0
	var d := suelo - alli
	var hacia := d.normalized() if d.length() > 0.1 else Vector3.BACK
	var medio := alli + hacia * minf(CERCA, d.length() * 0.6)
	if el.pista.is_finite():
		var c := Vector3(el.pista.x, 0.0, el.pista.z)
		medio = c + (medio - c).limit_length(CABEN - (SEPARA if _va_por > 0 else 0.0))
	var lado := hacia.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
	for k in (2 if _va_por > 0 else 1):
		var n := Dado.new()
		n.envite = self
		n.bando = el.bando
		n.cargado = k == 1
		var p := medio + (lado * SEPARA * (1.0 if k == 0 else -1.0) if _va_por > 0 else Vector3.ZERO)
		n.sitio = Escenario.actual.sitio_libre(p, 0.8) if Escenario.actual else p
		n.mano = suelo + hacia * -0.6
		n.position = n.mano
		n.giro = randf() * TAU
		get_parent().add_child(n)
		n.baila(0.0, 0.0, 0.0, 1.4)
		n.reset_physics_interpolation()
		dados.append(n)
	bueno = dados[0]
	Sonido.toca("azar_dado", suelo)


func _physics_process(dt: float) -> void:
	if not is_instance_valid(el) or not is_instance_valid(bueno):
		recoge()
		return
	dt *= el.tempo
	_t += dt
	match fase:
		Fase.VUELA:
			var u := clampf(_t / VUELA, 0.0, 1.0)
			for n in dados:
				n.global_position = n.mano.lerp(n.sitio, u)
				n.baila(dt, 16.0, 0.35 * (1.0 - u), lerpf(1.4, DE_PUNTA, u) + 8.0 * u * (1.0 - u))
			if u >= 1.0:
				_ya_baila()
		Fase.BAILA:
			var queda := 1.0 - _t / BAILA[_va_por]
			_cambia_de_sitio(dt)
			for n in dados:
				n.baila(dt, lerpf(3.0, 11.0, queda), lerpf(0.42, 0.05, sqrt(clampf(queda, 0.0, 1.0))), DE_PUNTA)
			_late -= dt
			if _late <= 0.0:
				_late = LATE * lerpf(0.45, 1.0, queda)
				for n in dados:
					Efectos.aro(get_parent(), n.global_position + Vector3.UP * 0.03, 1.5, ROJO if n.cargado else AzarPiezas.ORO, 0.5, 0.24)
			if queda <= 0.0:
				_vuelca(SEIS)
		Fase.CAE:
			_cae()


func _ya_baila() -> void:
	fase = Fase.BAILA
	_t = 0.0
	for n in dados:
		n.guarda(false)
		n.reset_physics_interpolation()
		Efectos.humo(get_parent(), n.global_position + Vector3.UP * 0.1, Color(0.90, 0.85, 0.76), 7, 0.26, 2.6, 0.5)
	Sonido.toca("azar_da", bueno.global_position)


## En la tercera fase, cada poco, uno por delante y otro por detras. Se les puede dar tambien mientras
func _cambia_de_sitio(dt: float) -> void:
	if _va_por < 2 or dados.size() < 2:
		return
	if _cambio < 0.0:
		_otro_en -= dt
		if _otro_en > 0.0 or _t > BAILA[_va_por] - TARDA - 0.5:
			return
		_cambio = 0.0
		for n in dados:
			n.va = n.sitio
		var s := dados[0].sitio
		dados[0].sitio = dados[1].sitio
		dados[1].sitio = s
		Sonido.toca("azar_naipe", bueno.global_position)
	_cambio += dt / TARDA
	var u := smoothstep(0.0, 1.0, clampf(_cambio, 0.0, 1.0))
	for k in 2:
		var n := dados[k]
		var d := n.sitio - n.va
		var aparta := d.cross(Vector3.UP).normalized() * minf(1.1, d.length() * 0.4) * sin(u * PI)      # los dos hacia su derecha: no se tropiezan
		n.global_position = n.va + d * u + aparta
	if _cambio >= 1.0:
		_cambio = -1.0
		_otro_en = CAMBIA


## Le han dado a ese
func da(n: Dado) -> void:
	if fase != Fase.BAILA:
		return
	if n.cargado:
		_revienta(n)
		_vuelca(SEIS)
	else:
		Efectos.chispas(get_parent(), n.pecho(), Vector3.UP, AzarPiezas.ORO, 14)
		_vuelca(UNO)


func _revienta(n: Dado) -> void:
	el.reventados += 1
	var p := n.global_position
	Sonido.toca("explosion", p)
	Efectos.chispas(get_parent(), n.pecho(), Vector3.UP, ROJO, 34)
	Efectos.humo(get_parent(), p + Vector3.UP * 0.7, Color(0.36, 0.27, 0.30), 18, 0.55, 5.0, 0.9, 1.6)
	Efectos.aro(get_parent(), p + Vector3.UP * 0.04, REVIENTA, ROJO, 0.4)
	dados.erase(n)
	n.se_va()
	for e: Luchador in PliegoPapel.rivales(el):
		var d := e.global_position - p
		d.y = 0.0
		if d.length() < REVIENTA + e.radio:
			Autoria.pon(el, Autoria.FRUTA, "cargado")
			e.recibe(QUITA, d if d.length() > 0.05 else Vector3.BACK, EMPUJA)
			Autoria.quita()


## Se acabo el baile. El rojo, si sigue ahi, se esfuma
func _vuelca(cara: int) -> void:
	salio = cara
	fase = Fase.CAE
	_t = 0.0
	for n: Dado in dados.duplicate():
		n.guarda(true)
		n.vida = 1.0
		if n != bueno:
			Efectos.humo(get_parent(), n.pecho(), Color(0.80, 0.42, 0.40), 8, 0.34)
			dados.erase(n)
			n.se_va()
	bueno.desde = bueno.pieza.transform.basis.get_rotation_quaternion()


## Da un tumbo y se clava, ladeado, con la cara que ha salido hacia quien mira
func _cae() -> void:
	var u := clampf(_t / CAE, 0.0, 1.0)
	var p := bueno.global_position + Vector3.UP * TUMBADO
	var c := AzarPiezas.cara(salio)
	var hacia := (AzarPiezas.ojo(self) - p).normalized() * 0.75 + Vector3.UP * 0.55
	var fin := AzarPiezas.vuelve(c.z, c.y, hacia).get_rotation_quaternion()
	var tumbo := Quaternion(Vector3.RIGHT.rotated(Vector3.UP, bueno.giro), (1.0 - u) * TAU * (1.0 if salio == UNO else 0.25))
	var hunde := clampf((_t - CAE - QUEDA) / HUNDE, 0.0, 1.0)
	bueno.pieza.transform = Transform3D(Basis(tumbo * bueno.desde.slerp(fin, u)).scaled(Vector3.ONE * TALLA), Vector3(0.0, lerpf(DE_PUNTA, TUMBADO, u) + 3.2 * u * (1.0 - u) * (1.6 if salio == UNO else 0.3) - 1.9 * hunde * hunde, 0.0))
	if u >= 1.0 and _late > -50.0:      # una sola vez: ya se lee
		_late = -100.0
		Sonido.toca("azar_da", bueno.global_position)
		Efectos.humo(get_parent(), bueno.global_position + Vector3.UP * 0.1, Color(0.90, 0.85, 0.76), 8, 0.28, 2.8, 0.5)
		el.ha_salido(salio)
	if hunde >= 1.0:
		recoge()


func recoge() -> void:
	if fase == Fase.FIN:
		return
	fase = Fase.FIN
	for n in dados:
		if is_instance_valid(n):
			n.se_va()
	dados.clear()
	acaba.emit()
	queue_free()
