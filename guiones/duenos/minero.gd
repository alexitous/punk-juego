class_name Minero
extends Dueno
## El capitan de la mina de Luna Cobre, con la fruta Geoda. Lo suyo es el topetazo (TecnicaTopetazo): cubierto de cristal, embiste por un carril que se ve antes. No mira por donde va:
## si en ese carril hay una de las columnas de su pista (Malaquita) o su propio menhir, se estampa, la coraza salta en pedazos y se queda viendo las estrellas.

const LLAMADAS := ["¡Eh! ¿Y tu casco?", "Aquí se entra picando.", "Esta veta es mía.", "¡Cuidado con la cabeza!"]
const AY := ["¡¿Quién ha puesto eso ahí?!", "Veo las estrellas…", "Hoy no es mi día."]
const COLUMNAS := 4
const A_CUANTO := 6.8          ## metros del centro de su pista a cada columna
const ESTRELLADO := 2.8        ## segundos que se queda vendido si se estampa...
const TIERNO := 1.35           ## ...y por cuanto se multiplica lo que recibe mientras
const CONTRA_OTRA := 0.9       ## los que se queda sin hacer nada si topa con la barrera de quien juega
const TINTAS := {"topetazo": 3, "punos": 4, "grieta": 1, "prisma": 2, "menhir": 0}
const ORO := Color(1.0, 0.82, 0.26)

static var embisten: Array[Minero] = []      ## los que tienen un carril marcado o ya corren por el (Piloto)

var carril := Carril.new()
var columnas: Array[Malaquita] = []
var coraza: GeodaCoraza
var estampados := 0            ## veces que se ha estampado contra lo suyo, y que ha dado a alguien (pruebas)
var topetazos := 0

var _agacha := 0.0             ## 0..1, lo que lleva la cabeza baja
var _agacha_meta := 0.0
var _estrellas := 0.0
var _turno := 0


func _init() -> void:
	super()
	nombre = "El capitán de la mina"
	corto = "El capitán"
	primera = "geoda"
	salud = 345.0
	pesa = {"punos": 0.95, "grieta": 0.95, "topetazo": 1.6, "prisma": 0.95, "menhir": 0.5}      # equilibrio_dueno, 24 duelos: quien no lee nada le gana tres de cada cuatro a nivel 43, en 42 s


func _ready() -> void:
	super()
	add_child(carril)
	_pon_columnas()
	_propios.append(carril)      # al volver a su sitio se borra lo que no lo sea
	_propios.append_array(columnas)


func _exit_tree() -> void:
	embisten.erase(self)


func _carga_modelo() -> void:
	_piel = Uniforme.pintura("minero")
	_modelo = Uniforme.viste(_piel, "minero")
	_pinturas = [_piel]


func _equipa(id: String) -> void:
	super(id)
	repertorio.fruta[2] = TecnicaTopetazo.new()      # en lugar de la coraza: se la pone para embestir


func _nueva_cabeza() -> Cabeza:
	return CabezaMinero.new(self)


func tinte(t: Tecnica) -> Color:
	return TINTES[TINTAS.get(t.id, 4)]


func topetazo() -> TecnicaTopetazo:
	return repertorio.fruta[2]


# ---------------------------------------------------------------- las columnas

## A la misma distancia del centro, girando todas a la vez hasta que quepan
func _pon_columnas() -> void:
	var c := pista if pista.is_finite() else global_position
	var sitios: Array[Vector3] = []
	for giro in 12:
		sitios.clear()
		for k in COLUMNAS:
			sitios.append(c + Vector3(0.0, 0.0, -A_CUANTO).rotated(Vector3.UP, TAU * ((k + 0.5) / float(COLUMNAS) + giro / 48.0)))
		if Escenario.actual == null or sitios.all(func(p: Vector3) -> bool: return Escenario.actual.libre(p, 1.2)):
			break
	for p in sitios:
		var n := Malaquita.new()
		n.top_level = true
		n.ojo = humano
		add_child(n)
		n.global_position = Escenario.actual.sitio_libre(p, 1.0) if Escenario.actual else p
		n.rotation.y = randf() * TAU
		columnas.append(n)


## Con lo que topa yendo de un sitio al otro: una columna, su menhir o la barrera de quien juega
func topa(a: Vector3, b: Vector3, ficha: Choque.Ataque) -> Barrera:
	var suyo := _menhir()
	if suyo != null and not suyo.corta(a, b, TecnicaTopetazo.CENTRO).is_empty():
		return suyo
	return Barrera.detiene(get_tree(), a, b, TecnicaTopetazo.CENTRO, self, 1.0, ficha)


