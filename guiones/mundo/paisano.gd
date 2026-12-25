class_name Paisano
extends Vecino
## Gente normal de la isla: pasea, trabaja en lo suyo y charla con quien se cruce. No pelea ni se le puede dar; si hay jaleo cerca, echa a correr. Al hablarle dice una cosa y
## vuelve a lo que hacia. Quien es, lo que lleva y lo que dice se sortean; adonde va se lo dice Poblacion.

enum Hace { ESTA, VA, CHARLA, HUYE }

const CORRE := 4.4                   ## metros por segundo de quien huye
const LEJOS := Vector2(7.0, 26.0)    ## metros de un sitio al siguiente...
const HUIDA := Vector2(13.0, 26.0)   ## ...y los que se aparta del jaleo
const SE_QUEDA := Vector2(4.0, 15.0) ## segundos en cada sitio
const CHARLA := Vector2(10.0, 26.0)
const SE_LE_PASA := 4.0              ## y los que espera, ya sin jaleo, a volver a lo suyo
const CEDE := 1.2                    ## metros a los que se para si tiene delante a quien juega
const HUECO := 0.5                   ## lo que tiene que haber libre donde se pare
const AL_HABLAR := 0.98              ## metros entre los dos que charlan
const TINTES: Array[Color] = [Color(0.86, 0.36, 0.22), Color(0.25, 0.42, 0.66), Color(0.92, 0.70, 0.20), Color(0.34, 0.56, 0.34), Color(0.62, 0.44, 0.68), Color(0.27, 0.52, 0.56),
	Color(0.90, 0.48, 0.52), Color(0.55, 0.38, 0.24), Color(0.44, 0.50, 0.60), Color(0.70, 0.62, 0.36)]
const ELLOS: Array[String] = ["vecino_1", "vecino_2", "vecino_3"]
const ELLAS: Array[String] = ["vecina_1", "vecina_2", "vecina_3"]
## la voz del vecino con nombre que tiene su cuerpo (SonidoDirector.VOCES)
const VOZ := {"vecino_1": "cartero", "vecino_2": "mariscador", "vecino_3": "barquero", "vecina_1": "globera", "vecina_2": "posadera", "vecina_3": "farera"}

var poblacion: Poblacion
var es := {}                         ## como Charlas.QUIENES: nombre, ropa y tinte; y lo que `lleva` colgado

var _hace := Hace.ESTA
var _rato := 0.0                     ## segundos que le quedan de lo que hace
var _gesto := 0.0
var _agacha := 0.0                   ## y agachado, recogiendo algo
var _meta := Vector3.ZERO
var _por := Vector3.INF              ## la esquina por la que pasa
var _busca := 0.0
var _atasco := 0.0
var _otro: Paisano:                  ## con quien charla, o a por quien va
	get:
		return _otro if is_instance_valid(_otro) else null


## Uno cualquiera. `ella`: para que salgan tantas como ellos
static func alguien(r: RandomNumberGenerator, ella: bool, usados: Dictionary) -> Dictionary:
	var ropa: String = (ELLAS if ella else ELLOS)[r.randi() % 3]
	var nombre := ""
	for k in 12:
		nombre = Charlas.NOMBRES[int(ella)][r.randi() % Charlas.NOMBRES[int(ella)].size()]
		if not usados.has(nombre):
			break
	usados[nombre] = true
	var lleva: Array[String] = []
	if ella:
		if r.randf() < 0.35:
			lleva.append("agujas")
		if r.randf() < 0.18:
			lleva.append("sombrero_espalda")
	else:
		var x := r.randf()
		if x < 0.55:
			lleva.append("sombrero" if x < 0.28 else "gorro")
		if r.randf() < 0.16:
			lleva.append("pipa")
	if r.randf() < 0.20:
		lleva.append("gafas")
	if lleva.size() < 2 and r.randf() < 0.42:
		lleva.append("cesta" if r.randf() < 0.65 else "cartera")
	return {"nombre": "%s, %s" % [nombre, Charlas.OFICIOS[r.randi() % Charlas.OFICIOS.size()][int(ella)]], "ropa": ropa, "tinte": TINTES[r.randi() % TINTES.size()], "lleva": lleva}


