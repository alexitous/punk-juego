class_name TecnicaTrazo
extends Tecnica
## Trazo: cada toque lanza una pincelada con un barrido del brazo. La tercera seguida es mas grande y empuja.

const CADA := 0.38            ## segundos entre un trazo y el siguiente
const SALE := 0.19            ## segundo del gesto en que la mano cruza por delante
const SEGUIDA := 0.60         ## margen para que el siguiente toque cuente como seguido
const DANO := 11.0
const DANO_GRANDE := 18.0
const ANCHO := 2.2
const ANCHO_GRANDE := 3.4
const EMPUJE := 1.6
const EMPUJE_GRANDE := 7.5
const ALTURA := 1.05

var _n := -1                  ## 0, 1 o 2: el tercero es el grande
var _t := 0.0
var _lado := -1
var _salio := false
var _otro := false
var _pausa := 0.0
var _dir := Vector3.BACK
var _trazos: Array = []       ## pinceladas creadas; se reutilizan


func _init() -> void:
	super("trazo", "Trazo")


func puede() -> bool:
	return lista   # pulsar durante un trazo encadena el siguiente


func pulsa(quien: Luchador) -> void:
	if activa:
		_otro = true
	else:
		_empieza(quien as Jugador, (_n + 1) % 3 if _pausa > 0.0 else 0)


func _empieza(j: Jugador, i: int) -> void:
	_n = i
	_t = 0.0
	_salio = false
	_otro = false
	_lado = -_lado
	activa = true
	_dir = Tintero.frente(j, TintaTrazo.VUELA + 2.0)
	j.apunta = atan2(_dir.x, _dir.z)
	j.deja_gesto("tajo2" if _lado > 0 else "tajo1")
	j.gesto("tajo1" if _lado > 0 else "tajo2")


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	_pausa = maxf(0.0, _pausa - dt)
	if not activa:
		return
	_t += dt
	if not _salio and _t >= SALE:
		_salio = true
		var grande := _n == 2
		_libre(quien).lanza(quien, quien.global_position + Vector3.UP * ALTURA, _dir, ANCHO_GRANDE if grande else ANCHO, DANO_GRANDE if grande else DANO, EMPUJE_GRANDE if grande else EMPUJE, _lado)
	if _t >= CADA:
		if _otro:
			_empieza(quien as Jugador, (_n + 1) % 3)
		else:
			activa = false
			_pausa = SEGUIDA
			(quien as Jugador).apunta = NAN


func _libre(quien: Luchador) -> TintaTrazo:
	_trazos = _trazos.filter(func(t: Variant) -> bool: return is_instance_valid(t) and not (t as Node).is_queued_for_deletion())
	for t: TintaTrazo in _trazos:
		if t.libre:
			return t
	var nuevo := TintaTrazo.hazlo()
	quien.get_parent().add_child(nuevo)
	_trazos.append(nuevo)
	return nuevo


func paso() -> float:
	return 0.35


func muestra(padre: Node3D) -> void:
	var t := TintaTrazo.hazlo()
	padre.add_child(t)
	t.set_physics_process(false)
	t.set_process(false)
	TintaSalpica.muestra(padre)
	TintaManchado.muestra(padre)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	Tintero.brochazo(lienzo, c + Vector2(-r * 0.10, r * 0.34), r * 0.92, deg_to_rad(-195.0), deg_to_rad(5.0), r * 0.50, col)
	Tintero.icono_gota(lienzo, c + Vector2(r * 0.02, r * 0.42), r * 0.13, col)
	Tintero.icono_gota(lienzo, c + Vector2(r * 0.40, r * 0.72), r * 0.10, col)
	return true
