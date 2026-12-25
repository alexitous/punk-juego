class_name Sereno
extends Dueno
## El sereno de Modorra, que tiene dormido al pueblo con la fruta Siesta. Canta las horas, y de vez en cuando hace la ronda con el farol (TecnicaRonda): a la luz hay que
## quedarse quieto, o rodearlo. Si no ve a nadie bosteza, y ese es el momento de pegarle.

const LLAMADAS := ["¡Las tres y sereno!", "Baje la voz, que duermen.", "¿Quién anda ahí?", "¡A estas horas!"]
const DESVELADO := ["¡Las tres y sereno!", "¿Quién ha subido las persianas?", "¿Quién anda ahí?", "¡Todos a la cama!"]      ## y con el pueblo ya despierto
const HORAS := ["¡Las diez y sereno!", "¡Las once y nublado!", "¡Las doce en punto!"]      ## lo que canta antes de la ronda, en cada fase
const BOSTEZO := 2.2           ## segundos que se queda bostezando...
const TIERNO := 1.4            ## ...y por cuanto se multiplica lo que recibe mientras
const LUZ := Color(1.0, 0.84, 0.42)

static var _hierro: ArrayMesh
static var _vidrio: ArrayMesh

var rondas := 0
var vistos := 0                ## veces que ha visto a alguien (pruebas)

var _turno := 0
var _farol: Node3D
var _llama: ShaderMaterial


func _init() -> void:
	super()
	nombre = "El sereno de Modorra"
	corto = "El sereno"
	primera = "siesta"
	salud = 500.0
	pesa = {"almohada": 9.0, "bostezo": 6.0, "ovejas": 6.0, "despertador": 2.6}


func _carga_modelo() -> void:
	_piel = Uniforme.pintura("sereno")
	_modelo = Uniforme.viste(_piel, "sereno")
	_pinturas = [_piel]
	_farol = farol()
	_llama = (_farol.get_child(1) as MeshInstance3D).material_override
	var mano := BoneAttachment3D.new()
	mano.name = "ManoFarol"
	mano.bone_name = "hand_l"
	mano.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	(_modelo.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D).add_child(mano)
	mano.add_child(_farol)
	_farol.top_level = true      # cuelga: siempre derecho
	_farol.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## Cuelga de su asa, que es el origen: un tejadillo, cuatro varillas y la llama dentro
static func farol() -> Node3D:
	if _hierro == null:
		var f := Forjado.new()
		f.torno("laton_osc", PackedVector2Array([Vector2(0.0, -0.152), Vector2(0.100, -0.152), Vector2(0.095, -0.140), Vector2(0.018, -0.080), Vector2(0.0, -0.075)]), Transform3D(), 6)
		f.torno("laton_osc", PackedVector2Array([Vector2(0.0, -0.372), Vector2(0.070, -0.372), Vector2(0.096, -0.352), Vector2(0.090, -0.335), Vector2(0.0, -0.335)]), Transform3D(), 6)
		for k in 6:
			var a := TAU * k / 6.0
			f.caja("laton", Vector3(0.012, 0.19, 0.012), Forjado.en(Vector3(sin(a) * 0.082, -0.243, cos(a) * 0.082)), 0.002)
		f.caja("laton", Vector3(0.010, 0.080, 0.010), Forjado.en(Vector3(0.0, -0.038, 0.0)), 0.002)
		_hierro = Armeria._una(f)
		var c := CylinderMesh.new()
		c.top_radius = 0.052
		c.bottom_radius = 0.066
		c.height = 0.17
		c.radial_segments = 6
		c.rings = 1
		var st := SurfaceTool.new()
		st.append_from(c, 0, Transform3D(Basis(), Vector3(0.0, -0.243, 0.0)))
		_vidrio = st.commit()
	var n := Node3D.new()
	n.name = "Farol"
	n.add_child(Armeria._nodo(_hierro, Armeria.pintura()))
	var q := Aspecto.liso(LUZ, 0.0)
	q.next_pass = null
	n.add_child(Armeria._nodo(_vidrio, q))
	return n


