class_name VerbenaCanon
extends Node3D
## Cannon de circo, de carton, que escupe confeti. Aparece de un bote al lado de quien lo llama, se encoge, y dispara.
## Al reves: le da un hipo, se vuelve hacia su duenno, se queda mirandolo... y dispara. Se ocupa de si mismo hasta que se pliega.

signal disparado(al_reves: bool)

const ALCANCE := 5.0             ## metros por delante de la boca
const MEDIO := 0.44              ## radianes a cada lado: 25 grados
const RAPIDEZ := 17.0            ## m/s a los que avanza el confeti
const DANO := 3.0
const EMPUJE := 5.0
const ATURDE := 0.6
const GORRO := 1.9               ## segundos que se queda puesto el gorro de fiesta
const SALE := 0.15               ## aparece
const ENCOGE := 0.27             ## coge fuerza
const HIPO := 0.12               ## al reves: amaga y no sale nada...
const GIRA := 0.17               ## ...se da la vuelta...
const MIRA := 0.40               ## ...y se queda mirandolo
const QUEDA := 0.75              ## segundos que sigue ahi despues de disparar
const PLIEGA := 0.22
const EL_SENTADO := 0.95         ## segundos en el suelo de quien se lleva su propio confeti
const CULATA := 0.75             ## el abanico se mide desde detras: a quien este pegado al cannon tambien le da

var quien: Luchador
var al_reves := false
var rumbo := 0.0                 ## hacia donde apunta
var ficha: Choque.Ataque
var alcanzados: Array[Luchador] = []

var _t := 0.0
var _tiro := -1.0                ## segundos desde que disparo; negativo, todavia no
var _parado := false
var _hipo := false
var _papeles: VerbenaPapeles
var _muelle := 0.0               ## cuanto se ha estirado el tubo: negativo, encogido
var _va := 0.0
var _culatazo := 0.0
var _tubo: Node3D
var _ruedas: MeshInstance3D
var _boom: MeshInstance3D
var _suelo: VerbenaSuelo


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_tubo = VerbenaPiezas.pieza("canon")
	_tubo.position.y = 0.56
	add_child(_tubo)
	_ruedas = VerbenaPiezas.pieza("ruedas")
	add_child(_ruedas)
	_boom = VerbenaPiezas.pieza("estallido")
	_boom.visible = false
	add_child(_boom)
	_suelo = VerbenaSuelo.crea(VerbenaSuelo.ABANICO, ALCANCE + CULATA, 0.0)
	_suelo.material_override.set_shader_parameter("medio", MEDIO)
	_suelo.position.z = -CULATA
	add_child(_suelo)
	rotation.y = rumbo
	scale = Vector3.ONE * 0.01
	if quien != null:
		ficha = Choque.nuevo(quien, "confeti", _anula)


static func muestra(padre: Node3D) -> void:
	VerbenaPiezas.muestra(padre, ["canon", "ruedas", "estallido", "gorro"])


## Segundos que pasan desde que sale hasta que dispara
func espera() -> float:
	return SALE + ENCOGE + (HIPO + GIRA + MIRA if al_reves else 0.0)


func frente() -> Vector3:
	return Vector3(sin(rumbo), 0.0, cos(rumbo))


## Otro ataque ha parado el confeti: los papeles tampoco pasan de ahi
func _anula(punto: Vector3, _por: Choque.Ataque) -> void:
	_parado = true
	_topan(punto)


func _topan(punto: Vector3) -> void:
	if is_instance_valid(_papeles):
		_papeles.corta(frente(), (punto - global_position).dot(frente()) - 0.75)


