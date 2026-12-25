class_name Trafico
extends Node3D
## Los barcos que andan por cada mar a lo suyo, de isla en isla: dos o tres, patrulleras de la Marina y piratas al azar (Islas.CUBIERTAS). Ninguno ataca, ni persigue, ni corta el paso:
## a quien se les pone por la proa, le ceden. Al lado de uno sale el boton «Abordar», y solo entonces se pelea en su cubierta (Abordaje, que lo pone Viaje al oir Mar.aborda).
## Al vencido se lo traga el mar, y su hueco se queda vacio un buen rato. Lo lleva Mar: los barcos van en sus metros, como `sitio` y `rumbo` suyos; las rutas, en metros del mundo.

const SON := 3                 ## huecos en cada mar. El ultimo, solo la mitad de las veces
const VA := 0.52               ## lo que corren, en partes de lo que corre quien juega: se les alcanza cuando se quiera
const ACELERA := 1.2
const VIRA := 0.24             ## radianes por segundo, como mucho
const DE_TIERRA := 140.0       ## metros a los que pasan de las orillas...
const HOLGURA := 60.0          ## ...lo que dejan a cada lado de su linea...
const DEL_PASO := 1700.0       ## ...y lo que se apartan de La Bisagra
const LARGO := Vector2(700.0, 5200.0)      ## lo que mide un tramo suyo
const EMPIEZA := 420.0         ## al zarpar, ninguno mas cerca que esto
const DELANTE := 460.0         ## y el que se pide en la direccion, a esto del muelle
const SE_VE := 2200.0          ## metros a los que se dejan de dibujar...
const SE_VE_EN_EL_PASO := 700.0      ## ...y cerca de La Bisagra, que va justa de dibujos
const AVISA := 620.0           ## a los que se dice que hay uno
const CEDE := Vector2(60.0, 180.0)      ## metros entre los que frena y se aparta de quien tiene por la proa
const BOTON := 25.0            ## metros a su costado a los que se le puede abordar
const AIRE := 2.2              ## y los que quedan siempre entre el y el centro del barco de quien juega
const CHOCAN := 1.0            ## segundos desde que se le aborda hasta que cae el telon
const JUNTO := 8.4             ## metros de un centro al otro, ya abarloados
const TIRADO := 300.0          ## a los que queda si lo han tirado al agua
const VACIO := 600.0           ## segundos de juego que el hueco de un vencido se queda sin nadie
const SE_HUNDE := Vector2(1.5, 24.0)      ## segundos que aguanta a flote, y los que tarda en irse abajo
const SE_PIERDEN := 260.0      ## metros a los que ya no se distingue el bote de su gente

static var fuerza := ""        ## "0": ninguno. "1", o el nombre de uno: ese, nada mas salir del muelle. En la web, ?abordaje=
static var _vacios := {}       ## hueco de cada mar -> segundo de juego hasta el que no hay nadie

var mar: Mar
var barcos: Array[BarcoAjeno] = []
var cerca: BarcoAjeno          ## al que se puede abordar ahora mismo
var con: BarcoAjeno            ## al que se esta abordando, o en cuya cubierta se pelea
var veces := 0                 ## los abordajes de este viaje (pruebas)

var _mat: ShaderMaterial
var _mira := 0.0
var _por_botar: Array[int] = []
var _orillas := {}             ## barco -> lo que tiene a mano (IslasMar.Vecindad)


func _init(el_mar: Mar) -> void:
	mar = el_mar
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT


static func _ahora() -> float:
	return Engine.get_physics_frames() / 60.0


## Sale del muelle: los de ese mar ya estan en sus rutas
func zarpa(mat: ShaderMaterial) -> void:
	_mat = mat
	_llama_a_los_suyos()
	while not _por_botar.is_empty():
		_bota(_por_botar.pop_front())


