class_name EclipseTotal
extends Node3D
## Lo que dura una Totalidad: un disco negro tapa el sol sobre sus manos, cae la noche, 8 s con mas fuerza y mas velocidad, y al final
## el anillo de diamante, un destello que barre 10 m. Es un nodo aparte porque sigue mientras el personaje usa otras habilidades.
## Si cae o cambia de fruta se quita todo sin el golpe del final.

enum Fase { TAPA, REINA, AVISA, BARRE, ACABA }

const TARDA := 0.80            ## segundos en tapar el sol
const CUBRE := 0.35            ## parte del dano que recibe mientras lo tapa: esta quieto y con los brazos en alto
const DURA := 8.0
const DEPRISA := 1.3           ## anda y corre un 30 % mas
const AVISO := 0.70            ## los ultimos de la noche: se ve hasta donde va a llegar el destello
const RADIO := 10.0
const DANO := 54.0
const EMPUJE := 9.0
const ALCANZA_ALTO := 3.2      ## a quien tenga los pies mas arriba no le llega
const BARRIDO := 0.30          ## lo que tarda el destello en llegar al borde
const ASOMA := 0.15            ## un poco antes ya choca con otros ataques
const ALTO := 2.95             ## a que altura esta el sol que tapa
const TALLA := 0.74
const ANILLO := 0.42           ## el que lleva sobre la cabeza al final, con el diamante
const ALTO_ANILLO := 2.40
const ENFRIA := 1.5            ## lo que tarda en borrarse la marca quemada del destello
const CENIZA := Color(0.20, 0.12, 0.14)

var quien: Luchador
var fase := Fase.TAPA
var _t := 0.0
var _centro := Vector3.ZERO
var _dados: Array[Luchador] = []
var _ficha: Choque.Ataque
var _astro: EclipseDisco
var _aro: EclipseDisco         ## a sus pies: cuenta lo que queda
var _cerco: EclipseDisco       ## hasta donde llega el final
var _puesto := false
var _cubierto := false
var _quemado := false          ## el destello ha llegado al borde y deja marca
var _brillo := -1              ## numero de la estrella del diamante


static func crea(quien_: Jugador) -> EclipseTotal:
	var e := EclipseTotal.new()
	e.quien = quien_
	e._monta()
	e.position = quien_.global_position
	quien_.get_parent().add_child(e)
	quien_.encaja *= CUBRE
	e._cubierto = true
	return e


func _monta() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_astro = EclipseDisco.crea(TALLA, 0.46, 1.0, false, 16.0)
	_astro.pon("mira", 1.0)
	_astro.pon("luna", 2.6)
	_astro.pon("velo", 1.0)
	_astro.pon("hay", 0.0)
	_astro.pintura.render_priority = 2
	_astro.position.y = ALTO
	add_child(_astro)
	_aro = EclipseDisco.crea(0.80, 0.30, 0.0, true, 20.0)
	_aro.pon("velo", 0.0)
	_aro.pon("aro", 0.07)
	_aro.pon("gira", 0.05)
	_aro.pon("hay", 0.0)
	_aro.position.y = 0.024
	_aro.visible = false
	add_child(_aro)
	_cerco = EclipseDisco.crea(RADIO, 0.9, 0.0, true, 48.0)
	_cerco.pon("velo", 0.0)
	_cerco.pon("aro", 0.12)
	_cerco.pon("gira", 0.02)
	_cerco.pon("borde", 0.03)
	_cerco.pon("hay", 0.0)
	_cerco.position.y = 0.022
	_cerco.visible = false
	add_child(_cerco)


## En plena noche: con mas fuerza, y otro toque la adelanta
func reina() -> bool:
	return fase == Fase.REINA


## Llega ya el final
func remata() -> void:
	if fase == Fase.REINA:
		_avisa()


## Se acaba sin golpe: ha caido o ha cambiado de fruta
func corta() -> void:
	_quita()
	if fase != Fase.ACABA:
		fase = Fase.ACABA
		_t = 0.0


## Lo que le tiene puesto
func _quita() -> void:
	_descubre()
	if _ficha != null:
		_ficha.vivo = false
	if not _puesto:
		return
	_puesto = false
	if is_instance_valid(quien):
		quien.remove_meta(EclipseComun.EN_TOTALIDAD)
		if quien.freno() > 1.0:
			quien._freno_t = 0.0
		var n := EclipseNoche.hay(quien.get_parent()) if quien.is_inside_tree() else null
		if n != null:
			n.suelta(quien)


