class_name Bot
extends Jugador
## Rival con una fruta al azar. Usa las mismas habilidades que el jugador, pelea contra todos y, cuando muere, vuelve con otra fruta.
## Su cabeza (Cabeza) mueve un joystick y unos botones de mentira: lo demas es exactamente lo que hace el jugador.

const VIDA := 100.0
const TARDA := 3.0                    ## segundos desde que cae hasta que vuelve
const SE_VA := 1.5                    ## segundos que el cuerpo sigue en el suelo antes de deshacerse en humo
const CERCA := Vector2(7.0, 12.0)     ## metros del jugador a los que aparece
const SEPARADO := 3.2                 ## metros libres que busca a su alrededor al aparecer

var cabeza := _nueva_cabeza()
var primera := ""                     ## fruta con la que empieza; vacia, una al azar
var pelea := true                     ## false: se queda quieto (pruebas)
var salud := VIDA                     ## la vida con que sale
var muertes := 0

var _piel: ShaderMaterial
var _propios: Array[Node] = []        ## sus nodos de siempre: el resto lo han puesto las habilidades
var _nace := 0.0                      ## 0..1: crece al aparecer
var _caido_t := -1.0
var _cae_hacia := -1.0

# lo que se le pregunta a su cabeza desde fuera
var humano: Jugador:                  ## alrededor de el aparece
	get:
		return cabeza.humano
	set(v):
		cabeza.humano = v
var presa: Luchador:                  ## a quien ataca
	get:
		return cabeza.presa
	set(v):
		cabeza.presa = v
var usadas: Dictionary:               ## id de habilidad -> veces que la ha lanzado
	get:
		return cabeza.usadas
	set(v):
		cabeza.usadas = v
var _usa: Tecnica:                    ## la que esta usando
	get:
		return cabeza._usa
	set(v):
		cabeza._usa = v
var _idea: Tecnica:
	get:
		return cabeza._idea
	set(v):
		cabeza._idea = v
var _plan: Dictionary:
	get:
		return cabeza._plan
var _t: float:
	get:
		return cabeza._t
var _elige_en: float:
	get:
		return cabeza._elige_en
	set(v):
		cabeza._elige_en = v

static var _lienzo: ImageTexture
static var mesa: Array = []           ## frutas con las que salen los bots en esta partida; vacia, cualquiera


static func frutas() -> Array:
	return mesa if mesa.size() > 1 else Frutas.TODAS


func _init() -> void:
	entrada = EntradaTactil.new()
	camara = CamaraBot.new()
	seleccion = SeleccionBot.new()
	aguante = 1.0
	regenera = 0.0


func _ready() -> void:
	camara.objetivo = self
	seleccion.quien = self
	add_child(camara)
	add_child(seleccion)
	super()
	vida_base = salud
	vida_maxima = salud
	vida = salud
	_propios.assign(get_children())
	_estrena(primera if primera != "" else _sortea(""))


func _notification(que: int) -> void:
	if que == NOTIFICATION_PREDELETE and is_instance_valid(entrada):
		entrada.free()   # nunca entra en la escena: solo presta su `vector`


## Del modelo del personaje, solo la malla sencilla que en el jugador proyecta la sombra, entera del color de su fruta:
## mismo esqueleto y animaciones con la decima parte de triangulos
func _carga_modelo() -> void:
	if _lienzo == null:      # con un cuarto de opacidad en todas partes: es lo que el sombreador tine con `color_zona`
		var im := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		im.fill(Color(1.0, 1.0, 1.0, 0.25))
		_lienzo = ImageTexture.create_from_image(im)
	_modelo = load("res://personaje/punk.glb").instantiate()
	_piel = Aspecto.liso(Color.WHITE, 0.0034)
	_piel.set_shader_parameter("textura", _lienzo)
	for n in _modelo.find_children("*", "MeshInstance3D", true, false):
		var malla := n as MeshInstance3D
		if not malla.name.begins_with("Sombra"):
			malla.free()
			continue
		malla.extra_cull_margin = 1.0
		malla.material_override = _piel
	_pinturas = [_piel]


## No lleva nada que cuelgue
func _prepara_muelles() -> void:
	pass


func avisa(_que: String) -> void:
	pass


## Con que vuelve: una fruta que no sea la que tenia
func _sortea(tenia: String) -> String:
	return frutas().filter(func(f: String) -> bool: return f != tenia).pick_random()


func _equipa(id: String) -> void:
	repertorio.come(id)
	_piel.set_shader_parameter("color_zona", color())


## Lo que se lee de el en el borde de la pantalla
func rotulo() -> String:
	return repertorio.nombre_fruta


## Con lo que le ha tocado, entre humo
func _estrena(id: String) -> void:
	cabeza.olvida()       # lo que pensaba hacer era con lo de antes
	_equipa(id)
	_nace = 0.0
	cabeza.estrena()
	if is_inside_tree():
		Efectos.aro(get_parent(), global_position + Vector3.UP * 0.02, 1.5, color(), 0.5)
		Efectos.humo(get_parent(), global_position + Vector3.UP * 0.8, color().lightened(0.25), 10, 0.3)


## El de su fruta, con mas luz: los de los botones son oscuros
func color() -> Color:
	var c: Color = Frutas.FICHAS[repertorio.id_fruta][1]
	return Color.from_hsv(c.h, c.s * 0.92, clampf(c.v * 1.25, 0.40, 0.86))


