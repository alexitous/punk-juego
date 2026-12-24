class_name TecnicaQuiebro
extends Tecnica
## Quiebro: un salto corto hacia donde apunte el joystick y, si esta suelto, hacia el lado. Mientras dura, nada le da. Si algo le pasa por encima en ese
## momento, lo ha clavado: se recarga casi entero y quien ha fallado ensena el punto flaco.

const T := RamaTemple.N
const LEVANTA := 0.30          ## segundos que tarda en poder hacer otra cosa

var _t := 0.0
var _va := Vector3.BACK
var _clavado := false


func _init() -> void:
	super("quiebro", "Quiebro")
	rama = Autoria.CUERPO
	espera = T["quiebro_recarga"]


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = 0.0
	_clavado = false
	var v := j.entrada.vector if j.entrada else Vector2.ZERO
	var cerca := j.blanco(9.0)
	if v.length() > EntradaTactil.MUERTA:
		_va = Vector3(v.x, 0.0, v.y).rotated(Vector3.UP, j.camara.guinada).normalized()
	elif cerca != null:      # de lado, sin perderle la cara
		var d := cerca.global_position - j.global_position
		_va = Vector3(-d.z, 0.0, d.x).normalized() * (1.0 if randf() < 0.5 else -1.0)
	else:
		_va = -j.global_basis.z
	espera = float(T["quiebro_recarga"]) * (1.0 - (j.dotes.t.v("calma") if j.dotes != null else 0.0))
	if j.dotes != null:
		j.dotes.voluntad.aparta = T["quiebro_dura"]
		j.dotes.voluntad.quiebro = self
	j.gesto("salto")
	j.ladea(_va)
	Efectos.humo(j.get_parent(), j.global_position + Vector3.UP * 0.12, RamaTemple.CARDENILLO.lightened(0.4), 8, 0.17, 2.6, 0.5, 0.5)
	Efectos.aro(j.get_parent(), j.global_position, 1.1, RamaTemple.CARDENILLO, 0.3)


## Algo que le iba a dar le pasa por encima. true: es el primero, y por tanto lo ha hecho en el ultimo momento
func clava(_j: Jugador, _de: Luchador) -> bool:
	if _clavado or not activa:
		return false
	_clavado = true
	return true


func suelta(quien: Luchador) -> void:
	if activa and not (quien as Jugador).puede_actuar():
		_acaba(quien as Jugador)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	if _t >= float(T["quiebro_dura"]):
		_acaba(quien as Jugador)


func _acaba(j: Jugador) -> void:
	activa = false
	recarga = espera * (float(T["quiebro_premio"]) if _clavado else 1.0)
	j.deja_gesto("salto")


func deja() -> void:
	activa = false


## Sale deprisa y se va frenando: recorre lo suyo en lo que dura
func mueve(_quien: Luchador, v: Vector3, _dt: float) -> Vector3:
	var u := clampf(_t / float(T["quiebro_dura"]), 0.0, 1.0)
	var va := _va * float(T["quiebro_lejos"]) / float(T["quiebro_dura"]) * (1.6 - 1.2 * u)
	return Vector3(va.x, v.y, va.z)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	return IconosTalentos.pinta(l, ["quiebro"], c, r, col)
