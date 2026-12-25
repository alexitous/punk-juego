class_name Comandante
extends DuenoDeSable
## La comandante del Cerrojo, la ultima del Mar de Nacar. No lleva fruta: lleva la voluntad, y ensena sus tres ramas, una en cada fase. Con Armadura es de bronce por delante:
## hay que esperar a que ataque, o darle por la espalda. Con Observacion se aparta del primer golpe, y del siguiente ya no puede. Con Conquistador manda arrodillarse: la onda no
## atraviesa un pilar, ni le da a quien este pegado a ella. En las tres, cuando ataca se abre.

const PARTES := [0.6, 0.25]    ## de la vida, en las que cambia de rama
const DE_FRENTE := 0.12        ## lo que le llega de un golpe que da en el bronce
const ESPALDA := 1.25          ## y por cuanto se multiplica el que le dan por detras
const ABIERTA: Array[float] = [1.7, 1.5, 1.4]      ## segundos que se queda abierta despues de lo que canta
const OTRA_VEZ := 2.6          ## segundos que tarda en poder apartarse de otro golpe
const MINIMO := 0.004          ## parte de su vida: por menos no se aparta
const LLAMADAS := ["¡Alto! El Cerrojo no se abre.", "¡Dé media vuelta!", "¡Por aquí no pasa nadie!", "¡Diga quién le envía!"]
const COLORES := {"afondo": 3, "lunas": 2, "derodillas": 1}
const BRONCE := Color(0.80, 0.55, 0.24)

var paradas := 0               ## golpes que ha parado con el bronce (pruebas)
var apartes := 0               ## y de los que se ha apartado

var _abre := 0.0               ## segundos que le quedan abierta
var _aparta_en := 0.0
var _duro := 0.0               ## 0..1, lo que se le ve de bronce
var _canto := Color.BLACK      ## el del contorno
var _antes: Tecnica
var _clanc := 0.0
var _carril := Carril.new()
var _turno := 0


func _init() -> void:
	super()
	nombre = "La comandante del Cerrojo"
	corto = "La comandante"
	ropa = "comandante"
	salud = 520.0
	pesa = {"sable": 2.0, "afondo": 3.0, "lunas": 2.4, "derodillas": 3.4}      # equilibrio_dueno: quien no lee nada gana tres de cada cuatro a nivel 20, en 45 s, y poco mas de una de cada tres a nivel 18


func _ready() -> void:
	super()
	add_child(_carril)
	_propios.append(_carril)      # al volver a su sitio se borra lo que no lo sea


func _nueva_cabeza() -> Cabeza:
	return CabezaComandante.new(self)


func _saberes() -> Array:
	return [[TecnicaSable.new()], [TecnicaAFondo.new(), TecnicaLunas.new(), TecnicaDeRodillas.new()]]


func fases() -> Array:
	return PARTES


func tinte(t: Tecnica) -> Color:
	return TINTES[COLORES.get(t.id, 4)]


# ---------------------------------------------------------------- las tres ramas

## Nada le ha hecho bajar la guardia
func cubierta() -> bool:
	return not espera and puede_actuar() and _abre <= 0.0 and repertorio.en_marcha() == null


func firme() -> bool:
	return fase == 0 and cubierta() or cargando()


## Reuniendo la onda: ahi no se la puede parar, hay que cubrirse
func cargando() -> bool:
	var t := repertorio.en_marcha()
	return t is TecnicaDeRodillas and (t as TecnicaDeRodillas).carga() < 1.0


func lista_para_apartarse() -> bool:
	return fase == 1 and cubierta() and _aparta_en <= 0.0


func recibe(cantidad: float, direccion: Vector3, fuerza := 3.0) -> void:
	if en_pie() and not intocable and a_salvo <= 0.0 and not espera:
		var de := Autoria.busca(self)
		if firme():
			if _de_frente(direccion, de):
				paradas += 1
				cantidad *= DE_FRENTE
				fuerza = 0.0
				_suena(direccion)
			else:
				cantidad *= ESPALDA
		elif lista_para_apartarse() and cantidad >= vida_maxima * MINIMO:
			_se_aparta(direccion, de)
			return
	super(cantidad, direccion, fuerza)


## De donde esta quien pega, no hacia donde empuja el golpe
func _de_frente(direccion: Vector3, de: Luchador) -> bool:
	var d := global_position - de.global_position if de != null else direccion
	d.y = 0.0
	return d.length() < 0.05 or d.normalized().dot(Vector3(sin(rumbo), 0.0, cos(rumbo))) < 0.25


func _suena(direccion: Vector3) -> void:
	Sonido.toca("golpe_bronce", pecho())
	Efectos.chispas(get_parent(), pecho() + Vector3(sin(rumbo), 0.0, cos(rumbo)) * 0.35, (Vector3.UP * 0.5 - direccion).normalized(), BRONCE.lightened(0.3), 8)
	if marcador != null and _clanc <= 0.0:
		_clanc = 0.6
		marcador.texto(global_position + Vector3.UP * (alto + 0.45), "¡clanc!", BRONCE)


