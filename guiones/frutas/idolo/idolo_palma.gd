class_name IdoloPalma
extends Node3D
## Mano de cinco metros que baja del cielo y aplasta: primero su sombra, luego ella, de canto, que se tumba en el ultimo momento.
## Aprieta un instante, se deshace en bloques y deja la huella encendida.

const TARDA := 0.60            ## segundos desde que se suelta hasta que da
const DESDE := 12.5            ## metros de altura a la que aparece
const TALLA := 2.08            ## cinco metros de la muneca a la punta
const RADIO := 3.4
const DEBAJO := 1.9            ## a los que estan mas cerca del centro los chafa y los deja en el sitio
const DANO := 40.0
const EMPUJE := 7.5
const ATURDE := 0.75
const APRIETA := 0.45
const DESHACE := 0.55
const CRUZA := 1.05            ## radianes que se cruza: de punta, desde detras solo se veria el munon
const VUELCA := 0.26           ## radianes que se inclina al clavarse, para ensennar el dorso a quien la lanza
const FOGONAZO := 0.45         ## con mas, la piedra parece oro
const ASOMA := 0.18            ## segundos antes de dar en que ya choca con otros ataques

var quien: Jugador
var caida := false             ## ya ha dado
var rota := false
var _hacia := Vector3.FORWARD  ## hacia donde apuntan los dedos
var _aqui := Vector3.BACK      ## hacia quien la lanza, de traves a los dedos
var _t := 0.0
var _alto := DESDE
var _mano: IdoloMano
var _sombra: IdoloHuella
var _ficha: Choque.Ataque


static func lanza(quien_: Jugador, donde: Vector3) -> IdoloPalma:
	var g := IdoloPalma.new()
	g.quien = quien_
	g.position = Vector3(donde.x, 0.0, donde.z)
	var d := g.position - quien_.global_position
	d.y = 0.0
	var de := d.normalized() if d.length() > 0.4 else quien_.global_basis.z
	g._hacia = de.rotated(Vector3.UP, CRUZA)
	g._aqui = (g._hacia * de.dot(g._hacia) - de).normalized()
	g._mano = IdoloMano.crea(true, TALLA)
	g._mano.pon(IdoloMano.ABIERTA)
	g._ficha = Choque.nuevo(quien_, "palma", g._anula)
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	g.add_child(g._mano)
	quien_.get_parent().add_child(g)
	g._sombra = IdoloHuella.sombra(g, g._sitio(0.0, 0.0), IdoloMano.malla(true))
	g._coloca()
	return g


## Con la palma a esa altura y los dedos levantados esos radianes
func _sitio(alto: float, levanta: float) -> Transform3D:
	var dedos := _hacia * cos(levanta) + Vector3.UP * sin(levanta)
	return IdoloMano.en(Vector3.UP * alto, dedos, -Vector3.UP * cos(levanta) + _hacia * sin(levanta), TALLA)


func _physics_process(dt: float) -> void:
	_t += dt
	if caida or rota:
		return
	var antes := _alto
	var u := clampf(_t / TARDA, 0.0, 1.0)
	_alto = DESDE * (1.0 - u * u)
	if not is_instance_valid(quien):
		queue_free()
		return
	# una barrera en el camino la rompe en el aire
	if Barrera.detiene(get_tree(), global_position + Vector3.UP * (antes + 0.3), global_position + Vector3.UP * maxf(0.0, _alto - 0.4), 0.4, quien, 2.0, _ficha) != null:
		_anula(global_position, null)
		return
	if _t > TARDA - ASOMA:
		_ficha.disco(global_position, RADIO, 2.8)
	if u >= 1.0 and _ficha.ahora():
		_ficha.vivo = false
		_aplasta()


## Una barrera o un ataque mas fuerte: se deshace en el aire
func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	rota = true
	_t = 0.0
	_sombra.queue_free()
	IdoloCascotes.salta(get_parent(), global_position + Vector3.UP * maxf(1.4, _alto), 12, 1.4, 4.0, 0.42, 1.2)


func _aplasta() -> void:
	caida = true
	_t = 0.0
	_alto = 0.0
	_sombra.queue_free()
	_mano.destello = FOGONAZO
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == quien.bando or not e.en_pie() or e.intocable:
			continue
		var d := e.global_position - global_position
		d.y = 0.0
		if d.length() > RADIO + e.radio * 0.5 or Barrera.detiene(get_tree(), global_position + Vector3.UP, e.pecho(), 0.0, quien) != null:
			continue
		var debajo := d.length() < DEBAJO
		e.recibe(DANO, d if d.length() > 0.05 else _hacia, 0.0 if debajo else EMPUJE)
		if debajo:
			e.aturde(ATURDE)
			e.chafa(Vector3(1.40, 0.24, 1.40), APRIETA)
	IdoloHuella.marca(quien, global_transform * _sitio(0.0, 0.0), IdoloMano.malla(true))
	IdoloCascotes.machaca(get_parent(), global_position, RADIO, 2.2, IdoloHuella.DURA - 0.5)
	var cerca := quien.global_position.distance_to(global_position)
	quien.camara.sacude(clampf(0.19 - cerca * 0.008, 0.07, 0.17), 0.55)


func _process(_dt: float) -> void:
	_coloca()
	if (rota and _t > DESHACE) or (caida and _t > APRIETA + DESHACE):
		queue_free()


func _coloca() -> void:
	if rota:
		_mano.suelta = clampf(_t / DESHACE, 0.0, 1.0)
		return
	if not caida:
		var u := clampf(_t / TARDA, 0.0, 1.0)
		# viene de canto, con los dedos en alto, y se tumba al final: un manotazo sobre la mesa
		var levanta := lerpf(1.18, 0.0, pow(u, 4.0))
		_mano.transform = _sitio(DESDE * (1.0 - u * u) + 0.55 + 0.9 * (1.0 - u), levanta)
		_mano.suelta = 1.0 - clampf(_t / 0.16, 0.0, 1.0)
		_sombra.acerca(u * u)
		var k := lerpf(0.55, 1.0, u)
		var s := _sitio(0.0, 0.0)
		_sombra.transform = Transform3D(s.basis.scaled(Vector3(k, 1.0, k)), Vector3(s.origin.x * k, 0.012, s.origin.z * k))
		return
	# se hunde un poco, clava los dedos y se rompe
	var pasa := _t
	_mano.destello = FOGONAZO * maxf(0.0, 1.0 - pasa * 7.0)
	var k := smoothstep(0.0, 0.08, pasa)
	var alto := 0.50 + 0.30 * k + 0.22 * exp(-pasa * 14.0) * absf(sin(pasa * 26.0))
	_mano.transform = IdoloMano.en(Vector3.UP * alto, _hacia, -Vector3.UP * cos(VUELCA * k) - _aqui * sin(VUELCA * k), TALLA)
	_mano.pon(IdoloMano.ABIERTA)
	_mano.pon(IdoloMano.ZARPA, 0.30 * smoothstep(0.05, 0.30, pasa))
	_mano.suelta = clampf((pasa - APRIETA) / DESHACE, 0.0, 1.0)
