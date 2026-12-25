class_name Herrera
extends Dueno
## La herrera de Yunque, con la fruta Forja. Fria, los golpes le rebotan; pero cada ataque la calienta, y a golpes tambien. Al rojo es blanda, y lo sabe: va a templarse a una de
## sus tres pilas de agua (Pila, TecnicaAlAgua). Si llega vuelve a ser dura, y el vapor quema a quien tenga al lado; si antes le dan lo bastante, se dobla y se queda vendida.

const LLAMADAS := ["¡Ojo con las chispas!", "¿Traes encargo o estorbas?", "El hierro no espera a nadie.", "Aparta, que esto quema."]
const PILAS := 3
const A_CUANTO := 8.2          ## metros del centro de su pista a cada pila
const DURA := 0.55             ## lo que le llega de un golpe en frio...
const BLANDA := 1.15           ## ...y al rojo
const DOBLA := 0.055           ## parte de su vida que hay que quitarle al rojo para que se doble
const DOBLADA := 2.8           ## segundos que se queda vendida...
const TIERNA := 1.35           ## ...y por cuanto se multiplica lo que recibe mientras
const POR_ATAQUE: Array[float] = [0.34, 0.34, 0.50]      ## lo que la calienta cada ataque suyo, en cada fase
const A_GOLPES := 4.0          ## y cada golpe que recibe en frio, por la parte de la vida que le quite
const VAPOR := 3.0             ## metros a los que quema al templarse
const QUEMA := 13.0
const TINTAS := {"filo": 4, "alagua": 2, "bombarda": 3, "torbellino": 1, "arpon": 0}
const HIERRO := Color(0.62, 0.68, 0.78)
const ROJO := Color(1.0, 0.46, 0.12)
const AZUL := Color(0.24, 0.62, 0.95)
const SOMBRA := Color(0.70, 0.63, 0.72)      ## la de cualquiera (personaje.gdshader)

var calor := 0.0               ## 0..1; en 1, al rojo
var pilas: Array[Pila] = []
var templadas := 0             ## veces que ha llegado al agua (pruebas)
var dobladas := 0              ## y que la han doblado antes
var rebotes := 0

var _lleva := 0.0              ## parte de la vida que le han quitado al rojo
var _visto := 0.0              ## el calor que se le ve
var _clanc := 0.0
var _chispea := 0.0
var _al_rojo_vista := false
var _carril := Carril.new()
var _turno := 0


func _init() -> void:
	super()
	nombre = "La herrera de Yunque"
	corto = "La herrera"
	primera = "forja"
	salud = 370.0
	pesa = {"filo": 0.85, "bombarda": 0.92, "torbellino": 0.78, "arpon": 0.95, "alagua": 1.2, "ascua": 1.1}      # equilibrio_dueno, 16 duelos: quien no lee nada le gana el 81 % a nivel 36, en 46 s


func _ready() -> void:
	super()
	add_child(_carril)
	_pon_pilas()
	_propios.append(_carril)      # al volver a su sitio se borra lo que no lo sea
	_propios.append_array(pilas)


func _carga_modelo() -> void:
	_piel = Uniforme.pintura("herrera")
	_modelo = Uniforme.viste(_piel, "herrera")
	_pinturas = [_piel]


func _equipa(id: String) -> void:
	super(id)
	repertorio.fruta[1] = TecnicaAlAgua.new()      # en lugar de la rafaga: de lejos ya tiene el mortero


func _nueva_cabeza() -> Cabeza:
	return CabezaHerrera.new(self)


func tinte(t: Tecnica) -> Color:
	return TINTES[TINTAS.get(t.id, 4)]


# ---------------------------------------------------------------- las pilas

## Tres, a la misma distancia del centro, girando las tres a la vez hasta que quepan
func _pon_pilas() -> void:
	var c := pista if pista.is_finite() else global_position
	var sitios: Array[Vector3] = []
	for giro in 12:
		sitios.clear()
		for k in PILAS:
			sitios.append(c + Vector3(0.0, 0.0, -A_CUANTO).rotated(Vector3.UP, TAU * (k / float(PILAS) + giro / 36.0)))
		if Escenario.actual == null or sitios.all(func(p: Vector3) -> bool: return Escenario.actual.libre(p, Pila.RADIO)):
			break
	for p in sitios:
		var n := Pila.new()
		n.top_level = true
		add_child(n)
		n.global_position = Escenario.actual.sitio_libre(p, Pila.RADIO) if Escenario.actual else p
		pilas.append(n)