func _descubre() -> void:
	if _cubierto and is_instance_valid(quien):
		quien.encaja = minf(1.0, quien.encaja / CUBRE)
	_cubierto = false


func _exit_tree() -> void:
	_quita()


func _physics_process(dt: float) -> void:
	if not is_instance_valid(quien) or not quien.is_inside_tree():
		queue_free()
		return
	if fase < Fase.BARRE and (not quien.en_pie() or (quien as Jugador).repertorio.id_fruta != "eclipse"):
		corta()
	_t += dt
	match fase:
		Fase.TAPA:
			if _t >= TARDA:
				_anochece()
		Fase.REINA:
			quien.frena(DEPRISA, 0.1)
			if _t >= DURA - AVISO:
				_avisa()
		Fase.AVISA:
			quien.frena(DEPRISA, 0.1)
			if _t >= AVISO - ASOMA:
				_ficha.disco(quien.global_position, RADIO, 2.6)
			if _t >= AVISO and _ficha.ahora():
				_destella()
		Fase.BARRE:
			_barre(clampf(_t / BARRIDO, 0.0, 1.0))
			if fase == Fase.BARRE and _t >= BARRIDO:
				_quemado = true
				corta()
		Fase.ACABA:
			if _t >= (ENFRIA if _quemado else 0.4):
				queue_free()


func _anochece() -> void:
	fase = Fase.REINA
	_t = 0.0
	_descubre()
	_puesto = true
	quien.set_meta(EclipseComun.EN_TOTALIDAD, true)
	EclipseNoche.de(get_parent()).pide(quien)
	_astro.pon("modo", 0.0)
	EclipseRayos.de(get_parent()).diamante(quien.global_position + Vector3.UP * ALTO, 3.0, 0.45)
	(quien as Jugador).camara.sacude(0.09, 0.5)


func _avisa() -> void:
	fase = Fase.AVISA
	_t = 0.0
	_ficha = Choque.nuevo(quien, "totalidad", _anula, Choque.GOLPE)
	_astro.pon("radio", ANILLO)
	_astro.pon("corona", 0.0)
	_astro.pon("aro", 0.075)
	_brillo = EclipseRayos.de(get_parent()).diamante(_del_diamante(), 0.62, AVISO * 2.2)


## Arriba a la derecha del anillo, visto desde la camara
func _del_diamante() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	var lado := cam.global_basis.x if cam else Vector3.RIGHT
	return global_position + Vector3.UP * (ALTO_ANILLO + ANILLO * 0.70) + lado * ANILLO * 0.78


func _destella() -> void:
	fase = Fase.BARRE
	_t = 0.0
	_centro = quien.global_position
	# el golpe es con su fuerza de siempre: la noche se acaba aqui
	var vive := _ficha
	_ficha = null
	_quita()
	_ficha = vive
	# el cerco del aviso pasa a ser el destello: un sol de luz que crece por el suelo hasta el borde
	_cerco.pon("negro", EclipseComun.CLARO)
	_cerco.pon("aro", 0.45)
	_cerco.pon("corona", 1.3)
	_cerco.pon("puntas", 28.0)
	_cerco.pon("hay", 1.0)
	_cerco.pon("velo", 0.75)
	EclipseRayos.de(get_parent()).diamante(_centro + Vector3.UP * ALTO_ANILLO, 3.8, 0.42)
	(quien as Jugador).camara.sacude(0.16, 0.6)


## A cada uno le llega cuando pasa el destello
func _barre(u: float) -> void:
	var r := RADIO * (1.0 - (1.0 - u) * (1.0 - u))
	_ficha.disco(_centro, maxf(r, 1.0), 2.6)
	var alto := _centro + Vector3.UP * 1.1
	for e in EclipseComun.cerca(quien, _centro, r + 0.2):
		if e in _dados or e.global_position.y > ALCANZA_ALTO:
			continue
		if not _ficha.ahora():
			return
		_dados.append(e)
		if not EclipseComun.pared(quien, alto, e.pecho()).is_empty() or Barrera.detiene(get_tree(), alto, e.pecho(), 0.0, quien, 1.8, _ficha) != null:
			continue
		var d := EclipseComun.llano(e.global_position - _centro)
		e.recibe(DANO, d if d.length() > 0.05 else Vector3.BACK, EMPUJE)
		EclipseRayos.de(get_parent()).destello(e.pecho(), 0.9, 0.3)


