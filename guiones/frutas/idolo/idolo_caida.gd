class_name IdoloCaida
extends Node3D
## Final de Despertar: la mascara salta por encima de todos creciendo hasta los seis metros, se planta detras del rival, mirando hacia aqui,
## y se vence de cara contra el suelo. Deja su cara marcada, se deshace y se borra sola.

const SUBE := 0.52             ## segundos en saltar, crecer y echarse hacia atras
const CAE := 0.32
const TALLA := 1.5
const RADIO := 6.0
const DANO := 62.0
const EMPUJE := 10.0
const ELEVA := 5.0
const ASOMA := 0.18            ## segundos antes de dar en que ya choca con otros ataques
const APRIETA := 0.75
const DESHACE := 0.80
const CANTO := 0.80            ## media anchura de canto: lo que queda del suelo a los ojos cuando esta tumbada
const SALTA := 2.2             ## metros que pasa por encima de la recta
const ALEJA := 4.6             ## para que quepa de pie
const SUELTA := 0.55           ## segundos tras el golpe en que la camara vuelve
const MARCA := 3.0             ## lo que tarda en borrarse la cara del suelo

var quien: Jugador
var caida := false
var rota := false
var _hacia := Vector3.FORWARD
var _desde := Transform3D()
var _t := 0.0
var _mascara: IdoloMascara
var _sombra: IdoloHuella
var _sujeta := true            ## todavia retira la camara
var _ficha: Choque.Ataque


static func lanza(quien_: Jugador, donde: Vector3, hacia: Vector3, desde: Transform3D) -> IdoloCaida:
	var g := IdoloCaida.new()
	g.quien = quien_
	g._hacia = hacia
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	g.position = Vector3(donde.x, 0.0, donde.z)
	g._desde = desde.translated(-g.position)
	g._mascara = IdoloMascara.crea(TALLA)
	g._mascara.parpado = 1.0
	g._mascara.calor = 0.95
	g.add_child(g._mascara)
	g._ficha = Choque.nuevo(quien_, "despertar", g._anula)
	quien_.get_parent().add_child(g)
	g._sombra = IdoloHuella.sombra(g, g._tumbada(), IdoloMascara.malla())
	IdoloCascotes.rajas(quien_.get_parent(), g.position, RADIO * 0.7, SUBE + CAE)
	g._coloca()
	return g


## La camara se retira mientras la mascara esta en pie, y vuelve aunque esto se borre de golpe
func _retira() -> void:
	if not _sujeta or not is_instance_valid(quien):
		return
	if (caida and _t > SUELTA) or rota or quien.repertorio.id_fruta != "idolo":
		_sujeta = false
		if quien.repertorio.en_marcha() == null:
			quien.camara.aleja = 0.0
		return
	quien.camara.aleja = maxf(quien.camara.aleja, ALEJA)


func _exit_tree() -> void:
	if _sujeta and is_instance_valid(quien):
		_sujeta = false
		if quien.repertorio.en_marcha() == null:
			quien.camara.aleja = 0.0


func _physics_process(dt: float) -> void:
	_t += dt
	_retira()
	if caida or rota:
		return
	if not is_instance_valid(quien):
		queue_free()
		return
	if _t > SUBE + CAE - ASOMA:
		_ficha.disco(global_position, RADIO, 3.0)
	if _t >= SUBE + CAE and _ficha.ahora():
		_ficha.vivo = false
		_golpea()


## Un ataque igual de fuerte la parte en el aire
func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	rota = true
	_t = 0.0
	_sombra.queue_free()
	IdoloCascotes.salta(get_parent(), global_position + Vector3.UP * 2.0, 14, 1.8, 4.5, 0.55, 1.3)


func _golpea() -> void:
	caida = true
	_t = 0.0
	_sombra.queue_free()
	_mascara.destello = 1.0
	IdoloHuella.marca(quien, global_transform * _tumbada(), IdoloMascara.malla(), false, MARCA)
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == quien.bando or not e.en_pie() or e.intocable:
			continue
		var d := e.global_position - global_position
		d.y = 0.0
		if d.length() > RADIO + e.radio * 0.5 or Barrera.detiene(get_tree(), global_position + Vector3.UP, e.pecho(), 0.0, quien) != null:
			continue
		e.recibe(DANO, d if d.length() > 0.05 else _hacia, EMPUJE)
		e.eleva(ELEVA)
	IdoloCascotes.machaca(get_parent(), global_position, RADIO * 0.86, 3.0, 2.2)
	Efectos.aro(get_parent(), global_position, RADIO, IdoloCascotes.PIEDRA, 0.70, 0.12)
	quien.camara.sacude(0.22, 0.75)


func _process(_dt: float) -> void:
	_coloca()
	if (rota and _t > DESHACE) or (caida and _t > APRIETA + DESHACE):
		queue_free()


## De pie sobre la barbilla, al otro lado del rival y de cara hacia aqui; vencida esos radianes hacia nosotros
func _vence(a: float, alza: float) -> Transform3D:
	var aqui := -_hacia
	var arriba := Vector3.UP * cos(a) + aqui * sin(a)
	var mira := aqui * cos(a) - Vector3.UP * sin(a)
	var barbilla := _hacia * 3.0 + Vector3.UP * (alza + CANTO * maxf(0.0, sin(a)))
	return Transform3D(Basis(arriba.cross(mira), arriba, mira).scaled(Vector3.ONE * TALLA), barbilla - arriba * IdoloMascara.BARBILLA * TALLA)


func _tumbada() -> Transform3D:
	return _vence(PI * 0.5, 0.0)


func _coloca() -> void:
	if rota:
		_mascara.suelta = clampf(_t / DESHACE, 0.0, 1.0)
		return
	if caida:
		_mascara.destello = maxf(0.0, 1.0 - _t * 5.0)
		_mascara.transform = _vence(PI * 0.5, 0.30 * exp(-_t * 11.0) * absf(sin(_t * 22.0)))
		_mascara.suelta = clampf((_t - APRIETA) / DESHACE, 0.0, 1.0)
		return
	var u := clampf(_t / SUBE, 0.0, 1.0)
	var c := clampf((_t - SUBE) / CAE, 0.0, 1.0)
	if is_instance_valid(_sombra):
		_sombra.acerca(maxf(0.25 * u, c))
	if u < 1.0:
		# salta por encima, crece y se echa hacia atras. Como tiene dos caras, no hace falta que se de la vuelta
		var k := 1.0 - pow(1.0 - u, 2.2)
		var pie := _vence(-0.24, 0.7)
		var talla := lerpf(_desde.basis.get_scale().y, TALLA, k)
		var inclina := lerpf(0.0, 0.24, k)
		var arriba := Vector3.UP * cos(inclina) + _hacia * sin(inclina)
		var mira := -_hacia * cos(inclina) + Vector3.UP * sin(inclina)
		_mascara.transform = Transform3D(Basis(arriba.cross(mira), arriba, mira).scaled(Vector3.ONE * talla), _desde.origin.lerp(pie.origin, k) + Vector3.UP * SALTA * sin(k * PI))
		_mascara.boca = k
	else:
		_mascara.transform = _vence(lerpf(-0.24, PI * 0.5, c * c), 0.7 * (1.0 - c))
		_mascara.boca = 1.0 - c * 0.5
