class_name Crupier
extends Dueno
## El crupier de Cubilete, con la fruta Azar. Lo suyo es el envite (TecnicaEnvite, Envite): echa a la pista un dado enorme que se queda bailando de punta. Si nadie lo toca
## cae en seis, gana la casa y llueven monedas (LluviaDeMonedas); si le dan antes cae en uno, paga el y se queda vendido. Desde la segunda fase son dos, y el rojo esta cargado.

const LLAMADAS := ["¿Una partidita?", "Pase, pase. La primera la gana siempre el cliente.", "Aquí solo pierde quien quiere.", "¿Pares o nones?"]
const SIN_BLANCA := 2.8        ## segundos que se queda vendido si sale un uno...
const TIERNO := 1.35           ## ...y por cuanto se multiplica lo que recibe mientras
const TINTAS := {"naipes": 1, "envite": 3, "bote": 2, "ruleta": 0, "cambiazo": 4}

var unos := 0                  ## envites que ha perdido, ganado y los que ha reventado el rojo (pruebas)
var seises := 0
var reventados := 0
var lluvia: LluviaDeMonedas

var _turno := 0


func _init() -> void:
	super()
	nombre = "El crupier de Cubilete"
	corto = "El crupier"
	primera = "azar"
	salud = 460.0
	pesa = {"naipes": 1.0, "bote": 1.0, "ruleta": 1.0, "monedas": 0.7, "cargado": 1.0}      # equilibrio_dueno, 14 duelos: quien no lee nada le gana el 71 % a nivel 34, en 50 s


func _carga_modelo() -> void:
	_piel = Uniforme.pintura("crupier")
	_modelo = Uniforme.viste(_piel, "crupier")
	_pinturas = [_piel]


func _equipa(id: String) -> void:
	super(id)
	repertorio.fruta[0] = TecnicaEnvite.new()      # en lugar de los dados: solo hay uno, y es este


func _nueva_cabeza() -> Cabeza:
	return CabezaCrupier.new(self)


func tinte(t: Tecnica) -> Color:
	return TINTES[TINTAS.get(t.id, 1)]


## El cero de su ruleta no lo cura: la casa no se cura
func cura(_cantidad: float) -> void:
	pass


# ---------------------------------------------------------------- el envite

func envite() -> TecnicaEnvite:
	return repertorio.fruta[0]


## El dado ha caido
func ha_salido(cara: int) -> void:
	if not en_pie() or espera:
		return
	if cara == Envite.UNO:
		unos += 1
		_suelta_boton()
		_corta()
		dice("¡¿Un uno?! Paga la casa…", 2.2)
		atonta(SIN_BLANCA, TIERNO)
		en_aire(true, "agacha")
		Sonido.toca("azar_monedas", pecho())
		Efectos.chispas(get_parent(), pecho(), Vector3.UP, AzarPiezas.ORO, 30)
		Efectos.aro(get_parent(), global_position + Vector3.UP * 0.03, 2.4, AzarPiezas.ORO, 0.5)
		return
	seises += 1
	canta.emit("¡Seis! ¡Gana la casa!", tinte(envite()), 1.8)
	lluvia = LluviaDeMonedas.cae(self)


func _se_repone() -> void:
	super()
	en_aire(false)


## Nada suyo se queda por ahi
func _recoge() -> void:
	se_repone()
	for t in repertorio.fruta:
		if t is TecnicaEnvite:
			t.recoge()
	if is_instance_valid(lluvia):
		lluvia.queue_free()
	lluvia = null


func a_su_sitio(donde: Vector3) -> void:
	_recoge()
	super(donde)


func _se_cae(dt: float) -> void:
	var antes := _caido_t
	super(dt)
	if antes < 0.02 and _caido_t >= 0.02:
		_recoge()
	if antes < 0.8 and _caido_t >= 0.8:
		dice("La banca… salta.", 2.6)


# ---------------------------------------------------------------- lo que dice

func _grito(t: Tecnica) -> String:
	return "¡Hagan juego!" if t is TecnicaEnvite else super(t)


func anuncia(t: Tecnica, dura: float) -> void:
	super(t, dura)
	if t is TecnicaEnvite and unos + seises == 0:
		aconseja.emit("Dale al dado antes de que caiga: saldrá un uno.")


func llama() -> void:
	dice(LLAMADAS[_turno % LLAMADAS.size()], 2.0)
	_turno += 1


func empieza() -> void:
	super()
	dice("¡No va más!", 1.4)
	envite().recarga = 2.0


func lo_deja() -> void:
	dice("La casa siempre está abierta.", 2.0)


func gana() -> void:
	dice("La casa nunca pierde.", 2.4)


func _cambia(cual: int) -> void:
	(cabeza as CabezaDueno).se_lo_piensa(1.3)
	dice("Subo la apuesta." if cual == 1 else "¡Todo al rojo!", 1.5)
	var t := envite()
	if t.envite == null:
		t.recarga = minf(t.recarga, 1.5)
	Efectos.aro(get_parent(), global_position + Vector3.UP * 0.03, 5.0, AzarPiezas.ORO, 0.7, 0.30)


func consejo(cual: int) -> String:
	return "Ahora echa dos. El rojo está cargado: ni tocarlo." if cual == 1 else "Se cambian de sitio: sigue al de marfil."


static func muestra(padre: Node3D) -> void:
	var d := AzarPiezas.copias(AzarPiezas.dado(), 1, Envite.TINTA)
	padre.add_child(d)
	padre.add_child(AzarPiezas.copias(AzarPiezas.moneda(), 1, LluviaDeMonedas.TINTA))
