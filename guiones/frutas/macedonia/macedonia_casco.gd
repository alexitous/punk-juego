class_name MacedoniaCasco
extends MoldeEscudo
## Media sandia puesta de sombrero hasta las rodillas: por debajo se le ven los pies. Cada golpe se lleva un tercio y se le ve dentro, comiendo.

const SALE := 0.20
const ANCHO := 1.06
const ALTO := 1.28
const BASE := 0.80             ## lo que queda al aire: los pies

var _trozos: Array[MeshInstance3D] = []
var _golpe := 0.0


func _forma() -> void:
	ancho = ANCHO
	alto = BASE + ALTO
	aguanta = 3
	color = MacedoniaPiezas.PULPA
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in 3:
		var m := ComunMalla.pieza(MacedoniaPiezas.casco(i), 0.0065)
		add_child(m)
		_trozos.append(m)
	_coloca()


func _coloca() -> void:
	var u := clampf(t / SALE, 0.0, 1.0)
	# cae encima desde arriba y se asienta; con cada golpe da un respingo
	var y := (1.0 - u * u) * 2.4 + 0.10 * absf(sin(t * 7.0)) * float(_anda()) + BASE
	var bota := 0.10 * sin(clampf((t - SALE) / 0.22, 0.0, 1.0) * PI) + 0.12 * _golpe
	for m in _trozos:
		if is_instance_valid(m):
			m.position = Vector3(0.0, y, 0.0)
			m.scale = Vector3(ANCHO * (1.0 + bota), ALTO * (1.0 - bota), ANCHO * (1.0 + bota))
			m.rotation = Vector3(0.05 * sin(t * 9.0) * float(_anda()), 0.0, 0.06 * sin(t * 13.0) * (0.4 + _golpe))


func _anda() -> bool:
	return is_instance_valid(duenno) and duenno is Jugador and (duenno as Jugador).rapidez > 0.3


func _process(dt: float) -> void:
	_golpe = maxf(0.0, _golpe - dt / 0.3)
	if is_instance_valid(duenno):
		global_position = duenno.get_global_transform_interpolated().origin
	_coloca()


## El tercio que mira hacia el golpe, o el que quede
func _encaja(punto: Vector3, _van: int) -> void:
	_golpe = 1.0
	var d := Comun.llano(to_local(punto))
	var mejor := -1
	var nota := -2.0
	for i in 3:
		if not is_instance_valid(_trozos[i]):
			continue
		var a := TAU * (i + 0.5) / 3.0
		var n := d.normalized().dot(Vector3(cos(a), 0.0, sin(a)))
		if n > nota:
			nota = n
			mejor = i
	if mejor < 0:
		return
	_trozos[mejor].queue_free()
	_trozos[mejor] = null
	var a := TAU * (mejor + 0.5) / 3.0
	var fuera := global_basis * Vector3(cos(a), 0.0, sin(a))
	ComunTrozos.revienta(get_parent(), global_position + fuera * ANCHO * 0.8 + Vector3.UP * 1.3, "cascara", [MacedoniaPiezas.VERDE, MacedoniaPiezas.PULPA, MacedoniaPiezas.VERDE_CLARO, MacedoniaPiezas.PULPA], 9, 0.36, 3.6, fuera * 2.4)
	Comun.sacude(duenno, global_position, 0.03, 0.22)


## Lo que queda salta en pedazos
func revienta() -> void:
	vivo = false
	for i in 3:
		if is_instance_valid(_trozos[i]):
			var a := TAU * (i + 0.5) / 3.0
			var fuera := global_basis * Vector3(cos(a), 0.0, sin(a))
			ComunTrozos.revienta(get_parent(), global_position + fuera * ANCHO * 0.8 + Vector3.UP * 1.3, "cascara", [MacedoniaPiezas.VERDE, MacedoniaPiezas.PULPA, MacedoniaPiezas.VERDE_CLARO], 6, 0.36, 3.6, fuera * 3.0)
	queue_free()


func _se_rompe() -> void:
	revienta()


func _se_quita() -> void:
	revienta()
