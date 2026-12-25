class_name Encuentro
extends Node3D
## Lo que pasa a veces entre isla e isla: asoma un barco, viene a cortar el paso y, si alcanza al de quien juega o es este quien va a por el, se pelea en su cubierta (Abordaje, que
## lo pone Viaje al oir Mar.aborda). Uno por viaje como mucho. Corre algo menos, pero sale con ventaja: por delante y a un lado. Si se le gana la popa o se le aguanta un rato, lo deja.
## Lo lleva Mar: todo va en sus metros, como `sitio` y `rumbo` suyos.

enum Fase { NADA, ESPERA, VIENE, CHOCA, SE_VA, VENCIDO }

const TOCA := 0.36             ## parte de los viajes en los que sale alguno. Uno de cada tres: en los muy cortos no le da tiempo
const NIVEL := 3               ## el de quien juega, para que salgan
const CUANDO := Vector2(14.0, 60.0)      ## a los cuantos segundos de zarpar empieza a poder
const CADA := 0.5              ## segundos entre dos miradas a ver si ya puede
const ASOMA := 600.0           ## metros a los que sale...
const A_UN_LADO := Vector2(0.42, 0.86)   ## ...y a cuanto de la proa, en radianes
const DE_TIERRA := 400.0       ## metros que tiene que haber hasta la isla mas cercana
const DEL_PASO := 1700.0       ## y hasta La Bisagra
const QUEDA := 900.0           ## y los que tienen que faltar para llegar
const SE_ACERCA := 170.0       ## tan cerca de una isla no se mete
const CORRE := 0.92            ## lo que corre, en partes de lo que corre quien juega
const ACELERA := 1.7
const VIRA := 0.30             ## radianes por segundo, como mucho: el de quien juega vira casi el triple...
const VIRA_ENCIMA := 0.08      ## ...y de cerca, diez veces mas: ahi es donde se le gana la popa, esperandola y quebrando
const ENCIMA := Vector2(60.0, 160.0)      ## metros entre los que pasa de una cosa a la otra
const AGUANTA := 50.0          ## segundos que persigue
const POPA := 2.6              ## y los que hay que ir por su popa para que lo deje
const BOTON := 25.0            ## metros a su costado a los que se le puede abordar
const TOCA_CASCO := 2.6        ## y a los que ya se tocan
const CHOCAN := 1.0            ## segundos desde que se tocan hasta que cae el telon
const SE_PIERDE := 1100.0      ## metros a los que deja de estar
const AIRE := 2.2              ## metros que quedan siempre entre su costado y el centro del barco de quien juega
const JUNTO := 8.4             ## metros de un centro al otro, ya abarloados
const TIRADO := 300.0          ## a los que queda cuando ha ganado el

static var fuerza := -1.0      ## segundos despues de zarpar a los que sale por fuerza, sea el viaje que sea; con 0, nunca. En la web, ?abordaje=1 y ?abordaje=0

var mar: Mar
var cual := "patrullera"       ## Islas.CUBIERTAS
var fase := Fase.NADA
var barco: BarcoAjeno
var sitio := Vector2.ZERO      ## en metros de la escena, como Mar.sitio
var rumbo := 0.0
var rapidez := 0.0
var por_que := ""              ## por que lo ha dejado: "popa", "cansado", "tierra"
var veces := 0                 ## las que lo ha alcanzado (pruebas)

var _t := 0.0                  ## segundos de viaje
var _cuando := 0.0
var _mira := 0.0
var _lleva := 0.0              ## segundos que lleva en lo que hace
var _popa := 0.0
var _giro := 0.0
var _orillas := IslasMar.Vecindad.new()


func _init(el_mar: Mar) -> void:
	mar = el_mar
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT


