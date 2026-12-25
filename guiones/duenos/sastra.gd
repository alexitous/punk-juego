class_name Sastra
extends Dueno
## La sastra mayor, duena de Ovillo, con la fruta Hilvan. Lo suyo es el hilo largo (Hebra): cose a quien pelea con ella y va recogiendo. Se corta con sus tijeras, dando la
## vuelta hasta que el hilo pase por ellas; el cabo suelto le vuelve de un latigazo y se queda vendida.

const LLAMADAS := ["¿Le tomo medidas?", "Sin cita no coso.", "Ese bajo va torcido.", "Quieto, que pincho."]
const MIDE := ["¡Quieto, que mido!", "¡Aquí mando yo del hilo!", "¡Y a la medida justa!"]      ## lo que canta antes de tirarlo, en cada fase
const VENDIDA := 2.6           ## segundos que se queda sin saber que hacer cuando se lo cortan...
const TIERNA := 1.4            ## ...y por cuanto se multiplica lo que recibe mientras

var cosidos := 0               ## veces que ha llegado a dar la puntada (pruebas)
var cortados := 0              ## y que se lo han cortado
var hilos := 0

var _turno := 0


func _init() -> void:
	super()
	nombre = "La sastra mayor"
	corto = "La sastra"
	primera = "hilvan"
	salud = 540.0
	pesa = {"hebra": 2.3, "puntada": 2.2, "enhebra": 2.2, "acerico": 2.8, "tijera": 1.0}      # equilibrio_dueno: quien no lee nada gana tres de cada cuatro a nivel 31 y cuatro de cada diez a 29


func _carga_modelo() -> void:
	_piel = Uniforme.pintura("sastra")
	_modelo = Uniforme.viste(_piel, "sastra")
	_pinturas = [_piel]


func _equipa(id: String) -> void:
	super(id)
	repertorio.fruta[2] = TecnicaHebra.new()      # el remiendo cura: aburrido en un dueno


func _nueva_cabeza() -> Cabeza:
	return CabezaSastra.new(self)


# ---------------------------------------------------------------- el hilo

func recoge_hilo(si: bool) -> void:
	postura(si, 0.0, "invoca")


func latigazo() -> void:
	if not en_pie():
		return
	cortados += 1
	dice("¡Mi hilo!", 1.6)
	atonta(VENDIDA, TIERNA)
	gesto("dano")
	Efectos.chispas(get_parent(), pecho(), Vector3.UP, HilvanPiezas.ROJO, 16)
	Efectos.aro(get_parent(), global_position + Vector3.UP * 0.03, 2.2, HilvanPiezas.ROJO, 0.5)


func anuncia(t: Tecnica, dura: float) -> void:
	super(t, dura)
	if t is TecnicaHebra:
		hilos += 1
		if hilos == 1:
			aconseja.emit("Da la vuelta hasta que el hilo pase por las tijeras.")


func _grito(t: Tecnica) -> String:
	return MIDE[mini(fase, 2)] if t is TecnicaHebra else super(t)


# ---------------------------------------------------------------- lo que dice

func llama() -> void:
	dice(LLAMADAS[_turno % LLAMADAS.size()], 2.0)
	_turno += 1


func empieza() -> void:
	super()
	dice("¡Brazos en cruz!", 1.5)


func lo_deja() -> void:
	dice("Vuelva el jueves.", 2.0)


func gana() -> void:
	dice("Entallado queda mejor.", 2.4)


func _cambia(cual: int) -> void:
	(cabeza as CabezaDueno).se_lo_piensa(1.3)
	dice("¡Me ha saltado un botón!" if cual == 1 else "¡Esto lo remato yo!", 1.5)
	(cabeza as CabezaSastra).al_hilo(1.4)


func consejo(cual: int) -> String:
	return "Ahora lleva el hilo en la mano." if cual == 1 else "Queda una sola tijera."


# ---------------------------------------------------------------- recoger

func _recoge() -> void:
	for t in repertorio.fruta:
		if t is TecnicaHebra:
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
		dice("Se me han… descosido… las cuentas.", 2.6)