# ---------------------------------------------------------------- el calor

func al_rojo() -> bool:
	return calor >= 1.0


func doblada() -> bool:
	return _tonto > 0.0


func calienta(cuanto: float) -> void:
	if al_rojo() or doblada() or espera or not en_pie():
		return
	calor = minf(1.0, calor + cuanto)
	if not al_rojo():
		return
	_lleva = 0.0
	Sonido.toca("forja_carga", pecho())
	Efectos.aro(get_parent(), global_position + Vector3.UP * 0.03, 3.0, ROJO, 0.5)
	if not _al_rojo_vista:
		_al_rojo_vista = true
		aconseja.emit("Al rojo es blanda: ¡que no llegue al agua!")


## Ha acabado un ataque
func ha_atacado(t: Tecnica) -> void:
	if not t is TecnicaAlAgua:
		calienta(POR_ATAQUE[mini(fase, 2)])


func recibe(cantidad: float, direccion: Vector3, fuerza := 3.0) -> void:
	if not en_pie() or intocable or a_salvo > 0.0 or espera or doblada():
		super(cantidad, direccion, fuerza)
		return
	var antes := vida
	var roja := al_rojo()
	if not roja:
		_suena(direccion)
	super(cantidad * (BLANDA if roja else DURA), direccion, fuerza * (1.0 if roja else 0.5))
	var quita := (antes - vida) / vida_maxima
	if quita <= 0.0 or not en_pie():
		return
	if not roja:
		calienta(quita * A_GOLPES)
	elif al_rojo():
		_lleva += quita
		if _lleva >= DOBLA:
			_se_dobla()


func _suena(direccion: Vector3) -> void:
	rebotes += 1
	Sonido.toca("golpe_bronce", pecho())
	Efectos.chispas(get_parent(), pecho(), (Vector3.UP * 0.5 - direccion).normalized(), HIERRO.lightened(0.3), 6)
	if marcador != null and _clanc <= 0.0:
		_clanc = 0.6
		marcador.texto(global_position + Vector3.UP * (alto + 0.45), "¡clanc!", HIERRO)


func _se_dobla() -> void:
	dobladas += 1
	_deja_el_agua()
	dice("¡Ay, que me doblo!", 1.8)
	atonta(DOBLADA, TIERNA)
	en_aire(true, "agacha")
	Sonido.toca("forja_da", pecho())
	Efectos.chispas(get_parent(), pecho(), Vector3.UP, ROJO, 26)
	Efectos.aro(get_parent(), global_position + Vector3.UP * 0.03, 2.6, ROJO, 0.5)


func _se_repone() -> void:
	super()
	calor = 0.0
	_lleva = 0.0
	en_aire(false)


## Ha llegado al agua
func templa(p: Pila) -> void:
	templadas += 1
	calor = 0.0
	_lleva = 0.0
	p.hierve()
	dice("¡Templada!", 1.4)
	Sonido.toca("mecha", global_position)
	Sonido.toca("abismo_revienta", global_position)
	Efectos.humo(get_parent(), global_position + Vector3.UP * 0.4, Color(0.94, 0.96, 0.98), 22, 0.62, 5.5, 1.1, 2.4)
	Efectos.aro(get_parent(), global_position + Vector3.UP * 0.05, VAPOR, AZUL, 0.5)
	for e: Luchador in PliegoPapel.rivales(self):
		var d := e.global_position - global_position
		d.y = 0.0
		if d.length() < VAPOR + e.radio and Barrera.detiene(get_tree(), pecho(), e.pecho(), 0.0, self) == null:
			Autoria.pon(self, Autoria.FRUTA, "alagua")
			e.recibe(QUEMA, d if d.length() > 0.05 else global_basis.z, 8.0)
			Autoria.quita()


## A cual va: la mas cerca de las que tienen agua, sin contar la que tenga al lado, que no daria tiempo a nada
func pila_que_toca() -> Pila:
	var mejor: Pila = null
	var cuanto := INF
	for p in pilas:
		var d := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
		if d < TecnicaAlAgua.LEJOS or not p.llena():
			d += 40.0
		if d < cuanto:
			cuanto = d
			mejor = p
	return mejor


func _deja_el_agua() -> void:
	for t in repertorio.fruta:
		if t is TecnicaAlAgua:
			t.deja()


