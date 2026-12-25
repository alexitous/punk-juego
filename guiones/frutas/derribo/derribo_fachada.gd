class_name DerriboFachada
extends Node3D
## La fachada de una casa vieja: sale del suelo detras del rival, se le abren las grietas y se le cae encima entera, hacia quien la ha llamado.

enum Fase { SALE, CRUJE, CAE, QUEDA, SE_HUNDE }

const DETRAS := 2.6            ## metros detras del rival a los que sale
const SALE := 0.34
const CRUJE := 0.20
const CAE := 0.42
const QUEDA := 1.0
const SE_HUNDE := 0.45
const DANO := 30.0
const ATURDE := 0.8
const ASOMA := 0.15

var quien: Jugador
var hacia := Vector3.FORWARD   ## de quien la llama al rival; cae al reves
var fase := Fase.SALE
var t := 0.0
var trozos := 0
var ficha: Choque.Ataque
var _pared: Node3D
var _entera: MeshInstance3D
var _grietas: MeshInstance3D
var _losas: MeshInstance3D
var _marca: ComunSuelo


static func alza(j: Jugador, donde: Vector3, trozos_: int) -> DerriboFachada:
	var f := DerriboFachada.new()
	f.quien = j
	f.trozos = trozos_
	var d := Comun.llano(donde - j.global_position)
	f.hacia = d.normalized() if d.length() > 0.3 else Comun.frente(j)
	var detras := Comun.libre(j, donde, f.hacia, DETRAS, 0.35)
	f.position = Comun.llano(donde) + f.hacia * detras
	f.rotation.y = atan2(-f.hacia.x, -f.hacia.z)
	f.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	f.ficha = Choque.nuevo(j, "fachada", f._anula)
	j.get_parent().add_child(f)
	return f


func _ready() -> void:
	_marca = ComunSuelo.crea(ComunSuelo.CARRIL, Vector2(DerriboPiezas.ANCHO, DerriboPiezas.ALTO), DerriboPiezas.AMARILLO)
	_marca.position = Vector3(0.0, ComunSuelo.ALTO, DerriboPiezas.ALTO * 0.5)
	_marca.rotation.y = PI
	add_child(_marca)
	_pared = Node3D.new()
	add_child(_pared)
	_entera = ComunMalla.pieza(DerriboPiezas.fachada(), 0.0072)
	_grietas = ComunMalla.pieza(DerriboPiezas.grietas(), 0.0001)
	_grietas.visible = false
	_pared.add_child(_entera)
	_pared.add_child(_grietas)
	_pared.position.y = -DerriboPiezas.ALTO - 0.3
	Efectos.humo(get_parent(), global_position + Vector3.UP * 0.2, Comun.POLVO, 12, 0.34, 4.4, 0.7, 0.8)
	Comun.sacude(quien, global_position, 0.05, 0.4)


func dano() -> float:
	return roundf(DANO * (1.0 + DerriboCascote.POR * trozos))


func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	ficha.vivo = false
	if not is_inside_tree() or fase > Fase.CAE:
		return
	ComunTrozos.revienta(get_parent(), global_position + Vector3.UP * 2.4, "cascote", DerriboPiezas.DE_CASA, 20, 0.44, 5.0, Vector3.ZERO, 1.6, 2.4)
	queue_free()


func _pasa(a: Fase) -> void:
	fase = a
	t = 0.0


