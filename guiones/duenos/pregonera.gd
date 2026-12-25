class_name Pregonera
extends Dueno
## La pregonera de la feria, duena de Cascabel. Lleva la Verbena y canta por la bocina todo lo que va a hacer. Con media vida empieza a mentir: grita un ataque y
## hace otro. Lo que no sabe disimular es el color del bocadillo, que es siempre el del ataque que viene.

const LLAMADAS := ["¡Pasen y vean!", "¡Esta feria no cierra!", "¡Acérquese, valiente!", "¡Aquí nadie se aburre!"]
const TRAMPAS := {1: [true, true, false], 2: [true, true, true, false]}      ## en cada fase, cuantas de cada tantas veces miente. Van en una bolsa: nunca muchas seguidas iguales
const SENTADA := VerbenaCuerpo.SENTADO

var miente_siempre := -1       ## pruebas: 0, nunca; 1, siempre
var mentira := false           ## lo ultimo que ha cantado lo era

var _bolsa: Array = []
var _bolsa_de := 0             ## fase a la que corresponde lo que queda en la bolsa
var _turno := 0
var _bocina: MeshInstance3D

static var _laton: ArrayMesh


func _init() -> void:
	super()
	nombre = "La pregonera de la feria"
	corto = "La pregonera"
	primera = "verbena"
	pesa = {"matasuegras": 3.4, "confeti": 8.0, "globos": 7.6, "tarta": 4.3}      # lo que canta con tiempo, duele: de un tercio a dos quintos de la vida de quien llega con su nivel


func _carga_modelo() -> void:
	_piel = Uniforme.pintura("pregonera")
	_piel.set_shader_parameter("color_zona", Color(0.86, 0.15, 0.47))
	_modelo = Uniforme.viste(_piel, "pregonera")
	_pinturas = [_piel]
	_bocina = Armeria._nodo(bocina(), Armeria.pintura())
	_bocina.name = "Bocina"
	_bocina.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var esq: Skeleton3D = _modelo.find_children("*", "Skeleton3D", true, false)[0]
	var mano := BoneAttachment3D.new()
	mano.name = "ManoBocina"
	mano.bone_name = "hand_r"
	mano.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	esq.add_child(mano)
	mano.add_child(_bocina)


## De laton, con el borde vuelto. El origen esta donde la agarra; la boca ancha, hacia +Z
static func bocina() -> ArrayMesh:
	if _laton == null:
		var f := Forjado.new()
		var tumba := Vector3(90.0, 0.0, 0.0)      # el torno gira alrededor de Y
		f.torno("laton", PackedVector2Array([Vector2(0.0, -0.13), Vector2(0.030, -0.13), Vector2(0.034, -0.115), Vector2(0.022, -0.10), Vector2(0.026, 0.02), Vector2(0.050, 0.14), Vector2(0.092, 0.22),
			Vector2(0.150, 0.262), Vector2(0.158, 0.272), Vector2(0.148, 0.280), Vector2(0.084, 0.232), Vector2(0.040, 0.15), Vector2(0.0, 0.10)]), Forjado.en(Vector3.ZERO, tumba), 18)
		f.torno("laton_osc", PackedVector2Array([Vector2(0.0, 0.030), Vector2(0.036, 0.030), Vector2(0.036, 0.046), Vector2(0.0, 0.046)]), Forjado.en(Vector3.ZERO, tumba), 14)
		_laton = Armeria._una(f)
	return _laton


# ---------------------------------------------------------------- lo que canta

func anuncia(t: Tecnica, dura: float) -> void:
	mentira = _toca_mentir()
	super(t, dura)
	_a_la_boca(dura)


## Si miente, el nombre de otra: nunca el de la que va a hacer
func _grito(t: Tecnica) -> String:
	if not mentira:
		return super(t)
	return super(repertorio.fruta.filter(func(o: Tecnica) -> bool: return o != t).pick_random())


func _toca_mentir() -> bool:
	if miente_siempre >= 0:
		return miente_siempre == 1
	if fase == 0:
		return false
	if _bolsa.is_empty() or _bolsa_de != fase:
		_bolsa = TRAMPAS[mini(fase, TRAMPAS.size())].duplicate()
		_bolsa.shuffle()
		_bolsa_de = fase
	return _bolsa.pop_back()


func dice(que: String, dura := 1.8) -> void:
	super(que, dura)
	_a_la_boca(minf(dura, 1.3))


func _a_la_boca(dura: float) -> void:
	var c := VerbenaCuerpo.de(self)
	if c != null and c.postura in [VerbenaCuerpo.NADA, VerbenaCuerpo.SOPLA] or c != null and c._peso <= 0.01:
		c.sopla = 0.0
		c.pon(VerbenaCuerpo.SOPLA, dura, 0.09)


func llama() -> void:
	dice(LLAMADAS[_turno % LLAMADAS.size()], 2.0)
	_turno += 1


func empieza() -> void:
	super()
	dice("¡Que empiece la función!", 1.5)


func lo_deja() -> void:
	dice("¿Ya se va? ¡Vuelva pronto!", 2.2)


func gana() -> void:
	dice("¡Un aplauso para el valiente!", 2.4)


func _cambia(cual: int) -> void:
	(cabeza as CabezaDueno).se_lo_piensa(1.3)
	dice("¡Y ahora, con trampa!" if cual == 1 else "¡Traca final!", 1.4)


func consejo(cual: int) -> String:
	return "Ahora miente con la palabra. El color no sabe mentir." if cual == 1 else ""


# ---------------------------------------------------------------- el cuerpo

func _process(dt: float) -> void:
	super(dt)
	_bocina.visible = en_pie() and repertorio.en_marcha() == null      # con un ataque entre manos le hacen falta las dos


## No se tumba: se sienta en la pista, aplaude y pide otra
func _se_cae(dt: float) -> void:
	var antes := _caido_t
	_caido_t += dt
	if antes < 0.02 and _caido_t >= 0.02:
		var c := VerbenaCuerpo.de(self)
		if c != null:
			c.aunque_caiga = true
			c.pon(SENTADA, INF, 0.16)
			c.gorro("gorro", SE_QUEDA)
	if antes < 1.0 and _caido_t >= 1.0:
		canta.emit("¡Qué función! ¡Otra, otra!", NEUTRO, 2.4)