## Ha cruzado La Bisagra: estos se quedan atras, y los del otro mar van saliendo de uno en uno
func cambia_de_mar() -> void:
	for b in barcos:
		b.queue_free()
	barcos.clear()
	_orillas.clear()
	cerca = null
	_llama_a_los_suyos()


func _llama_a_los_suyos() -> void:
	_por_botar.clear()
	if fuerza == "0":
		return
	if fuerza != "":
		_por_botar.append(0)
		return
	for hueco in SON:
		if _vacios.get([mar.zona, hueco], 0.0) <= _ahora() and (hueco < SON - 1 or randf() < 0.5):
			_por_botar.append(hueco)


## Los que hay, el mas cercano primero: sus cubiertas se bajan por ese orden
func cuales() -> Array[String]:
	var r: Array[String] = []
	var orden := barcos.duplicate()
	orden.sort_custom(func(a: BarcoAjeno, b: BarcoAjeno) -> bool: return a.sitio.distance_squared_to(mar.sitio) < b.sitio.distance_squared_to(mar.sitio))
	for b: BarcoAjeno in orden:
		if not b.cual in r:
			r.append(b.cual)
	return r


## Tiene uno pegado al costado
func abordando() -> bool:
	return con != null


func corre_origen(d: Vector2) -> void:
	for b in barcos:
		b.corre(d)
		if b.visible:
			_ponlo(b, 0.0)
			b.reset_physics_interpolation()


# ---------------------------------------------------------------- sus rutas

func _bota(hueco: int) -> void:
	var todos: Array = Islas.CUBIERTAS.keys()
	var b := BarcoAjeno.new(fuerza if Islas.CUBIERTAS.has(fuerza) else todos.pick_random() if fuerza != "" or hueco > 1 else todos[(hueco + int(randf() < 0.5)) % todos.size()], _mat)      # los dos primeros, uno de cada
	b.hueco = hueco
	if not (_delante(b) if fuerza != "" else _en_ruta(b)):
		b.free()
		return
	b.rumbo = atan2(b.va_a.x - b.viene_de.x, b.va_a.y - b.viene_de.y)
	b.rapidez = Mar.TOPE * VA
	barcos.append(b)
	_orillas[b] = IslasMar.Vecindad.new()
	add_child(b)
	_mira_uno(b)
	_ponlo(b, 0.0)
	b.reset_physics_interpolation()


## En cualquier parte de un tramo entre dos islas; el primero, de los que salen o llegan a la isla de la que se zarpa
func _en_ruta(b: BarcoAjeno) -> bool:
	var ids := mar.islas.suyas()
	for vez in 24:
		var id: String = mar.desde if b.hueco == 0 and vez < 8 and mar.desde in ids else ids.pick_random()
		var p := _ante(id, IslasMar.sitio(id) + Vector2.from_angle(randf() * TAU))
		b.hacia = id
		if not _vale(p) or not _otro_tramo(b, p):
			continue
		if randf() < 0.5:
			b.da_la_vuelta(id)
		b.sitio = b.viene_de.lerp(b.va_a, randf_range(0.08, 0.92)) - mar.origen
		if b.sitio.distance_to(mar.sitio) > EMPIEZA:
			return true
	return false


## Por delante del muelle, cruzandose: para verlo ya
func _delante(b: BarcoAjeno) -> bool:
	var va := Vector2(sin(mar.rumbo), cos(mar.rumbo))
	for k in 40:
		var p := mar.sitio + mar.origen + va.rotated(0.16 * (k / 2) * (1.0 if k % 2 == 0 else -1.0)) * DELANTE
		b.hacia = ""
		if IslasMar.dentro(p, mar.islas.limite) and mar.islas.cercana(p)[1] > HOLGURA and _otro_tramo(b, p):
			b.sitio = p - mar.origen
			return true
	return false


## A que se arrima un barco que va a esa isla: pasa por delante, por un lado u otro
func _ante(id: String, de: Vector2) -> Vector2:
	var c := IslasMar.sitio(id)
	return c + Vector2.from_angle((de - c).angle() + randf_range(0.3, 1.2) * (1.0 if randf() < 0.5 else -1.0)) * (mar.islas.radio(id) + randf_range(DE_TIERRA + 20.0, DE_TIERRA * 2.2))


