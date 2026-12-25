class_name MacedoniaEnsaladera
extends MoldeCae
## Ensaladera gigante que cae boca abajo y deja dentro al que pilla; al segundo la golpea un cucharon de madera como si fuera un gong.

const DENTRO := 1.15           ## a menos de esto del centro, se queda dentro
const GONG := 0.92             ## segundos desde que cae
const GONG_DANO := 8.0
const GONG_ATURDE := 0.9
const TAPA := 1.35             ## techo que le queda al de dentro

var presos: Array[Luchador] = []
var _gong := false
var _cuchara: MeshInstance3D
var _tiembla := 0.0
var _lado := 1.0


static func lanza(j: Jugador, donde: Vector3) -> MacedoniaEnsaladera:
	var x := MacedoniaEnsaladera.new()
	x.radio = 1.65
	x.alto = 2.4
	x.dano = 6.0
	x.empuje = 2.0
	x.hunde = 0.5
	x.avisa = 0.34
	x.cae = 0.26
	x.altura = 8.0
	x.queda = GONG + 0.42
	x.se_va = 0.34
	x.sacude = 0.07
	x.color = MacedoniaPiezas.CORAL
	x._lado = -1.0 if (donde - j.global_position).cross(Vector3.UP).dot(j.camara.lente.global_basis.x) > 0.0 else 1.0
	x.sale(j, "ensaladera", donde)
	return x


func _forma() -> void:
	pieza = ComunMalla.pieza(MacedoniaPiezas.ensaladera(), 0.0066)
	_cuchara = ComunMalla.pieza(MacedoniaPiezas.cucharon(), 0.0060)
	_cuchara.visible = false
	add_child(_cuchara)


func _baja(u: float) -> void:
	pieza.rotation = Vector3(0.0, u * 1.5, 0.10 * (1.0 - u))


func _golpea(pillados: Array[Luchador]) -> void:
	Efectos.aro(get_parent(), global_position + Vector3.UP * 0.02, radio + 0.6, MacedoniaPiezas.CORAL, 0.42, 0.24)
	Efectos.humo(get_parent(), global_position + Vector3.UP * 0.15, Comun.POLVO, 10, 0.30, 4.6, 0.6, 0.5)
	for e in pillados:
		if is_instance_valid(e) and e.en_pie() and not e.preso and not e.intocable and Comun.llano(e.global_position - global_position).length() < DENTRO:
			e.empuje = Vector3.ZERO
			e.preso = true
			e.techo = TAPA
			presos.append(e)
	_tiembla = 1.0


func _esta(dt: float) -> void:
	_tiembla = maxf(0.0, _tiembla - dt / 0.45)
	for e in presos:      # que no se salga
		if is_instance_valid(e) and e.preso:
			var d := Comun.llano(e.global_position - global_position)
			if d.length() > 0.7:
				e.global_position -= d.normalized() * minf(d.length() - 0.7, dt * 4.0)
	if not _gong and t >= GONG:
		_gong = true
		_da_el_gong()


func _da_el_gong() -> void:
	_tiembla = 1.0
	var p := global_position
	Sonido.toca("macedonia_gong", p + Vector3.UP, 1.0, 1.12)
	_suelta()
	Destrozos.sacude(p, radio, quien, "ensaladera")
	for e in presos:
		if is_instance_valid(e) and e.en_pie():
			Comun.hiere(quien, "ensaladera", e, GONG_DANO, e.global_position - quien.global_position, 1.0)
			e.aturde(GONG_ATURDE)
	presos.clear()
	for k in 2:
		Efectos.aro(get_parent(), p + Vector3.UP * (0.04 + 0.9 * k), 2.6 + 0.8 * k, MacedoniaPiezas.AMARILLO, 0.42 + 0.1 * k, 0.16)
	Efectos.chispas(get_parent(), p + Vector3(_lado * 0.9, 1.35, 0.0), Vector3.UP, MacedoniaPiezas.LOZA, 14)
	Comun.sacude(quien, p, 0.09, 0.35)


func _suelta() -> void:
	for e in presos:
		if is_instance_valid(e) and e.preso:
			e.preso = false


func _process(_dt: float) -> void:
	if not is_instance_valid(pieza) or fase < Fase.QUEDA:
		return
	if fase == Fase.QUEDA:
		# el de dentro la mueve; con el gong vibra entera
		var fuerte := 0.10 if _gong else 0.045 * float(not presos.is_empty())
		pieza.rotation.z = fuerte * sin(t * (62.0 if _gong else 23.0)) * (_tiembla if _gong else 1.0)
		pieza.position.y = 0.05 * absf(sin(t * 19.0)) * float(not presos.is_empty())
		var bota := 0.12 * sin(clampf(t / 0.2, 0.0, 1.0) * PI)
		pieza.scale = Vector3(1.0 + bota, 1.0 - bota, 1.0 + bota)
	# el cucharon entra por un lado de la pantalla, coge impulso y cae
	var u := t - (GONG - 0.46)
	_cuchara.visible = fase == Fase.QUEDA and u > 0.0 or fase == Fase.SE_VA
	if not _cuchara.visible:
		return
	var lente := get_viewport().get_camera_3d()
	var x := (lente.global_basis.x if lente != null else Vector3.RIGHT) * _lado
	x = Comun.llano(x).normalized()
	var angulo := lerpf(0.4, 0.95, clampf(u / 0.32, 0.0, 1.0)) if u < 0.34 else lerpf(0.95, -0.52, clampf((u - 0.34) / 0.12, 0.0, 1.0))
	if fase == Fase.SE_VA or u > 0.46:
		angulo = -0.52 + 0.5 * clampf((u - 0.46) / 0.5, 0.0, 1.0)
	var nace := Comun.brinca(u / 0.16) if fase == Fase.QUEDA else maxf(0.001, 1.0 - t / se_va)
	# el mango queda hacia fuera y la pala cae sobre la ensaladera: gira alrededor de un punto alto y a un lado
	var eje := x.cross(Vector3.UP)
	var b := Basis(x, Vector3.UP, -eje).rotated(eje.normalized(), -PI * 0.5 - angulo + 0.9)
	_cuchara.global_transform = Transform3D(b * Basis.from_scale(Vector3.ONE * nace), global_position + x * 2.9 + Vector3.UP * 2.0 - b.y * 2.9)


## Se va dando una voltereta
func _se_va(u: float) -> void:
	pieza.position.y = 2.2 * sin(u * PI * 0.5)
	pieza.rotation = Vector3(0.0, 0.0, -_lado * 2.4 * u)
	pieza.scale = Vector3.ONE * maxf(0.001, 1.0 - u * u)


func _rompe() -> void:
	_suelta()
	ComunTrozos.revienta(get_parent(), global_position + Vector3.UP * (pieza.position.y if is_instance_valid(pieza) else 1.0), "cascara", [MacedoniaPiezas.LOZA, MacedoniaPiezas.CORAL, MacedoniaPiezas.LOZA], 14, 0.42, 4.6)


func _exit_tree() -> void:
	_suelta()