func _physics_process(dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	_t += dt
	if _tiro < 0.0:
		_apunta(dt)
		if _t >= espera():
			_dispara()
		return
	_tiro += dt
	if not al_reves and not _parado and _tiro * RAPIDEZ < ALCANCE + 1.5:
		_avanza()
	if _tiro >= QUEDA + PLIEGA:
		queue_free()


## Al reves, tras el hipo se vuelve hacia su duenno
func _apunta(_dt: float) -> void:
	var u := _t - SALE - ENCOGE - HIPO
	if al_reves and not _hipo and _t >= SALE + ENCOGE:   # amaga: le salen dos papelitos sin fuerza
		_hipo = true
		_va = 7.0
		VerbenaPapeles.lanza(get_parent(), global_position + Vector3.UP * 0.82 + frente() * 0.85, frente() + Vector3.UP * 0.8, 3, 2.6, 0.5, 1.3, 1.2)
	if al_reves and u > 0.0:
		var d := quien.global_position - global_position
		var k := clampf(u / GIRA, 0.0, 1.0)
		rotation.y = rumbo + wrapf(atan2(d.x, d.z) - rumbo, 0.0, TAU) * (k * k * (3.0 - 2.0 * k)) + 0.35 * sin(clampf((u - GIRA) / 0.22, 0.0, 1.0) * TAU) * float(k >= 1.0) * exp(-(u - GIRA) * 9.0)


func _dispara() -> void:
	_tiro = 0.0
	_va = 26.0
	_culatazo = 1.0
	if al_reves:
		var d := quien.global_position - global_position
		rumbo = atan2(d.x, d.z)
		rotation.y = rumbo
	var boca := global_position + Vector3.UP * 0.82 + frente() * 0.75
	_papeles = VerbenaPapeles.lanza(get_parent(), boca, frente() + Vector3.UP * 0.34, 46, 16.0, MEDIO + 0.08, 3.2, 1.5)
	if quien is Jugador:
		(quien as Jugador).camara.sacude(0.075, 0.35)
	disparado.emit(al_reves)
	if al_reves:
		_a_el()


## El confeti se abre como una ola: a cada uno le llega cuando pasa por donde esta
func _avanza() -> void:
	var desde := global_position - frente() * CULATA
	var llega := minf(_tiro * RAPIDEZ + 1.0, ALCANCE) + CULATA
	ficha.arco(desde, frente(), llega, cos(MEDIO), 1.9)
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		var suya := e is VerbenaPinata and e.bando == quien.bando
		if (e.bando == quien.bando and not suya) or not e.en_pie() or e in alcanzados or absf(e.global_position.y - quien.global_position.y) > 2.4:
			continue
		var d := e.global_position - desde
		d.y = 0.0
		if d.length() - e.radio > llega or d.dot(frente()) < 0.0 or absf(d.signed_angle_to(frente(), Vector3.UP)) > MEDIO + asin(clampf(e.radio / maxf(d.length(), 0.4), 0.0, 1.0)):
			continue
		alcanzados.append(e)
		var a := global_position + Vector3.UP * 0.9
		var q := Barrera.detiene(get_tree(), a, e.pecho(), 0.05, quien, 1.0, ficha)
		if q != null:
			var c := q.corta(a, e.pecho(), 0.05)
			if not c.is_empty() and absf(d.signed_angle_to(frente(), Vector3.UP)) < 0.22:
				_topan(c["punto"])
			continue
		if not ficha.ahora():
			return
		if suya:
			e.recibe(99.0, d, 3.0)
			continue
		e.recibe(DANO, d, EMPUJE)
		e.aturde(ATURDE)
		_de_fiesta(e)


## A quien le da se le pone un gorro de cucurucho y no puede hacer otra cosa que bailar
static func _de_fiesta(e: Luchador) -> void:
	if e is VerbenaPinata or not e.en_pie() or e.preso:
		return
	var c := VerbenaCuerpo.de(e)
	if c != null:
		c.pon(VerbenaCuerpo.FIESTA, ATURDE + 0.05, 0.06)
		c.gorro("gorro", GORRO)


## Se lo lleva el: al suelo de culo, con el gorro puesto
func _a_el() -> void:
	if not quien.en_pie() or quien.intocable:
		return
	quien.recibe(DANO, frente(), 8.5)
	quien.aturde(EL_SENTADO / (quien as Jugador).aguante if quien is Jugador else EL_SENTADO)
	alcanzados.append(quien)
	var c := VerbenaCuerpo.de(quien)
	if c != null:
		c.resbala(EL_SENTADO)
		c.gorro("gorro", GORRO + 0.7)


func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	# el tubo es un muelle: se encoge para coger fuerza y al disparar se pasa de largo
	var quiere := 0.0
	if _tiro < 0.0 and _t > SALE:
		var u := _t - SALE
		quiere = -0.34 * smoothstep(0.0, ENCOGE, u)
		if al_reves and u > ENCOGE:
			quiere = -0.05 if u < ENCOGE + HIPO + GIRA else -0.40 * smoothstep(0.0, MIRA, u - ENCOGE - HIPO - GIRA)
	for paso in 2:
		_va += ((quiere - _muelle) * 900.0 - _va * 17.0) * dt * 0.5
		_muelle += _va * dt * 0.5
	_muelle = clampf(_muelle, -0.5, 0.75)
	var tiembla := 0.02 * sin(_t * 95.0) * clampf(-_muelle * 4.0, 0.0, 1.0)
	_culatazo *= exp(-6.0 * dt)
	var gordo := 1.0 - _muelle * 0.75
	_tubo.transform = Transform3D(Basis(Vector3.RIGHT, -0.24 - 0.30 * _culatazo) * Basis.from_scale(Vector3(gordo, gordo, 1.0 + _muelle)), Vector3(tiembla, 0.56 + absf(tiembla), -0.30 * _culatazo))
	_ruedas.position.z = -0.30 * _culatazo
	# aparece de un bote y se pliega como la caja que es
	var nace := clampf(_t / SALE, 0.0, 1.0)
	var s := nace * (1.0 + 0.55 * sin(nace * PI))
	var plano := clampf((_tiro - QUEDA) / PLIEGA, 0.0, 1.0)
	scale = Vector3(s * (1.0 + 0.35 * plano), maxf(0.01, s * (1.0 - plano * plano)), s) * maxf(0.01, 1.0 - smoothstep(0.65, 1.0, plano))
	_suelo.abre = smoothstep(0.0, SALE + ENCOGE, _t)
	_suelo.borra = clampf(_tiro / 0.25, 0.0, 1.0)
	_boom.visible = _tiro >= 0.0 and _tiro < 0.20
	if _boom.visible:
		var k := clampf(_tiro / 0.05, 0.0, 1.0) * (1.0 - smoothstep(0.10, 0.20, _tiro))
		_boom.transform = Transform3D(Basis(Vector3.BACK, _tiro * 3.0) * Basis.from_scale(Vector3.ONE * maxf(k * 0.95, 0.01)), Vector3(0.0, 0.84, 0.98))