## Sale del muelle: se decide si en este viaje toca, y en ese caso el barco ya se deja hecho
func zarpa(mat: ShaderMaterial) -> void:
	if fuerza == 0.0 or fuerza < 0.0 and not _se_lo_encuentra():
		return
	fase = Fase.ESPERA
	cual = Islas.CUBIERTAS.keys().pick_random()
	_cuando = fuerza if fuerza > 0.0 else randf_range(CUANDO.x, CUANDO.y)
	barco = BarcoAjeno.new(cual, mat)
	barco.visible = false
	add_child(barco)


## Ni en las pruebas, ni a quien empieza, ni en el primer viaje de una partida
func _se_lo_encuentra() -> bool:
	var p: Progreso = mar.jugador.progreso
	return p != null and p.talentos.nivel >= NIVEL and not p.pisadas.is_empty() and randf() < TOCA


## Anda por ahi alguno, o esta por salir en este viaje: hace falta su cubierta
func toca() -> bool:
	return fase != Fase.NADA


## Lo tiene encima
func acecha() -> bool:
	return fase == Fase.VIENE or fase == Fase.CHOCA


func corre_origen(d: Vector2) -> void:
	sitio -= d
	if barco != null and barco.visible:
		_ponlo(0.0)
		barco.reset_physics_interpolation()


## Cada paso, despues de mover el barco de quien juega
func paso(dt: float) -> void:
	_t += dt
	_lleva += dt
	match fase:
		Fase.NADA:
			return
		Fase.ESPERA:
			_mira -= dt
			if _mira <= 0.0 and _t >= _cuando:
				_mira = CADA
				if _puede():
					_asoma()
			return
		Fase.VIENE:
			_persigue(dt)
		Fase.CHOCA:
			_se_arrima(dt)
		Fase.SE_VA:
			_navega(_hacia_fuera(), Mar.TOPE * CORRE, dt)
			if sitio.distance_to(mar.sitio) > SE_PIERDE:
				_adios()
				return
			_estorba()
		Fase.VENCIDO:
			_navega(rumbo, 0.0, dt)
			if sitio.distance_to(mar.sitio) > SE_PIERDE:
				_adios()
				return
			_estorba()
	_ponlo(dt)


## Cuando ya no va a por nadie: que no se la pueda atravesar
func _estorba() -> void:
	var casco := BarcoAjeno.al_casco(mar.sitio, sitio, rumbo)
	if casco >= AIRE:
		return
	var va := Vector2(sin(rumbo), cos(rumbo)) * (BarcoAjeno.MEDIO - BarcoAjeno.ANCHO * 0.5)
	var fuera := (mar.sitio - Geometry2D.get_closest_point_to_segment(mar.sitio, sitio - va, sitio + va)).normalized()
	mar.sitio += fuera * (AIRE - casco)
	mar.vel -= fuera * minf(0.0, mar.vel.dot(fuera))


func _ponlo(dt: float) -> void:
	barco.flota(sitio, rumbo, _giro, clampf(rapidez / Mar.TOPE, 0.0, 1.0), mar.agua, dt)


func _adios() -> void:
	fase = Fase.NADA
	barco.queue_free()
	barco = null


# ---------------------------------------------------------------- cuando y por donde sale

## Su cubierta ya esta bajada, y aqui y ahora se le puede salir al paso
func _puede() -> bool:
	if not Paquetes.completa(cual) or mar.atracado() or mar.carta.abierta or mar.vel.length() < Mar.TOPE * 0.5 or mar.nublado():
		return false
	var p := mar.sitio + mar.origen
	if mar.paso != null and Bisagra.cerca(p, DEL_PASO) or mar._paso_cerca(p) != "":
		return false
	if mar.destino != "" and mar._falta() < QUEDA:
		return false
	return mar.islas.cercana(p)[1] >= DE_TIERRA


