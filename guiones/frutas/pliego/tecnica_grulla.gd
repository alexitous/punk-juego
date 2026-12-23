class_name TecnicaGrulla
extends Tecnica
## Grulla: una hoja se pliega bajo sus pies y planea sobre ella mientras se mantiene, dirigiendola con el joystick. Al soltar baja, y la grulla sigue hasta chocar.

enum Fase { QUIETO, SUBE, PLANEA, BAJA }

const ESPERA := 8.0
const RECORRE := 10.0          ## metros como mucho encima de ella
const RAPIDEZ := 8.6
const ALTO := 1.55             ## metros del suelo a los pies: por encima de un punnetazo
const GIRO := 2.6              ## radianes por segundo
const BRINCO := 2.4            ## m/s hacia arriba al saltar de ella
const ALEJA := 1.7

var grulla: PliegoGrulla
var _fase := Fase.QUIETO
var _t := 0.0
var _hecho := 0.0
var _soltado := false
var _dir := Vector3.BACK
var _vy := 0.0
var _j: Jugador


func _init() -> void:
	super("grulla", "Grulla")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	_j = quien as Jugador
	activa = true
	recarga = ESPERA
	_soltado = false
	_hecho = 0.0
	_pasa(Fase.SUBE)
	var v := PliegoPapel.joystick(_j)
	_dir = v if v != Vector3.ZERO else PliegoPapel.frente(_j, 14.0)
	_j.apunta = atan2(_dir.x, _dir.z)
	_j.en_aire(true, "agacha")
	_j.camara.aleja = ALEJA
	grulla = PliegoGrulla.pliega(_j, _dir)
	Efectos.humo(_j.get_parent(), _j.global_position + Vector3.UP * 0.08, Color(0.80, 0.82, 0.88), 7, 0.18, 2.4, 0.5, 0.3)


func suelta(_quien: Luchador) -> void:
	_soltado = true


func _pasa(f: Fase) -> void:
	_fase = f
	_t = 0.0


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	var rota := not is_instance_valid(grulla) or grulla.choco
	match _fase:
		Fase.SUBE:
			if rota:
				_baja()
			elif _t >= PliegoGrulla.PLIEGA:
				_pasa(Fase.PLANEA)
		Fase.PLANEA:
			if rota or _soltado or _hecho >= RECORRE:
				_baja()
		Fase.BAJA:
			if (_t > 0.10 and _j.is_on_floor()) or _t > 1.2:
				_limpia()
	if activa and _fase != Fase.BAJA and is_instance_valid(grulla):
		grulla.dir = _dir
		_j.apunta = atan2(_dir.x, _dir.z)


## Salta de ella; si sigue entera, va sola
func _baja() -> void:
	_pasa(Fase.BAJA)
	_vy = BRINCO
	_j.en_aire(false)
	_j.gesto("salto")
	if is_instance_valid(grulla) and not grulla.choco:
		grulla.suelta()
	grulla = null


func mueve(quien: Luchador, v: Vector3, dt: float) -> Vector3:
	var hacia := PliegoPapel.joystick(quien as Jugador)
	match _fase:
		Fase.SUBE:
			var u := clampf(_t / PliegoGrulla.PLIEGA, 0.0, 1.0)
			return Vector3(_dir.x * RAPIDEZ * 0.3 * u, clampf((ALTO * smoothstep(0.0, 1.0, u) - quien.global_position.y) / dt, -8.0, 9.0), _dir.z * RAPIDEZ * 0.3 * u)
		Fase.PLANEA:
			var falta := 0.0
			if hacia != Vector3.ZERO:
				falta = wrapf(atan2(hacia.x, hacia.z) - atan2(_dir.x, _dir.z), -PI, PI)
				_dir = _dir.rotated(Vector3.UP, clampf(falta, -GIRO * dt, GIRO * dt))
			if is_instance_valid(grulla):
				grulla.ladea = lerpf(grulla.ladea, clampf(-falta, -0.45, 0.45), 1.0 - exp(-8.0 * dt))
			_hecho += RAPIDEZ * dt
			return Vector3(_dir.x * RAPIDEZ, clampf((ALTO + 0.12 * sin(_t * 7.0) - quien.global_position.y) * 9.0, -5.0, 5.0), _dir.z * RAPIDEZ)
		Fase.BAJA:
			var sube := _vy
			_vy -= Luchador.GRAVEDAD * dt
			var frena := exp(-3.5 * _t)
			return Vector3(_dir.x * RAPIDEZ * 0.55 * frena, sube, _dir.z * RAPIDEZ * 0.55 * frena)
	return v


func _limpia() -> void:
	activa = false
	_pasa(Fase.QUIETO)
	if is_instance_valid(grulla) and grulla.montada:
		grulla.suelta()
	grulla = null
	if not is_instance_valid(_j):
		return
	_j.apunta = NAN
	_j.en_aire(false)
	_j.deja_gesto("salto")
	_j.camara.aleja = 0.0


func deja() -> void:
	if activa:
		_limpia()


func muestra(padre: Node3D) -> void:
	PliegoGrulla.muestra(padre)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# grulla de papiroflexia de perfil: cuello, cola y las dos alas
	var claro := Color(col, col.a * 0.60)
	l.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.30, 0.18) * r, c + Vector2(0.28, 0.16) * r, c + Vector2(0.04, -1.0) * r]), col)
	l.draw_colored_polygon(PackedVector2Array([c + Vector2(0.10, 0.10) * r, c + Vector2(0.36, 0.16) * r, c + Vector2(0.50, -0.82) * r, c + Vector2(0.14, -0.90) * r]), claro)
	l.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.42, 0.22) * r, c + Vector2(0.42, 0.22) * r, c + Vector2(0.0, 0.86) * r]), claro)
	l.draw_colored_polygon(PackedVector2Array([c + Vector2(0.10, 0.62) * r, c + Vector2(0.40, 0.20) * r, c + Vector2(0.90, -0.62) * r]), col)
	l.draw_colored_polygon(PackedVector2Array([c + Vector2(0.90, -0.62) * r, c + Vector2(0.80, -0.44) * r, c + Vector2(1.16, -0.30) * r]), col)
	l.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.10, 0.62) * r, c + Vector2(-0.40, 0.20) * r, c + Vector2(-1.06, -0.46) * r]), col)
	return true