func _vale(p: Vector2) -> bool:
	return IslasMar.dentro(p, mar.islas.limite) and mar.islas.cercana(p)[1] >= DE_TIERRA and not _junto_al_paso(p, p)


func _junto_al_paso(a: Vector2, b: Vector2) -> bool:
	return mar.paso != null and Geometry2D.get_closest_point_to_segment(Bisagra.P, a, b).distance_to(Bisagra.P) < DEL_PASO


## De ahi a otra isla a la que se llegue en linea recta
func _otro_tramo(b: BarcoAjeno, de: Vector2) -> bool:
	var ids := mar.islas.suyas()
	ids.shuffle()
	for id in ids:
		if id == b.hacia:
			continue
		var q := _ante(id, de)
		var largo := de.distance_to(q)
		if largo > LARGO.x and largo < LARGO.y and _vale(q) and not _junto_al_paso(de, q) and mar.islas.libre(de, q, HOLGURA):
			b.viene_de = de
			b.va_a = q
			b.hacia = id
			return true
	return false


# ---------------------------------------------------------------- lo que hacen

## Cada paso, despues de mover el barco de quien juega
func paso(dt: float) -> void:
	if not _por_botar.is_empty() and Engine.get_physics_frames() % 24 == 0:
		_bota(_por_botar.pop_front())
	_mira -= dt
	var toca := _mira <= 0.0
	if toca:
		_mira = 0.25
	cerca = null
	for b: BarcoAjeno in barcos.duplicate():
		b.lleva += dt
		match b.fase:
			BarcoAjeno.Fase.VA:
				_sigue(b, dt)
			BarcoAjeno.Fase.CHOCA:
				_se_arrima(b, dt)
			BarcoAjeno.Fase.SE_HUNDE:
				b.hundido = clampf((b.lleva - SE_HUNDE.x) / SE_HUNDE.y, 0.0, 1.0)
				b.rapidez = move_toward(b.rapidez, 0.0, dt)
				if b.hundido >= 1.0 and (b.lleva > 180.0 or b.queda_su_gente(mar.sitio) > SE_PIERDEN):
					_quita(b)
					continue
		if toca:
			_mira_uno(b)
		if b.visible:
			_que_no_se_atraviese(b)
			_ponlo(b, dt)
		if b.fase == BarcoAjeno.Fase.VA and con == null and not mar.atracado() and b.al_costado(mar.sitio) < BOTON and Paquetes.completa(b.cual):
			cerca = b
	mar.mandos.se_aborda(cerca != null)


func _ponlo(b: BarcoAjeno, dt: float) -> void:
	b.flota(mar.agua, dt)


func _quita(b: BarcoAjeno) -> void:
	barcos.erase(b)
	_orillas.erase(b)
	b.queue_free()


## Si se dibuja, y si es la primera vez que se le tiene a la vista
func _mira_uno(b: BarcoAjeno) -> void:
	var lejos := b.sitio.distance_to(mar.sitio)
	var antes := b.visible
	b.visible = lejos < (SE_VE_EN_EL_PASO if mar.paso != null and Bisagra.cerca(mar.sitio + mar.origen, DEL_PASO) else SE_VE)
	if b.visible and not antes:
		_ponlo(b, 0.0)
		b.reset_physics_interpolation()
	if b.visto or lejos > AVISA or b.fase != BarcoAjeno.Fase.VA or mar.carta.abierta or mar.atracado() or mar.nublado() or not mar.islas.libre(mar.sitio + mar.origen, b.sitio + mar.origen, 2.0):
		return
	b.visto = true
	var a := Vector2(sin(mar.rumbo), cos(mar.rumbo)).angle_to(b.sitio - mar.sitio)
	var por := "por la proa" if absf(a) < 0.35 else "por la popa" if absf(a) > 2.7 else "a estribor" if a > 0.0 else "a babor"
	mar.mandos.anuncia("¡Vela %s!" % por, Islas.CUBIERTAS[b.cual]["asoma"], 3.4)
	Sonido.toca("campana_barco", Vector3.INF, 0.5)


