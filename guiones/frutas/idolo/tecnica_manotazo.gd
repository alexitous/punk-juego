class_name TecnicaManotazo
extends Tecnica
## Manotazo: cada toque barre por delante con una mano gigante, hasta tres seguidos: la derecha, la izquierda y los dos punos contra el suelo.

## gesto del personaje, segundo en que ya se encadena, dano y empuje
const PASOS := [["tajo1", 0.46, 14.0, 3.6], ["tajo2", 0.46, 14.0, 3.6], ["mazazo", 0.78, 22.0, 7.5]]
const ALCANCE := 5.0
const ABARCA := 72.0           ## grados a cada lado del frente
const ONDA := 2.7              ## radio del golpe de los dos punos, alrededor de donde caen
const ELEVA := 4.2
const AVISA := 0.14            ## segundos antes de dar en que ya choca con otros ataques
const ENCADENA := 0.55         ## tras un golpe, lo que se espera al siguiente toque antes de volver al primero
const ALEJA := 1.9

var golpe: IdoloManotazo
var _j: Jugador
var _paso := -1
var _t := 0.0
var _dado := false             ## el golpe ha acabado, o lo han parado
var _dados := {}               ## a quien le ha dado ya la mano que barre
var _otros := 0                ## toques pedidos mientras daba este
var _pausa := 0.0
var _aparta := false           ## la camara sigue retirada por esta habilidad
var _ficha: Choque.Ataque


func _init() -> void:
	super("manotazo", "Manotazo")


func puede() -> bool:
	return lista   # pulsar durante un golpe encadena el siguiente


func pulsa(quien: Luchador) -> void:
	if activa:
		_otros = mini(_otros + 1, maxi(1, PASOS.size() - 1 - _paso))
	else:
		_empieza(quien as Jugador, _paso + 1 if _pausa > 0.0 else 0)


func _empieza(j: Jugador, i: int) -> void:
	_j = j
	_paso = i % PASOS.size()
	_t = 0.0
	_dado = false
	_dados.clear()
	activa = true
	_ficha = Choque.nuevo(j, "manotazo", _anula.bind(j), Choque.GOLPE)
	_encara(j)
	j.gesto(PASOS[_paso][0])
	j.camara.aleja = ALEJA
	_aparta = true
	golpe = IdoloManotazo.crea(j, _paso)


## Hacia el enemigo elegido o el que se ve delante; si no hay, hacia el mas cercano, aunque este a la espalda
func _encara(j: Jugador) -> void:
	j.encara(ALCANCE + 1.5)
	var e := j.blanco(ALCANCE + 1.5)
	if e != null:
		var d := e.global_position - j.global_position
		if Vector2(d.x, d.z).length() > 0.05:
			j._encarar = atan2(d.x, d.z)


## Otro ataque se lo ha llevado: la mano se rompe donde esta
func _anula(punto: Vector3, _por: Choque.Ataque, j: Jugador) -> void:
	_dado = true
	if is_instance_valid(golpe):
		golpe.para()
	Choque.recula(j, punto)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	_pausa = maxf(0.0, _pausa - dt)
	if not activa:
		# si ya hay otra en marcha, espera a que acabe: un golpe fisico no devuelve la camara y se quedaria lejos
		if _aparta and _pausa <= 0.0 and (quien as Jugador).repertorio.en_marcha() == null and not IdoloCamara.ocupada(quien as Jugador):
			_acerca()
		return
	var j := quien as Jugador
	var antes := _t
	_t += dt
	if not _dado:
		if _paso < 2:
			_barre(j, antes)
		else:
			_machaca(j)
	if _t >= PASOS[_paso][1]:
		if _otros > 0:
			_otros -= 1
			_empieza(j, _paso + 1)
		else:
			activa = false
			_pausa = ENCADENA


## La camara vuelve, si no la esta usando ya otra habilidad
func _acerca() -> void:
	_aparta = false
	if is_instance_valid(_j) and _j.repertorio.en_marcha() == null:
		_j.camara.aleja = 0.0


func deja() -> void:
	if _aparta:
		_acerca()