## Firme, un aturdimiento ni la mueve
func aturde(dura: float) -> void:
	if not firme():
		super(dura)


func _se_aparta(direccion: Vector3, de: Luchador) -> void:
	apartes += 1
	_aparta_en = OTRA_VEZ
	a_salvo = maxf(a_salvo, 0.30)
	var va := Vector3(direccion.x, 0.0, direccion.z)
	va = va.normalized() if va.length() > 0.05 else -global_basis.z
	var lado := Vector3(-va.z, 0.0, va.x) * (1.0 if randf() < 0.5 else -1.0)
	if Escenario.actual and Escenario.actual.tapa(global_position + Vector3.UP * 0.6, global_position + lado * 2.4 + Vector3.UP * 0.6, 0.3):
		lado = -lado
	empuje = lado * 7.5
	ladea(lado)
	Efectos.humo(get_parent(), global_position + Vector3.UP * 0.15, RamaTemple.CARDENILLO.lightened(0.45), 7, 0.15, 2.0, 0.4, 0.4)
	if marcador != null:
		marcador.texto(global_position + Vector3.UP * (alto + 0.45), "¡tarde!", RamaTemple.CARDENILLO)
	(cabeza as CabezaComandante).contesta(de)


# ---------------------------------------------------------------- lo que se ve

func _physics_process(dt: float) -> void:
	super(dt)
	dt *= tempo
	_abre = maxf(0.0, _abre - dt)
	_aparta_en = maxf(0.0, _aparta_en - dt)
	_clanc -= dt
	var t := repertorio.en_marcha()
	if _antes != null and t == null and _antes in repertorio.fruta and en_pie():      # acaba de hacer lo que ha cantado
		_abre = ABIERTA[mini(fase, ABIERTA.size() - 1)]
	_antes = t


func _process(dt: float) -> void:
	super(dt)
	_duro = move_toward(_duro, 1.0 if en_pie() and firme() else 0.0, dt * 5.0)
	_piel.set_shader_parameter("bronce", _duro)
	var canto := Color(0.05, 0.04, 0.047)
	if en_pie() and lista_para_apartarse():
		canto = RamaTemple.CARDENILLO.lightened(0.15)
	elif en_pie() and cargando():
		canto = RamaTemple.LACRE
	if canto != _canto:
		_canto = canto
		var tinta := _piel.next_pass as ShaderMaterial
		tinta.set_shader_parameter("tinta", canto)
		tinta.set_shader_parameter("grosor", Uniforme.GROSOR * (1.0 if canto.get_luminance() < 0.1 else 2.4))


# ---------------------------------------------------------------- lo que canta

func anuncia(t: Tecnica, dura: float) -> void:
	super(t, dura)
	if t is TecnicaAFondo:
		_carril.sigue(self, presa, dura + TecnicaAFondo.SALTA, TecnicaAFondo.METROS)
	postura(true, 0.0, "cruz" if t is TecnicaDeRodillas else "sable/sable_guardia")


func corta_la_frase() -> void:
	super()
	_carril.quita()


func llama() -> void:
	dice(LLAMADAS[_turno % LLAMADAS.size()], 2.2)
	_turno += 1


func empieza() -> void:
	super()
	dice("¡Que nadie se meta!", 1.5)
	aconseja.emit("De frente es de bronce: espera a que ataque.")


func lo_deja() -> void:
	dice("Y no vuelva sin permiso.", 2.0)


func gana() -> void:
	dice("El Cerrojo sigue echado.", 2.4)


func _cambia(cual: int) -> void:
	(cabeza as CabezaDueno).se_lo_piensa(1.5)
	_abre = 0.0
	_aparta_en = 0.0
	dice("Veo venir cada golpe suyo." if cual == 1 else "¡Aquí se me obedece!", 1.6)
	Efectos.aro(get_parent(), global_position + Vector3.UP * 0.03, 5.0, RamaTemple.CARDENILLO if cual == 1 else RamaTemple.LACRE, 0.7, 0.30)
	if cual == 2:
		(cabeza as CabezaComandante).a_la_onda(1.6)


func consejo(cual: int) -> String:
	return "Se aparta del primer golpe. Del segundo, no." if cual == 1 else "Cuando grite, detrás de un pilar, o pegado a ella."


func a_su_sitio(donde: Vector3) -> void:
	_suelta_todo()
	super(donde)


func _suelta_todo() -> void:
	for t in repertorio.fruta:
		t.deja()
	_carril.quita()
	postura(false)
	_abre = 0.0
	_aparta_en = 0.0


func _se_cae(dt: float) -> void:
	var antes := _caido_t
	super(dt)
	if antes < 0.02 and _caido_t >= 0.02:
		_suelta_todo()
	if antes < 0.8 and _caido_t >= 0.8:
		canta.emit("Abran. Se lo ha ganado.", NEUTRO, 2.6)


static func muestra(padre: Node3D) -> void:
	SelloTemple.muestra(padre)
	MediaLuna.muestra(padre)
	padre.add_child(Carril.dibujo())