func _init(quien_es: Dictionary, donde: Vector3, hacia: float, p: Poblacion) -> void:
	es = quien_es
	poblacion = p
	quien = "paisano"
	mira = hacia
	position = donde
	rotation.y = hacia
	ve = 2.6
	teme = 11.0
	_rato = randf_range(1.0, SE_QUEDA.y)
	_gesto = randf_range(1.0, 5.0)


func datos() -> Dictionary:
	return es


func voz() -> String:
	return VOZ[es["ropa"]]


func _se_cuelga(d: Dictionary) -> void:
	for c: String in d["lleva"]:
		Uniforme.cuelga(_modelo, c, d["ropa"], d["tinte"])


func _ready() -> void:
	super()
	_repro.get_animation("jog").loop_mode = Animation.LOOP_LINEAR


## De lejos, ni se le dibuja
func atiende(a: Vector3, dt: float) -> void:
	visible = a.distance_to(global_position) < Poblacion.SE_VE
	super(a, dt)


## No hace nada que no se pueda dejar para charlar
func libre() -> bool:
	return _hace == Hace.ESTA and not hablando and not asustado and _otro == null and _agacha <= 0.0


func charlando() -> bool:
	return _hace == Hace.CHARLA


func huyendo() -> bool:
	return _hace == Hace.HUYE


# ---------------------------------------------------------------- lo que hace

## Se acerca a ese, que lo espera, y se ponen a charlar
func va_con(o: Paisano) -> void:
	var d := global_position - o.global_position
	d.y = 0.0
	_otro = o
	o._otro = self
	o._rato = 40.0
	_sale_hacia(o.global_position + (d.normalized() if d.length() > 0.1 else Vector3.BACK) * AL_HABLAR)


## Ya estan juntos
func charla(o: Paisano, dura: float) -> void:
	for par: Array in [[self, o], [o, self]]:
		var a: Paisano = par[0]
		var d: Vector3 = par[1].position - a.position
		a._otro = par[1]
		a._hace = Hace.CHARLA
		a._rato = dura
		a._gesto = randf_range(0.6, 4.0)
		a.mira = atan2(d.x, d.z)
		a._mueve(false)


func _sale_hacia(a: Vector3) -> void:
	_hace = Hace.VA
	_meta = a
	_busca = 0.0
	_atasco = 0.0


func _se_queda() -> void:
	_deja_al_otro()
	_hace = Hace.ESTA
	_rato = randf_range(SE_QUEDA.x, SE_QUEDA.y)
	_gesto = randf_range(0.8, 4.0)
	gira = GIRA


func _deja_al_otro() -> void:
	var o := _otro
	_otro = null
	if o != null and o._otro == self:
		o._otro = null
		if o._hace != Hace.HUYE:
			o._hace = Hace.ESTA
			o._rato = randf_range(1.0, 5.0)


## Se le ha acabado el rato: casi siempre, a otra parte
func _otra_cosa() -> void:
	_deja_al_otro()
	var p := poblacion.sitio(global_position, LEJOS, HUECO)
	if p.is_finite() and randf() < 0.85:
		_sale_hacia(p)
	else:
		_se_queda()
		mira += randf_range(-1.6, 1.6)


func _huye() -> void:
	_deja_al_otro()
	_agacha = 0.0
	_haciendo = ""
	_hace = Hace.HUYE
	gira = 9.0
	var p := poblacion.lejos_de(jaleo, global_position, HUIDA)
	_meta = p if p.is_finite() else global_position      # sin salida: se agacha donde esta
	_busca = 0.0
	_atasco = 0.0
	_rato = SE_LE_PASA


## Lo quitan de donde estaba (Derrumbes): desde ahi, otro camino
func ponte(p: Vector3) -> void:
	global_position = Vector3(p.x, global_position.y, p.z)
	_busca = 0.0
	_atasco = 0.0