## A su ruta, sin meterse en tierra. Si tiene a alguien por la proa, frena y se le aparta
func _sigue(b: BarcoAjeno, dt: float) -> void:
	var p := b.sitio + mar.origen
	if p.distance_to(b.va_a) < 60.0 and not _otro_tramo(b, b.va_a):
		b.da_la_vuelta()
	var d := b.va_a - p
	var quiere := atan2(d.x, d.y)
	var meta := Mar.TOPE * VA
	var a := mar.sitio - b.sitio
	var lejos := a.length()
	if lejos < CEDE.y:
		var cae := wrapf(atan2(a.x, a.y) - b.rumbo, -PI, PI)
		if absf(cae) < 1.2:
			var cuanto := 1.0 - smoothstep(CEDE.x, CEDE.y, lejos)
			meta *= lerpf(1.0, 0.25, cuanto)
			quiere = b.rumbo - (signf(cae) if cae != 0.0 else 1.0) * 0.8 * cuanto
	var falta := wrapf(quiere - b.rumbo, -PI, PI)
	var tope := VIRA * lerpf(0.4, 1.0, smoothstep(0.0, 6.0, b.rapidez))
	b.giro = move_toward(b.giro, clampf(falta * 0.8, -tope, tope), 0.25 * dt)
	b.rumbo = wrapf(b.rumbo + b.giro * dt, -PI, PI)
	b.rapidez = move_toward(b.rapidez, meta * clampf(1.15 - 0.45 * absf(falta), 0.45, 1.0), ACELERA * dt)
	b.sitio += Vector2(sin(b.rumbo), cos(b.rumbo)) * b.rapidez * dt
	if Engine.get_physics_frames() % 6 == 0:
		b.sitio = mar.islas.aparta(b.sitio + mar.origen, _orillas[b]) - mar.origen


## El barco de quien juega resbala por su costado
func _que_no_se_atraviese(b: BarcoAjeno) -> void:
	var falta := AIRE - b.al_costado(mar.sitio)
	if falta <= 0.0 or b == con or b.hundido > 0.3:
		return
	var fuera := b.hacia_fuera(mar.sitio)
	mar.sitio += fuera * falta
	mar.vel -= fuera * minf(0.0, mar.vel.dot(fuera))


# ---------------------------------------------------------------- el abordaje

## Quien juega ha pulsado «Abordar»
func alcanza() -> void:
	if cerca == null or con != null:
		return
	con = cerca
	cerca = null
	veces += 1
	con.pasa_a(BarcoAjeno.Fase.CHOCA)
	mar.mandos.se_aborda(false)
	mar.mandos.anuncia("¡Al abordaje!", "", CHOCAN + 0.6)
	mar.la_abordan(true)
	Sonido.toca("rompe_madera_grande", Vector3.INF, 0.9)
	Sonido.toca("barco_cruje", Vector3.INF, 1.0)
	mar.sacude(0.35)
	await get_tree().create_timer(CHOCAN).timeout
	if con != null and con.fase == BarcoAjeno.Fase.CHOCA:
		mar.aborda.emit(con.cual)


## Los dos cascos, a la par
func _se_arrima(b: BarcoAjeno, dt: float) -> void:
	var de_lado := Vector2(cos(mar.rumbo), -sin(mar.rumbo))
	var banda := signf(de_lado.dot(b.sitio - mar.sitio))
	var quiere := mar.sitio + de_lado * (banda if banda != 0.0 else 1.0) * JUNTO
	var gira := mar.rumbo if absf(wrapf(mar.rumbo - b.rumbo, -PI, PI)) < PI * 0.5 else mar.rumbo + PI
	b.sitio = b.sitio.lerp(quiere, 1.0 - exp(-2.4 * dt))
	b.rumbo = lerp_angle(b.rumbo, gira, 1.0 - exp(-2.0 * dt))
	b.rapidez = move_toward(b.rapidez, 0.0, 9.0 * dt)
	b.giro = 0.0