func _physics_process(dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	t += dt
	if fase < Fase.QUEDA:
		Comun.mira(self, quien, 2.4)
	match fase:
		Fase.SALE:
			if t >= SALE:
				_pasa(Fase.CRUJE)
				_grietas.visible = true
				Comun.sacude(quien, global_position, 0.03, 0.2)
				ComunTrozos.revienta(get_parent(), global_position + Vector3.UP * 4.4 - hacia * 0.4, "cascara", [DerriboPiezas.TEJA, DerriboPiezas.YESO], 7, 0.24, 2.4, -hacia * 1.6, 1.4)
		Fase.CRUJE:
			if t >= CRUJE:
				_pasa(Fase.CAE)
		Fase.CAE:
			if t > CAE - ASOMA:
				ficha.tramo(global_position, global_position - hacia * DerriboPiezas.ALTO, DerriboPiezas.ANCHO * 0.5)
				ficha.bajo = 0.0
				ficha.alto = 3.0
			if t >= CAE and ficha.ahora():
				ficha.vivo = false
				_pasa(Fase.QUEDA)
				_golpea()
		Fase.QUEDA:
			if t >= QUEDA:
				_pasa(Fase.SE_HUNDE)
		Fase.SE_HUNDE:
			if t >= SE_HUNDE:
				queue_free()


func _golpea() -> void:
	Comun.deja_de_mirar(self, quien)
	_marca.queue_free()
	_pared.queue_free()
	_losas = ComunMalla.pieza(DerriboPiezas.losas(), 0.0062)
	add_child(_losas)
	var medio := global_position - hacia * DerriboPiezas.ALTO * 0.5
	Comun.hunde(ficha, medio, 2.8, 0.8)
	for e in Comun.rivales(quien):
		var l := to_local(e.global_position)
		if absf(l.x) > DerriboPiezas.ANCHO * 0.5 + e.radio * 0.6 or l.z < -0.4 or l.z > DerriboPiezas.ALTO + e.radio * 0.6 or l.y > 3.0:
			continue
		if Barrera.detiene(get_tree(), e.pecho() + Vector3.UP * 3.4, e.pecho(), 0.0, quien, 2.2) != null:
			continue
		e.recibe(dano(), -hacia, 2.4)
		e.aturde(ATURDE)
	var lado := hacia.cross(Vector3.UP)
	for i in 4:
		Efectos.humo(get_parent(), medio + lado * (i - 1.5) * 1.6 + Vector3.UP * 0.25, Comun.POLVO, 6, 0.44, 5.4, 0.9, 0.9)
	ComunTrozos.revienta(get_parent(), medio + Vector3.UP * 0.4, "cascote", DerriboPiezas.DE_CASA, 22, 0.34, 6.4, Vector3.ZERO, 2.0)
	Efectos.aro(get_parent(), medio + Vector3.UP * 0.02, 4.2, DerriboPiezas.AMARILLO, 0.45, 0.20)
	Comun.sacude(quien, medio, 0.115, 0.5)


func _process(_dt: float) -> void:
	match fase:
		Fase.SALE:
			var u := clampf(t / SALE, 0.0, 1.0)
			_pared.position.y = -(DerriboPiezas.ALTO + 0.3) * pow(1.0 - u, 2.4)
			_pared.rotation = Vector3(0.0, 0.0, 0.012 * sin(t * 90.0))
			_marca.pon("avance", u * 0.36)
		Fase.CRUJE:
			_pared.position = Vector3(0.03 * sin(t * 110.0), 0.0, 0.0)
			_pared.rotation = Vector3(-0.045 * sin(clampf(t / CRUJE, 0.0, 1.0) * PI), 0.0, 0.0)      # se echa un poco atras antes de caer
			_marca.pon("avance", 0.36 + 0.20 * t / CRUJE)
		Fase.CAE:
			var u := clampf(t / CAE, 0.0, 1.0)
			_pared.position = Vector3.ZERO
			_pared.rotation = Vector3(PI * 0.5 * pow(u, 2.3), 0.0, 0.0)
			_marca.pon("avance", 0.56 + 0.44 * u)
		Fase.SE_HUNDE:
			if is_instance_valid(_losas):
				var u := clampf(t / SE_HUNDE, 0.0, 1.0)
				_losas.position.y = -0.95 * u * u


func _exit_tree() -> void:
	Comun.deja_de_mirar(self, quien)
