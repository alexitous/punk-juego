class_name MacedoniaEnsaladera
extends MoldeCae
## Ensaladera gigante que cae boca abajo y deja dentro al que pilla; al segundo la golpea un cucharon de madera como si fuera un gong.

const DENTRO := 1.15           ## a menos de esto del centro, se queda dentro
const GONG := 0.92             ## segundos desde que cae
const GONG_DANO := 8.0
const GONG_ATURDE := 0.9
const TAPA := 1.35             ## techo que le queda al de dentro
const SALTA := 0.14            ## desde el gong hasta que sale volando y se ve al de dentro
const CUCHARA := 1.25
const DA := 0.10               ## radianes del mango al dar: casi tumbado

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
	x.queda = GONG + SALTA
	x.se_va = 0.42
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
	Destrozos.sacude(p, radio, quien, "ensaladera")
	for e in presos:
		if is_instance_valid(e) and e.en_pie():
			Comun.hiere(quien, "ensaladera", e, GONG_DANO, e.global_position - quien.global_position, 1.0)
	for k in 2:
		Efectos.aro(get_parent(), p + Vector3.UP * (0.04 + 0.9 * k), 2.6 + 0.8 * k, MacedoniaPiezas.AMARILLO, 0.42 + 0.1 * k, 0.16)
	if is_instance_valid(_cuchara):
		Efectos.chispas(get_parent(), _cuchara.to_global(Vector3(0.0, 0.40, 0.0)), Vector3.UP, MacedoniaPiezas.AMARILLO, 14)
	Comun.sacude(quien, p, 0.09, 0.35)


func _suelta() -> void:
	for e in presos:
		if is_instance_valid(e) and e.preso:
			e.preso = false
			if _gong and e.en_pie():
				e.aturde(GONG_ATURDE)
	presos.clear()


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
	# el cucharon entra por un lado de la pantalla, coge impulso y le da por la cara que se ve: gira por la punta del mango
	var u := t - (GONG - 0.46) if fase == Fase.QUEDA else 0.46 + SALTA + t
	_cuchara.visible = u > 0.0
	if not _cuchara.visible:
		return
	var lente := get_viewport().get_camera_3d()
	var z := Comun.llano(lente.global_basis.z).normalized() if lente != null else Vector3.BACK
	var x := Vector3.UP.cross(z) * _lado
	var angulo := lerpf(-0.55, -1.02, smoothstep(0.0, 0.28, u))
	if u > 0.32:
		angulo = lerpf(-1.02, DA, pow(clampf((u - 0.32) / 0.14, 0.0, 1.0), 2.0))
	if u > 0.46:
		angulo = DA - 0.42 * sin(clampf((u - 0.46) / 0.5, 0.0, 1.0) * PI * 0.5)
	var nace := Comun.brinca(u / 0.16) if fase == Fase.QUEDA else 1.0 - smoothstep(0.35, 1.0, t / se_va)
	var va := x * cos(angulo) + Vector3.UP * sin(angulo)      # de la pala a la punta del mango
	var punta := global_position + z * 1.27 + x * 0.55 + Vector3.UP * 1.12 + (x * cos(DA) + Vector3.UP * sin(DA)) * 2.5 * CUCHARA
	_cuchara.global_transform = Transform3D(Basis(va.cross(z), va, z) * Basis.from_scale(Vector3.ONE * CUCHARA * maxf(0.001, nace)), punta - va * 2.9 * CUCHARA)


## Se va dando una voltereta
func _se_va(u: float) -> void:
	if u > 0.15 and not presos.is_empty():      # cuando ya le pasa por encima de la cabeza
		_suelta()
	pieza.position.y = 3.4 * sin(minf(u * 1.5, 1.0) * PI * 0.5)
	pieza.rotation = Vector3(0.0, 0.0, -_lado * 2.8 * maxf(0.0, u - 0.12))
	pieza.scale = Vector3.ONE * maxf(0.001, 1.0 - u * u * u)


func _rompe() -> void:
	_suelta()
	ComunTrozos.revienta(get_parent(), global_position + Vector3.UP * (pieza.position.y if is_instance_valid(pieza) else 1.0), "cascara", [MacedoniaPiezas.LOZA, MacedoniaPiezas.CORAL, MacedoniaPiezas.LOZA], 14, 0.42, 4.6)


func _exit_tree() -> void:
	_suelta()