func _menhir() -> GeodaMenhir:
	for t in repertorio.fruta:
		if t is TecnicaMenhir and (t as TecnicaMenhir).en_pie():
			return (t as TecnicaMenhir).menhir
	return null


## Hasta donde llega el carril: donde topa con algo suyo, que se enciende, o el borde de su pista
func _mira_el_carril() -> void:
	var cual: Barrera = null
	if carril.visible and carril.hacia != Vector3.ZERO:
		var a := global_position + Vector3.UP
		var b := a + carril.hacia * TecnicaTopetazo.METROS
		var lejos := _al_borde(carril.hacia)
		var suyas: Array[Barrera] = []
		suyas.assign(columnas)
		if _menhir() != null:
			suyas.append(_menhir())
		for q in suyas:
			var c := q.corta(a, b, TecnicaTopetazo.CENTRO) if q.bloquea() else {}
			if not c.is_empty() and a.distance_to(c["punto"]) < lejos:
				lejos = a.distance_to(c["punto"])
				cual = q
		carril.llega(lejos)
	for q in columnas:
		q.llama = q == cual


## Metros hasta el borde de su pista en esa direccion
func _al_borde(hacia: Vector3) -> float:
	var d := _de_la_pista()
	var b := d.dot(hacia)
	var c := d.length_squared() - TecnicaTopetazo.BORDE * TecnicaTopetazo.BORDE
	return minf(TecnicaTopetazo.METROS, maxf(1.0, -b + sqrt(maxf(0.0, b * b - c)))) if pista.is_finite() else TecnicaTopetazo.METROS


func en_el_borde(hacia: Vector3) -> bool:
	var d := _de_la_pista()
	return d.length() > TecnicaTopetazo.BORDE and d.dot(hacia) > 0.0


# ---------------------------------------------------------------- embestir

func se_acoraza() -> void:
	if not is_instance_valid(coraza) or coraza.is_queued_for_deletion():
		coraza = GeodaCoraza.pon(self)
	coraza.queda = GeodaCoraza.DURA
	_agacha_meta = 1.0
	postura(true, 0.0, "cruz")


func se_yergue() -> void:
	_agacha_meta = 0.0
	postura(false)


func sin_coraza(rota: bool) -> void:
	if is_instance_valid(coraza) and not coraza.is_queued_for_deletion():
		if rota:
			GeodaTrozos.revienta(get_parent(), pecho(), 20, 0.35, 5.5, 0.32)
		coraza._acaba(not rota)
	coraza = null


## Cubierto y a la carrera no hay golpe que lo pare
func aturde(dura: float) -> void:
	if not topetazo().corriendo():
		super(dura)


## Se ha dado contra eso
func se_estampa(contra: Barrera, hacia: Vector3) -> void:
	var t := topetazo()
	t.deja()
	Sonido.toca("geoda_menhir", global_position)
	if humano != null and humano.camara != null:
		humano.camara.sacude(0.10, 0.45)
	if not (contra in columnas or contra == _menhir()):      # la ha puesto quien juega: se para, pero su coraza aguanta
		empuje = hacia * -4.0
		_aturdido = maxf(_aturdido, CONTRA_OTRA)
		gesto("dano")
		return
	estampados += 1
	if contra is Malaquita:
		(contra as Malaquita).rompe(hacia)
	else:
		(contra as GeodaMenhir)._rompe(5.0, true)
	Sonido.toca("geoda_rompe", pecho())
	GeodaTrozos.revienta(get_parent(), pecho(), 20, 0.35, 5.5, 0.32)
	Efectos.aro(get_parent(), global_position + Vector3.UP * 0.03, 3.0, ORO, 0.5, 0.24)
	empuje = hacia * -5.0
	dice(AY[(estampados - 1) % AY.size()], 2.2)
	atonta(ESTRELLADO, TIERNO)
	en_aire(true, "agacha")
	_estrellas = 0.3


func _se_repone() -> void:
	super()
	en_aire(false)