func _physics_process(dt: float) -> void:
	super(dt)
	dt *= tempo
	_clanc -= dt
	if doblada():
		calor = clampf(_tonto / DOBLADA, 0.0, 0.99)
	elif al_rojo() and not espera and puede_actuar() and repertorio.en_marcha() == null:
		(cabeza as CabezaHerrera).al_agua()


# ---------------------------------------------------------------- lo que canta

func anuncia(t: Tecnica, dura: float) -> void:
	super(t, dura)
	if t is TecnicaAlAgua:
		(t as TecnicaAlAgua).elige(self)


func _grito(t: Tecnica) -> String:
	return "¡Al agua!" if t is TecnicaAlAgua else super(t)


func corta_la_frase() -> void:
	super()
	_carril.quita()
	for p in pilas:
		p.llama = false


func llama() -> void:
	dice(LLAMADAS[_turno % LLAMADAS.size()], 2.0)
	_turno += 1


func empieza() -> void:
	super()
	dice("¡A ver de qué estás hecho!", 1.5)
	aconseja.emit("Fría, los golpes le rebotan. Al rojo, no.")


func lo_deja() -> void:
	dice("Vuelve cuando estés templado.", 2.0)


func gana() -> void:
	dice("Otro que no aguanta el calor.", 2.4)


func _cambia(cual: int) -> void:
	(cabeza as CabezaDueno).se_lo_piensa(1.3)
	_deja_el_agua()
	if not doblada():
		calor = 0.0
	_lleva = 0.0
	dice("¡Más carbón!" if cual == 1 else "¡Fuelle a fondo!", 1.5)
	Efectos.aro(get_parent(), global_position + Vector3.UP * 0.03, 5.0, ROJO, 0.7, 0.30)


func consejo(cual: int) -> String:
	return "Ahora gotea hierro: córtale el paso por delante." if cual == 1 else "Con dos ataques ya está al rojo."


# ---------------------------------------------------------------- lo que se ve

func _process(dt: float) -> void:
	super(dt)
	_visto = move_toward(_visto, calor if en_pie() else 0.0, dt * 2.5)
	var arde := smoothstep(0.75, 1.0, _visto)
	_piel.set_shader_parameter("bronce", _visto if _visto > 0.03 else 0.0)
	_piel.set_shader_parameter("tono_bronce", Color(0.62, 0.13, 0.06).lerp(Color(1.0, 0.50, 0.13), arde * (0.88 + 0.12 * sin(Time.get_ticks_msec() * 0.012))))
	_piel.set_shader_parameter("color_sombra", SOMBRA.lerp(Color(1.0, 0.74, 0.60), arde))
	var tinta := _piel.next_pass as ShaderMaterial
	tinta.set_shader_parameter("tinta", Color(0.05, 0.04, 0.047).lerp(Color(0.48, 0.05, 0.02), arde))
	tinta.set_shader_parameter("grosor", Uniforme.GROSOR * (1.0 + 1.2 * arde))
	_chispea -= dt
	if arde > 0.9 and _chispea <= 0.0 and _modelo.visible:
		_chispea = 0.14
		Efectos.chispas(get_parent(), pecho() + Vector3(randf_range(-0.25, 0.25), randf_range(-0.5, 0.5), randf_range(-0.25, 0.25)), Vector3.UP, ROJO, 3)


# ---------------------------------------------------------------- recoger

func _recoge() -> void:
	_deja_el_agua()
	se_repone()
	calor = 0.0
	_lleva = 0.0
	_carril.quita()
	Ascua.apaga(self)
	for p in pilas:
		p.llama = false


## Cuando se va, sus pilas con ella
func esconde(si: bool) -> void:
	super(si)
	for p in pilas:
		p.visible = not si


func a_su_sitio(donde: Vector3) -> void:
	_recoge()
	for p in pilas:
		p.agua = 1.0
	super(donde)


func _se_cae(dt: float) -> void:
	var antes := _caido_t
	super(dt)
	if antes < 0.02 and _caido_t >= 0.02:
		_recoge()
	if antes < 0.8 and _caido_t >= 0.8:
		dice("Buen… martillo… tienes.", 2.6)


static func muestra(padre: Node3D) -> void:
	var p := Pila.new()
	padre.add_child(p)
	padre.add_child(Ascua.dibujo())
	padre.add_child(Carril.dibujo())
