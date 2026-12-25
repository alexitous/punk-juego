class_name Encuadernadora
extends Dueno
## La encuadernadora, duena de Cuartilla. Lleva el Pliego y no canta: pliega. Antes de cada ataque saca una hoja de su color, y en el bocadillo no hay palabras sino el
## dibujo de la figura. Su caja es un trile (Trile): si se acierta en cual esta, sale aturdida; si no, salta un recorte (Recorte) que pelea por ella.

const LLAMADAS := ["Chsss…", "No se toca.", "Las cartas no se prestan.", "Manos limpias, o nada."]
const PILLADA := 2.6           ## segundos aturdida si la encuentran...
const TIERNA := 1.4            ## ...y por cuanto se multiplica lo que recibe mientras
const RECORTES := 3
const HOJA := 0.62             ## metros de lado de la que saca para avisar
const ANTE := Vector3(0.0, 1.30, 0.72)      ## donde la sostiene

var recortes: Array[Recorte] = []
var trile: Trile:              ## el que hay en marcha, si lo hay
	get:
		for t in repertorio.fruta:
			if t is TecnicaTrile and is_instance_valid((t as TecnicaTrile).trile):
				return (t as TecnicaTrile).trile
		return null
var triles := 0
var pilladas := 0

var _tonta := 0.0              ## segundos que le quedan aturdida
var _turno := 0
var _hoja: MultiMeshInstance3D
var _hoja_t := 0.0
var _hoja_dura := 0.0


func _init() -> void:
	super()
	nombre = "La encuadernadora"
	corto = nombre
	primera = "pliego"
	salud = 400.0
	pesa = {"avion": 3.2, "abanico": 5.2, "grulla": 4.4, "tigre": 2.7}      # equilibrio_dueno, 48 duelos: quien no esquiva ni acierta el trile mas que por azar gana el 75 % a nivel 14 y el 58 % a nivel 12, en 43 s


func _ready() -> void:
	super()
	_prepara_los_recortes.call_deferred()


func _nueva_cabeza() -> Cabeza:
	return CabezaEncuadernadora.new(self)


# ---------------------------------------------------------------- el cuerpo

func _carga_modelo() -> void:
	_piel = Uniforme.pintura("encuadernadora")
	_modelo = Uniforme.viste(_piel, "encuadernadora")
	_pinturas = [_piel]
	_hoja = _nueva_hoja()
	_modelo.add_child(_hoja)


static func _nueva_hoja() -> MultiMeshInstance3D:
	var h := PliegoPapel.copias(PliegoFiguras.pliego(), 1, PliegoPapel.pintura({"grosor": 0.0062}))
	h.name = "Hoja"
	h.multimesh.visible_instance_count = 1
	h.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
	h.visible = false
	return h


func _equipa(id: String) -> void:
	super(id)
	repertorio.fruta[2] = TecnicaTrile.new()


## Fuera, ya hechos. Cuelgan de donde ella: se van con los demas
func _prepara_los_recortes() -> void:
	if not is_inside_tree():
		return
	for i in RECORTES:
		var r := Recorte.new()
		r.ella = self
		r.humano = humano
		r.name = "Recorte%d" % i
		r.position = global_position
		get_parent().add_child(r)
		recortes.append(r)


func suelta_un_recorte(donde: Vector3) -> void:
	for r in recortes:
		if is_instance_valid(r) and not r.en_pie():
			r.salta(donde)
			return


# ---------------------------------------------------------------- el trile

func se_esconde(si: bool) -> void:
	oculto = si
	intocable = si
	sin_senas = si
	esconde(si)
	if si:
		_hoja.visible = false


## De la caja. Si la han encontrado, se queda un rato sin saber donde esta
func sale(pillada: bool) -> void:
	triles += 1
	reset_physics_interpolation()
	if not pillada:
		en_aire(false)
		return
	pilladas += 1
	_aturdido = PILLADA
	_tonta = PILLADA
	encaja *= TIERNA
	gesto("dano")
	dice("¡Mi caja!", 1.6)
	Efectos.aro(get_parent(), global_position + Vector3.UP * 0.03, 2.2, PliegoPapel.AMBAR, 0.5)