func _physics_process(dt: float) -> void:
	super(dt)
	_mira_el_carril()
	var va := carril.visible or topetazo().corriendo()
	if va != (self in embisten):
		if va:
			embisten.append(self)
		else:
			embisten.erase(self)
	if _agacha != _agacha_meta:
		_agacha = move_toward(_agacha, _agacha_meta, dt * tempo * 5.0)
		vuelco = 0.62 * smoothstep(0.0, 1.0, _agacha)


## Donde ponerse para que no le de: detras de la columna que tenga mas a mano o, si no llega a tiempo, a un lado. INF si no va con el (Piloto)
static func refugio(e: Luchador) -> Vector3:
	for m in embisten:
		if not is_instance_valid(m) or m.presa != e:
			continue
		var mejor := Vector3.INF
		for q in m.columnas:
			if not q.bloquea():
				continue
			var d := q.global_position - m.global_position
			d.y = 0.0
			var p := q.global_position + d.normalized() * (Malaquita.ESTORBA + 0.9)
			if d.length() > 1.5 and p.distance_to(e.global_position) < minf(4.5, mejor.distance_to(e.global_position)):
				mejor = p
		if mejor.is_finite():
			return mejor
		var lado := m.carril.hacia.cross(Vector3.UP)
		var va := e.global_position - m.global_position
		return e.global_position + lado * (2.0 if va.dot(lado) >= 0.0 else -2.0)
	return Vector3.INF


# ---------------------------------------------------------------- lo que canta

func anuncia(t: Tecnica, dura: float) -> void:
	super(t, dura)
	if t is TecnicaTopetazo:
		carril.sigue(self, presa, dura + TecnicaTopetazo.COGE, TecnicaTopetazo.METROS)


func _grito(t: Tecnica) -> String:
	return "¡Abran paso!" if t is TecnicaTopetazo else super(t)


func corta_la_frase() -> void:
	super()
	carril.quita()


func llama() -> void:
	dice(LLAMADAS[_turno % LLAMADAS.size()], 2.0)
	_turno += 1


func empieza() -> void:
	super()
	dice("¡Venga, a picar!", 1.5)
	aconseja.emit("Embiste sin mirar: que tenga una columna en el camino.")
	topetazo().recarga = 2.5


func lo_deja() -> void:
	dice("Y cierra al salir.", 2.0)


func gana() -> void:
	dice("Yo, la cabeza, la tengo dura.", 2.4)


func _cambia(cual: int) -> void:
	(cabeza as CabezaDueno).se_lo_piensa(1.3)
	dice("¡Una no basta!" if cual == 1 else "¡A cabezazos, si hace falta!", 1.5)
	var t := topetazo()
	if not t.activa:
		t.recarga = minf(t.recarga, 1.5)
	Efectos.aro(get_parent(), global_position + Vector3.UP * 0.03, 5.0, GeodaCristal.COLOR_MAGENTA, 0.7, 0.30)


func consejo(cual: int) -> String:
	return "Ahora embiste dos veces seguidas." if cual == 1 else "Tres seguidas. Y las columnas tardan en volver."


# ---------------------------------------------------------------- lo que se ve

func _process(dt: float) -> void:
	super(dt)
	if _tonto <= 0.0 or not _modelo.visible:
		return
	_estrellas -= dt * tempo
	if _estrellas <= 0.0:
		_estrellas = 0.30
		var a := Time.get_ticks_msec() * 0.006
		Efectos.chispas(get_parent(), global_position + Vector3(cos(a) * 0.35, 1.45, sin(a) * 0.35), Vector3.UP, ORO, 3)


# ---------------------------------------------------------------- recoger

func _recoge() -> void:
	topetazo().deja()
	topetazo().recarga = 0.0
	se_repone()
	carril.quita()
	se_yergue()
	sin_coraza(false)


## Cuando se va, sus columnas con el
func esconde(si: bool) -> void:
	super(si)
	for q in columnas:
		q.visible = not si


func a_su_sitio(donde: Vector3) -> void:
	_recoge()
	for q in columnas:
		q.entera()
	super(donde)


func _se_cae(dt: float) -> void:
	var antes := _caido_t
	super(dt)
	if antes < 0.02 and _caido_t >= 0.02:
		_recoge()
	if antes < 0.8 and _caido_t >= 0.8:
		dice("Me duele… la cabeza.", 2.6)


static func muestra(padre: Node3D) -> void:
	padre.add_child(Malaquita.dibujo())
	padre.add_child(GeodaCoraza.pieza("spine_03", GeodaCristal.pintura()))
	padre.add_child(Carril.dibujo())