## Da a cada uno cuando la mano pasa por donde esta
func _barre(j: Jugador, antes: float) -> void:
	if _t < IdoloManotazo.SALE - AVISA * 0.5:
		return
	_ficha.arco(Vector3(j.global_position.x, 0.0, j.global_position.z), j.global_basis.z, ALCANCE, cos(deg_to_rad(ABARCA)))
	var va := IdoloManotazo.angulo(antes)
	var viene := IdoloManotazo.angulo(_t)
	var frente := j.global_basis.z
	var lado := frente.cross(Vector3.UP) * (1.0 if _paso == 0 else -1.0)
	for e in _delante(j):
		if _dados.has(e):
			continue
		var d := e.global_position - j.global_position
		d.y = 0.0
		var g := rad_to_deg(atan2(d.dot(lado), d.dot(frente))) if d.length() > 0.7 else 0.0
		if d.length() > ALCANCE + e.radio or absf(g) > ABARCA or viene > g or (va <= g and _t > IdoloManotazo.SALE + 0.05):
			continue
		if not _ficha.ahora():
			return
		_dados[e] = true
		if Barrera.detiene(j.get_tree(), j.pecho(), e.pecho(), 0.15, j, 1.6, _ficha) != null:
			_dado = true
			_ficha.vivo = false
			golpe.para()
			j.camara.sacude(0.04, 0.25)
			return
		var hacia := (d.normalized() * 0.55 - lado * 0.85).normalized()   # los barre hacia el otro lado
		e.recibe(PASOS[_paso][2], hacia, PASOS[_paso][3])
		if is_instance_valid(golpe):
			golpe.clava()
		var donde := e.pecho() - hacia * e.radio
		Efectos.chispas(j.get_parent(), donde, hacia + Vector3.UP * 0.4, IdoloCascotes.LAVA, 9)
		IdoloCascotes.salta(j.get_parent(), e.global_position, 4, 0.35, 4.2, 0.20, 0.8)
		j.camara.sacude(0.045, 0.28)
	if _t >= IdoloManotazo.SALE + IdoloManotazo.BARRE:
		_dado = true
		if _dados.is_empty():
			_ficha.ahora()      # sin nadie delante, se lleva lo que haya
		_ficha.vivo = false
		j.camara.sacude(0.02, 0.2)


func _machaca(j: Jugador) -> void:
	var centro := Vector3(j.global_position.x, 0.0, j.global_position.z) + j.global_basis.z * IdoloManotazo.DELANTE
	if _t >= IdoloManotazo.CAE - AVISA:
		_ficha.disco(centro, ONDA, 2.4)
	if _t < IdoloManotazo.CAE:
		return
	_dado = true
	if not _ficha.ahora():
		return
	_ficha.vivo = false
	var mundo: Node3D = j.get_parent()
	for e in _delante(j):
		var d := e.global_position - centro
		d.y = 0.0
		if d.length() > ONDA + e.radio or Barrera.detiene(j.get_tree(), j.pecho(), e.pecho(), 0.0, j, 2.0, _ficha) != null:
			continue
		var fuera := e.global_position - j.global_position
		fuera.y = 0.0
		e.recibe(PASOS[2][2], fuera if fuera.length() > 0.05 else j.global_basis.z, PASOS[2][3])
		e.eleva(ELEVA)
	IdoloCascotes.machaca(mundo, centro, ONDA, 1.4)
	j.camara.sacude(0.10, 0.42)


## Enemigos en pie a tiro, sin mirar a que lado estan
func _delante(j: Jugador) -> Array[Luchador]:
	var r: Array[Luchador] = []
	for n in j.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando != j.bando and e.en_pie() and not e.intocable and e.global_position.y < 3.0 and e.global_position.distance_to(j.global_position) < ALCANCE + 1.6:
			r.append(e)
	return r


func paso() -> float:
	return 0.30


func muestra(padre: Node3D) -> void:
	for derecha: bool in [true, false]:
		padre.add_child(IdoloMano.crea(derecha))
	padre.add_child(IdoloManotazo.estela())
	IdoloCascotes.lanza(padre, [[padre.global_position, Vector3.ZERO, 0.4]]).set_process(false)
	var r := IdoloCascotes.rajas(padre, padre.global_position, 1.0, 9.0)
	r.set_process(false)
	r.position = Vector3.ZERO


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	IdoloIcono.mano(lienzo, c + Vector2(r * 0.16, r * 0.04), r * 0.92, col, -0.32)
	for i in 3:
		lienzo.draw_arc(c + Vector2(r * 0.55, r * 0.75), r * (1.16 + 0.26 * i), PI + 0.25 + 0.10 * i, PI + 0.95 - 0.02 * i, 12, col, maxf(3.0, r * 0.11), true)
	return true