func _se_repone() -> void:
	_tonta = 0.0
	encaja /= TIERNA
	en_aire(false)


## Nada suyo se queda por ahi
func _recoge() -> void:
	for t in repertorio.fruta:
		if t is TecnicaTrile:
			t.deja()
	for r in recortes:
		if is_instance_valid(r):
			r.arruga()
	if _tonta > 0.0:
		_se_repone()
		_aturdido = 0.0
	_hoja.visible = false


func _physics_process(dt: float) -> void:
	super(dt)
	if _tonta > 0.0:
		_tonta -= dt * tempo
		if _tonta <= 0.0:
			_se_repone()


# ---------------------------------------------------------------- lo que avisa

func anuncia(t: Tecnica, dura: float) -> void:
	figura = t
	super(t, dura)
	if t is TecnicaTrile and triles == 0:
		aconseja.emit("Se mete en una de esas cajas: no la pierdas de vista.")
	_hoja_t = 0.0
	_hoja_dura = dura
	_hoja.multimesh.set_instance_color(0, tinte(t).lightened(0.12))
	postura(true, 0.0, "invoca")


func corta_la_frase() -> void:
	super()
	_hoja_dura = 0.0


func dice(que: String, dura := 1.8) -> void:
	figura = null
	super(que, dura)


## La hoja sale de golpe, se mece y, justo antes de atacar, se dobla
func _process(dt: float) -> void:
	super(dt)
	if _hoja_dura <= 0.0:
		if _hoja.visible:
			_hoja.visible = false
			postura(false)
		return
	_hoja_t += dt * tempo
	var sale := clampf(_hoja_t / 0.14, 0.0, 1.0)
	var dobla := clampf((_hoja_t - _hoja_dura + 0.20) / 0.20, 0.0, 1.0)
	_hoja.visible = true
	var talla := HOJA * (sale + 0.25 * sin(sale * PI)) * (1.0 - 0.55 * dobla)
	_hoja.transform = Transform3D(Basis.from_euler(Vector3(PI * 0.5 - 0.18, 0.0, 0.10 * sin(_hoja_t * 7.0) + dobla * 1.4)).scaled(Vector3.ONE * maxf(0.01, talla)), ANTE)
	_hoja.multimesh.set_instance_custom_data(0, Color(1.0 - PliegoPapel.a_golpes(dobla, 3), 0.0, 0.0, 0.0))
	if _hoja_t >= _hoja_dura:
		_hoja_dura = 0.0


# ---------------------------------------------------------------- lo que dice

func llama() -> void:
	dice(LLAMADAS[_turno % LLAMADAS.size()], 2.0)
	_turno += 1


func empieza() -> void:
	super()
	dice("Silencio.", 1.4)


func lo_deja() -> void:
	dice("Cierre al salir.", 2.0)


func gana() -> void:
	dice("Archivado.", 2.4)


func _cambia(cual: int) -> void:
	(cabeza as CabezaDueno).se_lo_piensa(1.3)
	dice("Me ha doblado una esquina." if cual == 1 else "Se acabó. Al archivo.", 1.5)
	(cabeza as CabezaEncuadernadora).al_trile(1.5)


func consejo(cual: int) -> String:
	return "Ahora baraja más deprisa." if cual == 1 else "Cuatro cajas, y vuelan."


func a_su_sitio(donde: Vector3) -> void:
	_recoge()
	super(donde)


func _se_cae(dt: float) -> void:
	var antes := _caido_t
	super(dt)
	if antes < 0.02 and _caido_t >= 0.02:
		_recoge()
		postura(false)
	if antes < 0.8 and _caido_t >= 0.8:
		dice("Lléveselas. Y no me las doble.", 2.6)


## Lo que puede sacar y no es de su fruta, para compilar los sombreadores durante la carga
static func muestra(padre: Node3D) -> void:
	var h := _nueva_hoja()
	h.visible = true
	h.multimesh.set_instance_color(0, Color.WHITE)
	h.multimesh.set_instance_custom_data(0, Color(0.0, 0.0, 0.0, 0.0))
	padre.add_child(h)
	PliegoCaja.muestra(padre)
	PliegoRestos.muestra(padre)