func _pasea(lejos: float, dt: float) -> bool:
	if asustado:
		if _hace != Hace.HUYE:
			_huye()
		_rato = SE_LE_PASA
	var anda := false
	ve = 0.0 if _hace == Hace.CHARLA else 2.6      # a media charla no se vuelve a mirar a quien pasa
	if _hace == Hace.HUYE:
		anda = _camina(CORRE, dt)
		if not anda:
			_rato -= dt
			if asustado and jaleo.is_finite() and jaleo.distance_to(global_position) < teme * 0.7 and _meta.distance_to(global_position) < 0.5:      # el jaleo se ha venido detras
				_huye()
			elif _rato <= 0.0:
				_se_queda()
				_vuelve()
	elif hablando:
		_agacha = 0.0
	elif _hace == Hace.VA:
		if not _estorba(lejos):
			anda = _camina(PASEA, dt)
			if not anda:
				_llega()
	else:
		_rato -= dt
		if _agacha > 0.0:
			_agacha -= dt
			if _agacha <= 0.0:
				_vuelve()
		elif _rato <= 0.0:
			_otra_cosa()
		else:
			_gesto -= dt
			if _gesto <= 0.0:
				_hace_algo()
	_mueve(anda)
	return anda


func _llega() -> void:
	var o := _otro
	if o != null and o._otro == self and o._hace == Hace.ESTA and not o.hablando and o.global_position.distance_to(global_position) < 1.8:
		charla(o, randf_range(CHARLA.x, CHARLA.y))
	else:
		_se_queda()


## Charlando mueve las manos; solo, senala algo, saluda o se agacha a por ello
func _hace_algo() -> void:
	_gesto = randf_range(2.0, 6.0)
	if _hace == Hace.CHARLA:
		gesto("alza" if randf() < 0.7 else "apunta", randf_range(0.8, 1.15))
		return
	var x := randf()
	if x < 0.45:
		_agacha = randf_range(2.0, 4.5)
		_gesto = _agacha + 1.5
		_vuelve()
	elif x < 0.70:
		gesto("apunta" if randf() < 0.5 else "alza", 0.9)
	else:
		mira += randf_range(-1.4, 1.4)


## Quien juega esta en medio
func _estorba(lejos: float) -> bool:
	if lejos > CEDE or _por == Vector3.INF:
		return false
	var d: Vector3 = poblacion.juego.jugador.global_position - global_position
	return absf(angle_difference(atan2(d.x, d.z), mira)) < 1.2


## Un paso hacia donde va, rodeando las paredes. false: ha llegado, o no hay manera
func _camina(v: float, dt: float) -> bool:
	var falta := _meta - global_position
	falta.y = 0.0
	if falta.length() < 0.25 or Escenario.actual == null:
		return false
	_busca -= dt
	var h := _por - global_position if _por.is_finite() else Vector3.ZERO
	h.y = 0.0
	if _busca <= 0.0 or h.length() < 0.3:      # el camino solo se busca al doblar cada esquina
		_busca = 3.0
		_por = Escenario.actual.camino(global_position, _meta)
		h = _por - global_position
		h.y = 0.0
	if h.length() < 0.02:
		return false
	mira = atan2(h.x, h.z)
	if absf(angle_difference(rotation.y, mira)) < 0.8:      # antes se vuelve
		var q := global_position + h.normalized() * minf(v * dt, h.length())
		if Escenario.actual.libre(q, 0.22):
			global_position = Vector3(q.x, global_position.y, q.z)
			_atasco = 0.0
		else:
			_atasco += dt
			if _atasco > 0.7:
				_meta = global_position
				return false
	return true


## Cambia de toma solo si cambia de paso
func _mueve(si: bool) -> void:
	if si != _anda:
		_anda = si
		if _haciendo == "" or si:
			_vuelve()


func _vuelve() -> void:
	_haciendo = ""
	if _anda:
		var corre := _hace == Hace.HUYE
		var toma := "jog" if corre else "walk"
		_repro.play(toma, FUNDE, (CORRE / 4.825 if corre else PASEA / ZANCADA) * _repro.get_animation(toma).length)
	else:
		_repro.play("agacha" if _agacha > 0.0 or _hace == Hace.HUYE else "idle", FUNDE)