func _equipa(id: String) -> void:
	super(id)
	repertorio.fruta[2] = TecnicaRonda.new()      # la manta cura: aburrido en un dueno


# ---------------------------------------------------------------- la ronda

func levanta(si: bool) -> void:
	postura(si, 0.0, "invoca")


## Se ha movido a la luz
func lo_ha_visto(e: Luchador) -> void:
	vistos += 1
	SiestaSueno.de_quien(e).duerme(TecnicaRonda.DUERME)
	dice("¡A dormir!", 1.4)
	Efectos.aro(get_parent(), e.global_position + Vector3.UP * 0.03, 1.6, LUZ, 0.5)
	cabeza._usa = null
	cabeza.manda(repertorio.fruta[0], e)


func bosteza() -> void:
	dice("Y sereeeno… uaaah.", BOSTEZO)
	atonta(BOSTEZO, TIERNO)
	en_aire(true, "agacha")


func _se_repone() -> void:
	super()
	en_aire(false)


func anuncia(t: Tecnica, dura: float) -> void:
	super(t, dura)
	if t is TecnicaRonda:
		rondas += 1
		if rondas == 1:
			aconseja.emit("Cuando te dé la luz, no te muevas. O ponte a su espalda.")
		levanta(true)


func _grito(t: Tecnica) -> String:
	return HORAS[mini(fase, 2)] if t is TecnicaRonda else super(t)


func corta_la_frase() -> void:
	super()
	levanta(false)


# ---------------------------------------------------------------- lo que dice

func llama() -> void:
	var cuales := DESVELADO if _despiertos() else LLAMADAS
	dice(cuales[_turno % cuales.size()], 2.0)
	_turno += 1


## Se vuelve a su isla con el ya vencido, y el pueblo sigue despierto: lo sabe el vivo.gd de Modorra
func _despiertos() -> bool:
	var vivo := get_parent().get_node_or_null("Vivo")
	return vivo != null and vivo.has_method("despierto") and vivo.call("despierto")


func empieza() -> void:
	super()
	dice("¡Aquí se duerme, joven!", 1.5)


func lo_deja() -> void:
	dice("Hale, a la cama.", 2.0)


func gana() -> void:
	dice("Felices sueños.", 2.4)


func _cambia(cual: int) -> void:
	(cabeza as CabezaDueno).se_lo_piensa(1.3)
	dice("Me ha despertado al niño." if cual == 1 else "¡Se acabó la noche tranquila!", 1.5)
	(cabeza as CabezaSereno).a_la_ronda(1.4)


func consejo(cual: int) -> String:
	return "Ahora la luz se da la vuelta." if cual == 1 else "Y ahora alumbra también por detrás."


func _nueva_cabeza() -> Cabeza:
	return CabezaSereno.new(self)


# ---------------------------------------------------------------- lo que se ve

func _process(dt: float) -> void:
	super(dt)
	var mano: Node3D = _farol.get_parent()
	_farol.visible = en_pie() and not repertorio.en_marcha() is TecnicaAlmohada
	_farol.global_transform = Transform3D(Basis.from_euler(Vector3(0.10 * sin(Time.get_ticks_msec() * 0.0031), rumbo, 0.13 * sin(Time.get_ticks_msec() * 0.0043))), mano.global_position + Vector3.DOWN * 0.02)
	_llama.set_shader_parameter("destello", 0.35 if repertorio.en_marcha() is TecnicaRonda else 0.0)


func _recoge() -> void:
	for t in repertorio.fruta:
		if t is TecnicaRonda:
			t.deja()
	se_repone()
	postura(false)


func a_su_sitio(donde: Vector3) -> void:
	_recoge()
	super(donde)


func _se_cae(dt: float) -> void:
	var antes := _caido_t
	super(dt)
	if antes < 0.02 and _caido_t >= 0.02:
		_recoge()
	if antes < 0.8 and _caido_t >= 0.8:
		dice("Las cinco… y… zzz", 2.6)


static func muestra(padre: Node3D) -> void:
	Farol.muestra(padre)
	padre.add_child(farol())