func _anula(punto: Vector3, _por: Choque.Ataque) -> void:
	if fase == Fase.AVISA or fase == Fase.BARRE:
		EclipseRayos.de(get_parent()).destello(punto, 1.2, 0.3)
		corta()


func _process(_dt: float) -> void:
	if is_instance_valid(quien) and fase < Fase.BARRE:
		global_position = quien.get_global_transform_interpolated().origin
	match fase:
		Fase.TAPA:
			_astro.pon("hay", clampf(_t / 0.22, 0.02, 1.0))
			# la luna entra despacio y acaba de golpe
			_astro.pon("luna", 2.6 * (1.0 - smoothstep(0.16, 0.92, _t / TARDA)))
		Fase.REINA:
			# el eclipse sube al cielo, donde ya se ve el grande
			var u := clampf(_t / 0.55, 0.0, 1.0)
			_astro.pon("golpe", 1.0 - u)
			_astro.position.y = ALTO + 3.5 * u * u
			_astro.pon("hay", 1.0 - u * u)
			_astro.visible = u < 1.0
			_aro.visible = true
			_aro.pon("hay", clampf(_t / 0.3, 0.02, 1.0))
			_aro.pon("queda", clampf(1.0 - _t / (DURA - AVISO), 0.02, 0.998))
		Fase.AVISA:
			var u := clampf(_t / AVISO, 0.0, 1.0)
			_aro.visible = false
			_cerco.visible = true
			_cerco.pon("hay", clampf(u * 2.2, 0.02, 1.0))
			_astro.visible = true
			_astro.position.y = ALTO_ANILLO
			_astro.pon("golpe", 0.0)
			_astro.pon("hay", clampf(u * 2.6, 0.02, 1.0))
			var d := _del_diamante()
			EclipseRayos.de(get_parent()).ajusta(_brillo, d, d)
			var n := EclipseNoche.hay(get_parent())
			if n != null:
				n.diamante(u * u)
		Fase.BARRE:
			var u := clampf(_t / BARRIDO, 0.0, 1.0)
			global_position = _centro
			_astro.visible = false
			_cerco.pon("radio", maxf(0.3, RADIO * (1.0 - (1.0 - u) * (1.0 - u))))
			_cerco.pon("velo", 0.75 * (1.0 - u))
		Fase.ACABA when _quemado:
			_enfria(clampf(_t / ENFRIA, 0.0, 1.0))
		Fase.ACABA:
			var v := 1.0 - clampf(_t / 0.30, 0.0, 1.0)
			_cerco.pon("alfa", v)
			_cerco.pon("aro", 0.45 * v)
			for d in [_astro, _aro]:
				if d.visible:
					d.pon("hay", v)


## El anillo del destello se queda marcado en el suelo, se vuelve ceniza y se borra; y otro pequeno donde estaba el
func _enfria(u: float) -> void:
	var f := smoothstep(0.0, 0.45, u)
	for d in [_cerco, _aro]:
		d.visible = true
		d.pon("claro", EclipseComun.CLARO.lerp(CENIZA, f))
		d.pon("oro", EclipseComun.ORO.lerp(CENIZA, f))
		d.pon("carmesi", EclipseComun.CARMESI.lerp(CENIZA, f))
		d.pon("alfa", 1.0 - smoothstep(0.60, 1.0, u))
		d.pon("hay", 1.0)
	_aro.pon("queda", 1.0)
	_aro.pon("corona", 0.55)
	_cerco.pon("radio", RADIO)
	_cerco.pon("velo", 0.0)
	_cerco.pon("aro", lerpf(0.45, 0.16, f))
	_cerco.pon("corona", lerpf(1.3, 0.8, f))


static func muestra(padre: Node3D) -> void:
	var e := EclipseTotal.new()
	e._monta()
	padre.add_child(e)
	e.set_process(false)
	e.set_physics_process(false)
	for d in [e._astro, e._aro, e._cerco]:
		d.visible = true
		d.position = Vector3.ZERO
		d.pon("hay", 1.0)
	EclipseNoche.muestra(padre)