## De vuelta en el mar. como: "gana", y el barco se hunde; "deja", y sigue su ruta con la gente que le quede; "pierde": lo mismo, pero ya lejos, que a quien juega lo han tirado al agua
func vuelve(como: String) -> void:
	mar.la_abordan(false)
	var b := con
	con = null
	if como == "gana":
		var de_lado := Vector2(cos(mar.rumbo), -sin(mar.rumbo))
		var banda := signf(de_lado.dot(b.sitio - mar.sitio))
		b.sitio = mar.sitio + de_lado * (banda if banda != 0.0 else 1.0) * (JUNTO + 1.5)
		b.rapidez = 0.0
		b.pasa_a(BarcoAjeno.Fase.SE_HUNDE)
		_se_van_remando(b)
		_vacios[[mar.zona, b.hueco]] = _ahora() + VACIO
		mar.mandos.anuncia("¡Barco vencido!", Islas.CUBIERTAS[b.cual]["vencido"], 4.4)
	else:
		if como == "pierde":
			_lejos_de_el(b)
		b.rapidez = Mar.TOPE * VA * 0.7
		b.pasa_a(BarcoAjeno.Fase.VA)
	b.visible = true
	_ponlo(b, 0.0)
	b.reset_physics_interpolation()


## Su gente, en el bote: de la punta que ve quien juega, y hacia donde haya agua
func _se_van_remando(b: BarcoAjeno) -> void:
	var va := Vector2(sin(b.rumbo), cos(b.rumbo))
	var a_el := (mar.sitio - b.sitio).normalized()
	var punta := va * (1.0 if va.dot(Vector2(sin(mar.rumbo), cos(mar.rumbo))) >= 0.0 else -1.0)      # por delante de su proa
	var donde := b.sitio + punta * (BarcoAjeno.MEDIO + 5.0) + a_el * 2.0
	var hacia := punta
	for k in 12:
		hacia = (punta - a_el * 0.35).normalized().rotated(0.5 * ((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0))
		if mar.islas.libre(donde + mar.origen, donde + mar.origen + hacia * SE_PIERDEN, 6.0):
			break
	b.arria_el_bote(donde, hacia, mar.agua)


## Por el costado, que se le vea irse
func _lejos_de_el(b: BarcoAjeno) -> void:
	var va := Vector2(sin(mar.rumbo), cos(mar.rumbo))
	for k in 12:
		var p := mar.sitio + va.rotated((0.55 + 0.45 * (k / 2)) * (1.0 if k % 2 == 0 else -1.0)) * TIRADO
		b.sitio = p
		if mar.islas.libre(mar.sitio + mar.origen, p + mar.origen, 14.0):
			break
	if not _otro_tramo(b, b.sitio + mar.origen):
		b.viene_de = b.sitio + mar.origen
	var d := b.sitio - mar.sitio
	b.rumbo = atan2(d.x, d.y)


## Lo leen las pruebas y la del navegador. angulo: por donde cae, respecto a lo que mira la camara (0, delante)
func estado() -> Array:
	return barcos.map(func(b: BarcoAjeno) -> Dictionary:
		var d := b.sitio - mar.sitio
		return {"cual": b.cual, "fase": BarcoAjeno.Fase.keys()[b.fase], "metros": roundi(d.length()), "casco": snappedf(b.al_costado(mar.sitio), 0.1), "angulo": snappedf(wrapf(PI - atan2(d.x, d.y) + mar.camara.guinada, -PI, PI), 0.01),
			"bajas": b.bajas.size(), "se_ve": b.visible})
