class_name DerriboBola
extends Node3D
## La bola de derribo: cuelga de la pluma de una grua que baja del cielo, entra por un lado por encima de quien la llama, barre al rival y vuelve con la mitad de
## fuerza. Contra algo que aguante, rebota.

enum Fase { BAJA, IDA, VUELTA, SUBE }

const RADIO := 1.1
const CADENA := 7.0
const ABRE := 1.02             ## radianes a cada lado
const LADEA := 0.42            ## lo que se cruza su camino con la mirada: si no, vendria por encima de su cabeza
const BAJA := 0.20
const IDA := 0.72
const VUELTA := 0.84
const SUBE := 0.34
const HIERE := 0.62            ## solo da cuando va por la parte baja del arco (radianes)
const DANO := 20.0
const DE_VUELTA := 0.5
const EMPUJE := 13.6           ## seis metros
const ESLABONES := 15

var quien: Jugador
var va := Vector3.FORWARD
var fase := Fase.BAJA
var t := 0.0
var ficha: Choque.Ataque
var dados := {}
var multiplica := 1.0
var _p := Vector3.ZERO
var _bajo := false
var _bola: MeshInstance3D
var _pluma: MeshInstance3D
var _cadena: MultiMeshInstance3D
var _sombra: ComunSuelo


static func cuelga(j: Jugador, donde: Vector3, hacia: Vector3) -> DerriboBola:
	var b := DerriboBola.new()
	b.quien = j
	b.va = hacia.rotated(Vector3.UP, LADEA)
	b.position = Vector3(donde.x, 0.0, donde.z)
	b.rotation.y = atan2(b.va.x, b.va.z)
	b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	b.multiplica = DerriboCascote.factor(j)
	b.ficha = Choque.nuevo(j, "demoledora", b._anula)
	j.get_parent().add_child(b)
	return b


func _ready() -> void:
	_bola = ComunMalla.pieza(DerriboPiezas.bola(), 0.0068)
	_bola.scale = Vector3.ONE * RADIO
	_pluma = ComunMalla.pieza(DerriboPiezas.pluma(), 0.0062)
	_cadena = ComunMalla.banco(DerriboPiezas.eslabon(), ESLABONES, 0.0050)
	_sombra = ComunSuelo.sombra(RADIO * 1.1)
	for n: Node in [_sombra, _cadena, _pluma, _bola]:
		add_child(n)
	_p = _donde(-ABRE)
	_pinta()


## Donde esta la bola con ese angulo de la cadena
func _donde(a: float) -> Vector3:
	return position + va * sin(a) * CADENA + Vector3.UP * (RADIO + 0.12 + CADENA * (1.0 - cos(a)))


func _angulo() -> float:
	match fase:
		Fase.BAJA:
			return -ABRE
		Fase.IDA:
			return -ABRE * cos(PI * clampf(t / IDA, 0.0, 1.0))
		Fase.VUELTA:
			return ABRE * cos(PI * clampf(t / VUELTA, 0.0, 1.0))
	return -ABRE


func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	ficha.vivo = false
	if is_inside_tree():
		Efectos.chispas(get_parent(), _p, Vector3.UP, DerriboPiezas.ACERO, 16)
	_se_va()


func _se_va() -> void:
	if fase != Fase.SUBE:
		fase = Fase.SUBE
		t = 0.0
		if ficha != null:
			ficha.vivo = false


func _physics_process(dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	t += dt
	match fase:
		Fase.BAJA:
			if t >= BAJA:
				fase = Fase.IDA
				t = 0.0
		Fase.IDA, Fase.VUELTA:
			_barre()
			if fase == Fase.IDA and t >= IDA:
				fase = Fase.VUELTA
				t = 0.0
				dados.clear()
				_bajo = false
			elif fase == Fase.VUELTA and t >= VUELTA:
				_se_va()
		Fase.SUBE:
			if t >= SUBE:
				queue_free()


func _barre() -> void:
	var a := _p
	var angulo := _angulo()
	var b := _donde(angulo)
	_p = b
	if absf(angulo) > HIERE or not ficha.vivo:
		return
	var hacia := va if fase == Fase.IDA else -va
	var q := Barrera.detiene(get_tree(), a, b + hacia * RADIO * 0.8, RADIO * 0.4, quien, 2.0, ficha)
	if q != null:
		_p = a
		Efectos.humo(get_parent(), a + hacia * RADIO, Comun.POLVO, 9, 0.30, 4.0, 0.6, 0.5)
		Comun.sacude(quien, a, 0.07, 0.3)
		if fase == Fase.IDA:      # media vuelta desde donde esta
			t = VUELTA * (1.0 - clampf(t / IDA, 0.0, 1.0))
			fase = Fase.VUELTA
			dados.clear()
			_bajo = true
		else:
			_se_va()
		return
	ficha.tramo(a, b, RADIO)
	if not _bajo and (angulo >= 0.0) == (fase == Fase.IDA):      # por lo mas bajo del arco: lo que haya construido ahi lo nota, haya alguien o no
		_bajo = true
		if not ficha.ahora():
			return
		Efectos.humo(get_parent(), Vector3(b.x, 0.15, b.z), Comun.POLVO, 8, 0.26, 4.4, 0.6, 0.4)
	for e in Comun.rivales(quien):
		if dados.has(e) or b.y - RADIO > e.global_position.y + e.alto or e.global_position.y > b.y + RADIO or Comun.lejos(e, a, b) > RADIO + e.radio:
			continue
		if not ficha.ahora():
			return
		dados[e] = true
		e.recibe(roundf(DANO * multiplica * (1.0 if fase == Fase.IDA else DE_VUELTA)), hacia, EMPUJE)
		e.eleva(3.6)
		Efectos.aro(get_parent(), Vector3(b.x, 0.03, b.z), 2.4, DerriboPiezas.AMARILLO, 0.30, 0.24)
		Comun.sacude(quien, b, 0.075, 0.3)


func _process(_dt: float) -> void:
	_pinta()


func _pinta() -> void:
	# la pluma baja del cielo con la bola ya echada atras, y al acabar se la lleva
	var arriba := 0.0
	if fase == Fase.BAJA:
		arriba = 9.0 * pow(1.0 - clampf(t / BAJA, 0.0, 1.0), 2.0)
	elif fase == Fase.SUBE:
		arriba = 14.0 * pow(clampf(t / SUBE, 0.0, 1.0), 2.0)
	var polea := position + Vector3.UP * (RADIO + 0.12 + CADENA + arriba)
	var p := _p + Vector3.UP * arriba
	_pluma.global_position = polea
	var cuelga_ := (p - polea).normalized()
	var x := va.cross(Vector3.UP).normalized()
	var b := Basis(x, -cuelga_, x.cross(-cuelga_)).orthonormalized()
	_bola.global_transform = Transform3D(b * Basis.from_scale(Vector3.ONE * RADIO), p)
	var largo := polea.distance_to(p) - RADIO
	for i in ESLABONES:
		var u := (i + 0.5) / ESLABONES
		var g := b * Basis(Vector3.UP, PI * 0.5 * (i % 2))
		_cadena.multimesh.set_instance_transform(i, Transform3D(g.scaled_local(Vector3(1.0, largo / ESLABONES / 0.42, 1.0)), polea + cuelga_ * largo * u))
	_sombra.global_position = Vector3(p.x, 0.022, p.z)
	var s := RADIO * 2.2 * clampf(1.5 - p.y * 0.14, 0.4, 1.1)
	_sombra.scale = Vector3(s, 1.0, s)
	_sombra.visible = arriba < 6.0
