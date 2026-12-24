class_name TecnicaNaipes
extends AzarTecnica
## Naipes: cada toque tira tres cartas en abanico, y uno de cada cuatro, la escalera: cinco que van y vuelven. Se tira andando.

const CADA := 0.42
const SALE := 0.07           ## del toque a que salen de la mano
const TIRADAS := 4           ## la ultima de cada tantas es la escalera

var naipes: AzarNaipes
var _t := -1.0
var _otra := false
var _van := 0


func _init() -> void:
	super("naipes", "Naipes")
	espera = CADA


func puede() -> bool:
	return lista   # un toque durante la recarga deja preparada la siguiente


func pulsa(quien: Luchador) -> void:
	if _t >= 0.0 or recarga > 0.0:
		_otra = true
	else:
		_empieza(quien as Jugador)


func _empieza(j: Jugador) -> void:
	activa = true
	recarga = espera
	_t = 0.0
	_otra = false
	_vuelve(j, AzarPiezas.frente(j, AzarNaipes.ALCANCE + 2.0))
	j.gesto("lanza")


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	var j := quien as Jugador
	if _t >= 0.0:
		_t += dt
		if _t >= SALE:
			_t = -1.0
			activa = false
			_tira(j)
	elif _otra and recarga <= 0.0:
		_otra = false
		if j.repertorio.en_marcha() == null and j.puede_actuar():   # si ya hay otra en marcha, el toque guardado se olvida
			_empieza(j)


func _tira(j: Jugador) -> void:
	if not is_instance_valid(naipes) or naipes.is_queued_for_deletion():
		naipes = AzarNaipes.new()
		naipes.quien = j
		j.get_parent().add_child(naipes)
	var b := j.blanco(AzarNaipes.ALCANCE + 2.0)
	var frente := AzarPiezas.frente(j, AzarNaipes.ALCANCE + 2.0)
	var mano := AzarPiezas.sale(j, j.global_position + Vector3.UP * 1.38 + frente * 0.7)
	if b != null:
		var alto := (b.pecho().y - 0.1 - mano.y) / maxf(0.8, Vector2(b.global_position.x - mano.x, b.global_position.z - mano.z).length())
		frente = (frente + Vector3.UP * clampf(alto, -0.6, 0.6)).normalized()
	_van += 1
	naipes.tira(mano, frente, _van % TIRADAS == 0, b)


func muestra(padre: Node3D) -> void:
	AzarNaipes.muestra(padre)


func cara() -> Variant:
	return (_van + 1) % TIRADAS == 0


## Tres cartas en abanico, la de delante con su corazon; cinco cuando la siguiente tirada es la escalera
func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var g := maxf(3.0, r * 0.11)
	var pie := c + Vector2(0.0, r * 0.95)
	for a: float in ([-0.92, 0.92, -0.48, 0.48, 0.0] if (_van + 1) % TIRADAS == 0 else [-0.50, 0.50, 0.0]):
		var t := Transform2D(a, pie)
		var p := PackedVector2Array()
		for q: Vector2 in [Vector2(-0.42, -0.35), Vector2(0.42, -0.35), Vector2(0.42, -1.75), Vector2(-0.42, -1.75), Vector2(-0.42, -0.35)]:
			p.append(t * (q * r))
		lienzo.draw_polyline(p, col, g, true)
	var k := AzarPiezas.corazon(r * 0.27)
	for i in k.size():
		k[i] = Vector2(k[i].x, -k[i].y) + pie + Vector2(0.0, -r * 1.05)
	lienzo.draw_colored_polygon(k, col)
	return true