## Por delante y a un lado, donde haya agua de por medio
func _asoma() -> void:
	var va := mar.vel.normalized()
	var banda: float = [1.0, -1.0].pick_random()
	for k in 10:
		var a: float = banda * (1.0 if k % 2 == 0 else -1.0) * randf_range(A_UN_LADO.x, A_UN_LADO.y)
		var p := mar.sitio + va.rotated(a) * ASOMA
		if not mar.islas.libre(mar.sitio + mar.origen, p + mar.origen, 16.0) or not mar.islas.dentro(p + mar.origen, mar.islas.limite) or mar.islas.cercana(p + mar.origen)[1] < SE_ACERCA * 1.4:
			continue
		sitio = p
		var d := mar.sitio + mar.vel * 14.0 - sitio
		rumbo = atan2(d.x, d.y)
		rapidez = Mar.TOPE * CORRE
		_giro = 0.0
		_popa = 0.0
		_cambia(Fase.VIENE)
		barco.visible = true
		barco.arria(false)
		_ponlo(0.0)
		barco.reset_physics_interpolation()
		mar.mandos.anuncia("¡Vela a %s!" % ("estribor" if a > 0.0 else "babor"), Islas.CUBIERTAS[cual]["asoma_solo" if mar.solo else "asoma"], 4.4)      # quien va solo no sabe que puede librarse
		Sonido.toca("campana_barco", Vector3.INF, 1.0)
		return


func _cambia(f: Fase) -> void:
	fase = f
	_lleva = 0.0


# ---------------------------------------------------------------- la persecucion

func _persigue(dt: float) -> void:
	var d := mar.sitio - sitio
	var lejos := d.length()
	# apunta a donde va a estar cuando llegue ella
	var su := mar.vel + mar.arrastre
	var t := clampf(lejos / maxf(6.0, Mar.TOPE * CORRE + maxf(0.0, -su.dot(d / maxf(lejos, 0.1)))), 0.0, 26.0)
	var a := d + su * t
	var meta := Mar.TOPE * CORRE
	if lejos < 70.0:      # ya encima: a su paso, para arrimarse y no pasar de largo
		meta = minf(meta, su.length() + 3.0 + lejos * 0.10)
	_navega(atan2(a.x, a.y), meta, dt)
	var casco := BarcoAjeno.al_casco(mar.sitio, sitio, rumbo)
	mar.mandos.se_aborda(casco < BOTON and not mar.atracado())
	if casco < TOCA_CASCO:
		alcanza()
		return
	# se le ha ganado la popa
	var va := Vector2(sin(rumbo), cos(rumbo))
	_popa = _popa + dt if lejos > 24.0 and va.dot(d / lejos) < -0.10 else maxf(0.0, _popa - dt)
	if _popa > POPA:
		_lo_deja("popa")
	elif _lleva > AGUANTA:
		_lo_deja("cansado")
	elif mar.atracado() or Engine.get_physics_frames() % 20 == 0 and mar.islas.cercana(sitio + mar.origen)[1] < SE_ACERCA:
		_lo_deja("tierra")


func _lo_deja(motivo: String) -> void:
	por_que = motivo
	_cambia(Fase.SE_VA)
	mar.mandos.se_aborda(false)
	mar.mandos.anuncia("«Hoy no.»", {"popa": "Le has ganado la popa: se da la vuelta", "cansado": "%s se cansa y se da la vuelta", "tierra": "%s no se arrima a tierra"}[motivo].replace("%s", Islas.CUBIERTAS[cual]["nombre"]), 3.4)


## Lejos de quien juega
func _hacia_fuera() -> float:
	var d := sitio - mar.sitio
	return atan2(d.x, d.y)