# ---------------------------------------------------------------- vida y muerte

func _al_recibir(cantidad: float) -> void:
	_descoloca(cantidad)
	_sin_dano = 0.0
	_destello = 1.0
	if vida > 0.0:
		gesto("dano")
		if randf() < Cabeza.REVANCHA:
			cabeza.se_revuelve()
		return
	muertes += 1
	_caido_t = 0.0
	_cae_hacia = -1.0 if empuje.dot(global_basis.z) <= 0.0 else 1.0
	_suelta_boton()
	_corta()
	_usa = null
	_idea = null
	entrada.vector = Vector2.ZERO
	gesto("dano")


## Cae de espaldas o de bruces segun de donde venga el golpe, se deshace en humo y al rato vuelve
func _caido(dt: float) -> void:
	var antes := _caido_t
	_caido_t += dt
	var u := clampf(_caido_t / 0.42, 0.0, 1.0)
	vuelco = _cae_hacia * PI * 0.5 * (u * u + 0.10 * sin(u * PI))
	_modelo.position.y = 0.15 * u
	if antes < SE_VA and _caido_t >= SE_VA:
		esconde(true)
		Efectos.humo(get_parent(), global_position + Vector3.UP * 0.25, color().lightened(0.25), 12, 0.32)
	if _caido_t >= TARDA:
		_vuelve()


func _vuelve() -> void:
	_limpia()
	global_position = _sitio()
	reset_physics_interpolation()
	vida = vida_maxima
	_caido_t = -1.0
	_elige_en = 0.0
	presa = null
	_estrena(_sortea(repertorio.id_fruta))


## Como nuevo: sin nada de lo que le hubieran puesto las habilidades, suyas o ajenas
func _limpia() -> void:
	for n in get_children():
		if not n in _propios:
			n.queue_free()
	for h: String in transforma._partes.keys():
		transforma.quita(h)
	preso = false
	intocable = false
	oculto = false
	retiene = false
	retenido = 0.0
	encaja = 1.0
	aplomo = 1.0
	techo = INF
	_encogido = false
	empuje = Vector3.ZERO
	velocity = Vector3.ZERO
	apunta = NAN
	_encarar = NAN
	vuelco = 0.0
	vuelta = 0.0
	_aturdido = 0.0
	_freno_t = 0.0
	_flojo_t = 0.0
	_flojo = 1.0
	if dotes != null:
		dotes.limpia()
	_modelo.position = Vector3.ZERO
	postura(false)
	en_aire(false)
	esconde(false)


## Cerca del jugador, casi siempre a la vista, y lejos de los demas
func _sitio() -> Vector3:
	var centro := humano.global_position if humano else global_position
	var frente := humano.camara.guinada + PI if humano else 0.0
	var ancho := minf(1.1, humano.camara.medio_ancho() * 1.25) if humano else 1.1
	var mejor := centro
	var hueco := -1.0
	var villa := Escenario.actual
	for k in (12 if villa == null else 40):
		# primero, sitios que se ven; si estan ocupados, cualquiera
		var a := frente + (randf_range(-ancho, ancho) if k < 9 else randf_range(-PI, PI))
		var p := centro + Vector3(sin(a), 0.0, cos(a)) * randf_range(CERCA.x, CERCA.y)
		if villa:   # ni dentro de una casa ni, si se puede evitar, al otro lado de una pared
			if k >= 30:
				p = villa.sitio_libre(p, radio + 0.3)
			elif not villa.libre(p, radio + 0.3) or villa.tapa(centro + Vector3.UP, p + Vector3.UP, 0.2):
				continue
		var libre := INF
		for n in get_tree().get_nodes_in_group(GRUPO):
			# donde acaba de morir cuenta como ocupado: siempre vuelve en otro sitio
			libre = minf(libre, (n as Luchador).global_position.distance_to(p) * (2.0 if n == self else 1.0))
		if libre > hueco:
			hueco = libre
			mejor = p
		if libre >= SEPARADO:
			break
	if villa:
		mejor = villa.sitio_libre(mejor, radio + 0.1)
	return Vector3(mejor.x, 0.0, mejor.z)


# ---------------------------------------------------------------- lo que decide su cabeza

func _nueva_cabeza() -> Cabeza:
	return Cabeza.new(self)


func distrae(senuelo: Luchador, de: Luchador) -> void:
	cabeza.distrae(senuelo, de)


func _suelta_boton() -> void:
	cabeza._suelta_boton()


func _physics_process(dt: float) -> void:
	if not en_pie():
		_caido(dt)
	elif pelea:
		cabeza.paso(dt * tempo)
	else:
		entrada.vector = Vector2.ZERO
	super(dt)
	if _nace < 1.0:
		_nace = minf(1.0, _nace + dt / 0.28)
		_modelo.scale = Vector3.ONE * maxf(0.02, _nace * (1.0 + 0.25 * sin(_nace * PI)))
	if en_pie():
		_separa()


func _separa() -> void:
	if preso or intocable:
		return
	for n in get_tree().get_nodes_in_group(GRUPO):
		var e := n as Luchador
		if e == self or not e.en_pie() or e.intocable:
			continue
		var d := global_position - e.global_position
		if absf(d.y) > alto * 0.8:
			continue
		d.y = 0.0
		var tope := radio + e.radio
		if d.length() < tope and d.length() > 0.001:
			global_position += d.normalized() * (tope - d.length()) * 0.6
