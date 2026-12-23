class_name TecnicaConfeti
extends Tecnica
## Confeti: saca un cannon de circo que escupe papelitos en abanico. A quien le da se le planta un gorro de fiesta y se pone a bailar.
## Una de cada cuatro veces el cannon se vuelve, lo mira y le dispara a el.

const RECARGA := 6.0
const DE_CADA := 4               ## una de cada tantas sale al reves. Van en una bolsa: nunca dos bolsas seguidas sin ninguna
const LADO := 0.95               ## metros a su derecha donde aparece, para que el cuerpo no lo tape
const DELANTE := 0.50
const BUSCA := 9.0
const ACABA := 0.28              ## segundos tras el disparo hasta que puede hacer otra cosa

var canon: VerbenaCanon
var fuerza := -1                 ## pruebas: 0, nunca al reves; 1, siempre

var _bolsa: Array[bool] = []
var _primera := true             ## con la fruta recien comida, la primera siempre sale bien: que se vea lo que hace
var _t := 0.0
var _acaba := 0.0
var _susto := false


func _init() -> void:
	super("confeti", "Confeti")
	espera = RECARGA


func _toca_al_reves() -> bool:
	if fuerza >= 0:
		return fuerza == 1
	if _bolsa.is_empty():
		for i in DE_CADA:
			_bolsa.append(i == 0)
		_bolsa.shuffle()
		if _primera:
			_primera = false
			_bolsa.erase(false)
			_bolsa.append(false)
	return _bolsa.pop_back()


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	recarga = espera
	_t = 0.0
	_susto = false
	var e := j.blanco(BUSCA)
	j._encarar = j.rumbo
	if e != null:
		var d := e.global_position - j.global_position
		j._encarar = atan2(d.x, d.z)
	else:
		j.encara(BUSCA * 0.6)
	var g: float = j._encarar
	var frente := Vector3(sin(g), 0.0, cos(g))
	canon = VerbenaCanon.new()
	canon.quien = j
	canon.al_reves = _toca_al_reves()
	canon.position = _sitio(j, frente)
	canon.rumbo = g
	if e != null:   # desde donde esta, hacia el
		var d := e.global_position - canon.position
		if Vector2(d.x, d.z).length() > 1.4:
			canon.rumbo = atan2(d.x, d.z)
	j.get_parent().add_child(canon)
	_acaba = canon.espera() + (0.05 if canon.al_reves else ACABA)
	j.postura(true, 0.9, "invoca")
	Efectos.humo(j.get_parent(), canon.position + Vector3.UP * 0.15, VerbenaPiezas.CREMA, 6, 0.20, 2.0, 0.45)


## A su derecha y un poco por delante; si ahi hay una pared, pegado a el
func _sitio(j: Jugador, frente: Vector3) -> Vector3:
	var a := j.global_position + Vector3.UP * 0.6
	var d := frente * DELANTE - frente.cross(Vector3.UP) * -LADO
	var q := PhysicsRayQueryParameters3D.create(a, a + d * 1.4, 1)
	var hay := j.get_world_3d().direct_space_state.intersect_ray(q)
	var p := j.global_position + d * (1.0 if hay.is_empty() else clampf((a.distance_to(hay["position"]) - 0.5) / d.length(), 0.0, 1.0))
	return Vector3(p.x, j.global_position.y, p.z)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	var j := quien as Jugador
	# al reves: cuando el cannon se vuelve, se tapa la cara
	if not _susto and is_instance_valid(canon) and canon.al_reves and _t >= VerbenaCanon.SALE + VerbenaCanon.ENCOGE + VerbenaCanon.HIPO + VerbenaCanon.GIRA * 0.5:
		_susto = true
		VerbenaCuerpo.de(j).pon(VerbenaCuerpo.SUSTO, 1.0, 0.08)
	if _t >= _acaba:
		_suelta(j)


func _suelta(j: Jugador) -> void:
	activa = false
	canon = null
	j.postura(false)
	var c := VerbenaCuerpo.de(j)
	c.quita(VerbenaCuerpo.SUSTO)


func deja() -> void:
	activa = false


func paso() -> float:
	return 0.0 if _susto else 0.3


func muestra(padre: Node3D) -> void:
	VerbenaCanon.muestra(padre)
	VerbenaPapeles.muestra(padre)
	VerbenaSuelo.muestra(padre)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# cannon con su rueda y tres papeles que salen
	var d := Vector2(0.86, -0.51)
	var o := d.orthogonal()
	var a := c + r * Vector2(-0.62, 0.34)
	l.draw_colored_polygon(PackedVector2Array([a + o * r * 0.26, a + d * r * 0.95 + o * r * 0.30, a + d * r * 1.02 + o * r * 0.46, a + d * r * 1.18 + o * r * 0.46, a + d * r * 1.18 - o * r * 0.46, a + d * r * 1.02 - o * r * 0.46, a + d * r * 0.95 - o * r * 0.30, a - o * r * 0.26]), col)
	l.draw_circle(a, r * 0.27, col)
	l.draw_arc(c + r * Vector2(-0.22, 0.58), r * 0.33, 0.0, TAU, 24, col, r * 0.13, true)
	for q: Array in [[Vector2(0.72, -0.80), 0.3], [Vector2(1.00, -0.30), 0.9], [Vector2(0.24, -0.92), 1.3]]:
		var p: Vector2 = c + r * q[0]
		var u := Vector2.from_angle(q[1]) * r * 0.15
		var v := u.orthogonal()
		l.draw_colored_polygon(PackedVector2Array([p + u + v, p + u - v, p - u - v, p - u + v]), col)
	return true