## Vira despacio, no se mete en tierra y no se sale del mar
func _navega(quiere: float, meta: float, dt: float) -> void:
	var falta := wrapf(quiere - rumbo, -PI, PI)
	var tope := lerpf(VIRA_ENCIMA, VIRA, smoothstep(ENCIMA.x, ENCIMA.y, sitio.distance_to(mar.sitio))) * lerpf(0.4, 1.0, smoothstep(0.0, 7.0, rapidez))
	_giro = move_toward(_giro, clampf(falta * 0.9, -tope, tope), 0.35 * dt) if rapidez > 0.2 or absf(_giro) > 0.001 else 0.0
	rumbo = wrapf(rumbo + _giro * dt, -PI, PI)
	rapidez = move_toward(rapidez, meta * clampf(1.15 - 0.45 * absf(falta), 0.45, 1.0), ACELERA * dt)
	sitio += Vector2(sin(rumbo), cos(rumbo)) * rapidez * dt
	if Engine.get_physics_frames() % 3 == 0:
		sitio = mar.islas.aparta(sitio + mar.origen, _orillas) - mar.origen


# ---------------------------------------------------------------- el abordaje

## Se han tocado, o quien juega ha pulsado «Abordar»
func alcanza() -> void:
	if fase != Fase.VIENE:
		return
	veces += 1
	_cambia(Fase.CHOCA)
	mar.mandos.se_aborda(false)
	mar.mandos.anuncia("¡Al abordaje!", "", CHOCAN + 0.6)
	mar.la_abordan(true)
	Sonido.toca("rompe_madera_grande", Vector3.INF, 0.9)
	Sonido.toca("barco_cruje", Vector3.INF, 1.0)
	mar.sacude(0.35)
	await get_tree().create_timer(CHOCAN).timeout
	if fase == Fase.CHOCA:
		mar.aborda.emit(cual)


## Los dos cascos, a la par
func _se_arrima(dt: float) -> void:
	var de_lado := Vector2(cos(mar.rumbo), -sin(mar.rumbo))
	var banda := signf(de_lado.dot(sitio - mar.sitio))
	var quiere := mar.sitio + de_lado * (banda if banda != 0.0 else 1.0) * JUNTO
	var gira := mar.rumbo if absf(wrapf(mar.rumbo - rumbo, -PI, PI)) < PI * 0.5 else mar.rumbo + PI
	sitio = sitio.lerp(quiere, 1.0 - exp(-2.4 * dt))
	rumbo = lerp_angle(rumbo, gira, 1.0 - exp(-2.0 * dt))
	rapidez = move_toward(rapidez, 0.0, 9.0 * dt)
	_giro = 0.0


## De vuelta en el mar. Ganada, se queda atras con las velas caidas; si no, se aleja con quien juega ya en su barco
func vuelve(gana: bool) -> void:
	mar.la_abordan(false)
	por_que = "vencida" if gana else "gana"
	if gana:
		var de_lado := Vector2(cos(mar.rumbo), -sin(mar.rumbo))
		var banda := signf(de_lado.dot(sitio - mar.sitio))
		sitio = mar.sitio + de_lado * (banda if banda != 0.0 else 1.0) * (JUNTO + 1.5)
		rapidez = 0.0
		_cambia(Fase.VENCIDO)
	else:
		var va := Vector2(sin(mar.rumbo), cos(mar.rumbo))
		for k in 12:      # por el costado, que se la vea irse
			var p := mar.sitio + va.rotated((0.55 + 0.45 * (k / 2)) * (1.0 if k % 2 == 0 else -1.0)) * TIRADO
			sitio = p
			if mar.islas.libre(mar.sitio + mar.origen, p + mar.origen, 14.0):
				break
		rumbo = _hacia_fuera()
		rapidez = Mar.TOPE * 0.6
		_cambia(Fase.SE_VA)
	barco.arria(gana)
	barco.visible = true
	_ponlo(0.0)
	barco.reset_physics_interpolation()


## Lo leen las pruebas y la del navegador
func estado() -> Dictionary:
	if barco == null or not barco.visible:
		return {"fase": Fase.keys()[fase]}
	return {"fase": Fase.keys()[fase], "metros": roundi(sitio.distance_to(mar.sitio)), "casco": snappedf(BarcoAjeno.al_casco(mar.sitio, sitio, rumbo), 0.1), "por_que": por_que}
