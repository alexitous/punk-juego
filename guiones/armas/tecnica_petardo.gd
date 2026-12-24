class_name TecnicaPetardo
extends Tecnica
## Petardo: lo lanza con la mecha encendida hacia el rival y, donde cae, revienta. Tambien revienta si le da a alguien por el camino.

const LEJOS := 11.0
const SALE := 0.20
const DURA := 0.50
const DANO := Vector2(24.0, 11.0)      ## en el centro y en el borde
const RADIO := 2.7
const VUELO := 0.75            ## segundos en el aire
const RECARGA := 9.0

var _t := 0.0
var _lanzado := false


func _init() -> void:
	super("petardo", "Petardo")
	rama = Autoria.FUEGO
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = 0.0
	_lanzado = false
	j.encara(LEJOS)
	j.gesto("lanza")


func suelta(quien: Luchador) -> void:
	if activa and not (quien as Jugador).puede_actuar():
		_acaba()


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	if not _lanzado and _t >= SALE:
		_lanzado = true
		var b := j.blanco(LEJOS)
		var hacia := b.global_position + Vector3(b.velocity.x, 0.0, b.velocity.z) * VUELO * 0.6 if b != null else j.global_position + j.global_basis.z * 6.0
		Volador.lanza(j, hacia)
	if _t >= DURA:
		_acaba()


func _acaba() -> void:
	activa = false
	recarga = espera


func deja() -> void:
	activa = false


func paso() -> float:
	return 0.5


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	return IconosTalentos.pinta(l, ["petardo"], c, r, col)


func muestra(padre: Node3D) -> void:
	var v := Volador.new()
	padre.add_child(v)
	v.set_physics_process(false)
	var x := Explosion.new()
	padre.add_child(x)
	x.set_process(false)
	Explosion.Nube.crea(padre, Vector3.ZERO, 2, 5.5, 0.9, true).bocanada(Vector3.ZERO, Vector3.ZERO, 1.0, 1.0, 0.5)
	Remaches.crea(padre, Vector3.ZERO, 0, 2).acaba()


class Volador:
	extends Proyectil

	const PESO := 16.0

	static var _cilindro: CylinderMesh
	static var _rojo: ShaderMaterial

	var _origen := Vector3.ZERO
	var _salida := Vector3.ZERO
	var _vuela := 0.0

	static func lanza(j: Jugador, hacia: Vector3) -> void:
		var v := Volador.new()
		v.de = j
		v._origen = j.global_position + Vector3.UP * 1.5 + j.global_basis.z * 0.4
		var plano := Vector3(hacia.x - v._origen.x, 0.0, hacia.z - v._origen.z).limit_length(LEJOS)
		v._salida = plano / VUELO + Vector3.UP * ((0.2 - v._origen.y) / VUELO + 0.5 * PESO * VUELO)
		v.position = v._origen
		j.get_parent().add_child(v)
		v.reset_physics_interpolation()

	func _ready() -> void:
		if _cilindro == null:
			_cilindro = CylinderMesh.new()
			_cilindro.top_radius = 0.075
			_cilindro.bottom_radius = 0.075
			_cilindro.height = 0.30
			_cilindro.radial_segments = 10
			_cilindro.rings = 1
			_rojo = Aspecto.liso(Color(0.82, 0.20, 0.16), 0.014)
		var m := MeshInstance3D.new()
		m.mesh = _cilindro
		m.material_override = _rojo
		add_child(m)

	func _hace_ficha() -> Choque.Ataque:
		return Choque.suelto(de, "perdigon", Choque.SUELTO, _anula)

	func _physics_process(dt: float) -> void:
		if not is_instance_valid(de):
			queue_free()
			return
		dt *= tempo
		_vuela += dt
		var a := global_position
		var b := _origen + _salida * _vuela + Vector3.DOWN * 0.5 * PESO * _vuela * _vuela
		if ficha == null:
			ficha = _hace_ficha()
		if Barrera.detiene(get_tree(), a, b, RADIO, de, 1.4, ficha) != null:
			_revienta(a)
			return
		ficha.tramo(a, b, RADIO)
		global_position = b
		rotation += Vector3(11.0, 3.0, 0.0) * dt
		if Engine.get_physics_frames() % 4 == 0:
			Efectos.chispas(get_parent(), b + global_basis.y * 0.16, Vector3.UP, Color(1.0, 0.70, 0.22), 2)
		if _vuela > 0.12:
			for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
				var e := n as Luchador
				if e.bando != de.bando and e.en_pie() and Vector2(e.global_position.x - b.x, e.global_position.z - b.z).length() < e.radio + 0.2 and b.y < e.global_position.y + e.alto and b.y > e.global_position.y:
					_revienta(b)
					return
		if b.y < 0.15 or _vuela > 3.0:
			_revienta(b)

	func devuelve(nuevo: Luchador, hacia: Vector3) -> void:
		de = nuevo
		ficha = null
		_origen = global_position
		_vuela = 0.0
		_salida = Vector3(hacia.x, 0.0, hacia.z).normalized() * 9.0 + Vector3.UP * 5.0

	func _revienta(donde: Vector3) -> void:
		var x := Explosion.new()
		x.de = de
		x.radio = TecnicaPetardo.RADIO
		x.dano = DANO
		x.empuje = Vector2(7.0, 3.5)
		x.position = Vector3(donde.x, maxf(donde.y, 0.15), donde.z)
		get_parent().add_child(x)
		Autoria.pon(de, Autoria.FUEGO, "petardo")
		x.estalla()
		Autoria.quita()
		set_physics_process(false)
		queue_free()
