class_name HilvanAlfiletero
extends Node3D
## El alfiletero gigante: cae del cielo colgado de su hilo, se aplasta contra el suelo y, un momento despues, dispara sus alfileres a ras de
## suelo en todas direcciones. Cada alfiler choca y se para por su cuenta. Se borra solo.

enum Fase { CAE, ESPERA, DISPARADO }

const ALTO := 7.5              ## metros desde los que cae
const TARDA := 0.42            ## segundos que tarda en caer
const ESPERA := 0.4            ## del golpe contra el suelo a los alfileres
const ALFILERES := 16
const DANO := 5.0
const MAXIMO := 3              ## alfileres que recibe cada rival, como mucho
const RAPIDEZ := 19.0
const ALCANCE := 6.5           ## metros, desde el centro
const GRUESO := 0.26           ## con el que toca un alfiler
const VUELO := 0.45            ## altura a la que van
const TALLA := 1.25            ## con 1,6 m, a siete metros se quedaba en nada
const RADIO := 0.80 * TALLA    ## del alfiletero
const APARTA := 1.05           ## a los que pilla debajo los echa hasta aqui: es un cojin, no hace dano
const EMPUJE := 1.6
const SOBRA := 0.75            ## segundos que tarda en deshincharse
const CLAVADO := 0.9           ## lo que sigue a la vista un alfiler que ha dado en el suelo o en alguien
const MEDIO := 0.52 * TALLA    ## altura del centro, posado

var quien: Luchador
var fase := Fase.CAE
var ficha: Choque.Ataque       ## la del alfiletero mientras cae
var alfileres: Array[Dictionary] = []

var _t := 0.0
var _centro := Vector3.ZERO    ## en el suelo
var _dados := {}               ## rival -> alfileres que lleva
var _bola: MeshInstance3D
var _pinchos: MultiMeshInstance3D
var _hilo: HilvanHilo
var _sombra: HilvanSuelo
var _y := ALTO
var _aplasta := 0.0
var _roto := false


static func lanza(j: Luchador, donde: Vector3) -> HilvanAlfiletero:
	var a := HilvanAlfiletero.new()
	a.quien = j
	a._centro = Vector3(donde.x, donde.y, donde.z)
	a.position = a._centro
	j.get_parent().add_child(a)
	return a


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_bola = HilvanPiezas.pieza(HilvanPiezas.acerico(), 0.0052)
	_pinchos = HilvanPiezas.copias(HilvanPiezas.alfiler(), ALFILERES + 9, 0.0045)
	_hilo = HilvanHilo.nuevo(self, 0.05)
	_sombra = HilvanSuelo.redondel(1.25, true, 0.30)
	_sombra.position.y = 0.018
	for n: Node3D in [_bola, _pinchos, _sombra]:
		add_child(n)
	if quien != null:
		ficha = Choque.nuevo(quien, "acerico", _anula)
	_pinta(0.0)


## Lo revienta otro ataque en el aire: ni cae ni dispara
func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	if fase != Fase.CAE:
		return
	_roto = true
	fase = Fase.DISPARADO
	_t = 0.0
	Efectos.humo(get_parent(), _bola.global_position, HilvanPiezas.LANA, 10, 0.34, 3.0, 0.7)
	Efectos.chispas(get_parent(), _bola.global_position, Vector3.UP, HilvanPiezas.VAQUERO, 14)


func _physics_process(dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	_t += dt
	match fase:
		Fase.CAE:
			var antes := _y
			var u := clampf(_t / TARDA, 0.0, 1.0)
			_y = ALTO * (1.0 - u * u)
			if not Choque.activo or ficha.vivo:
				# de alto a bajo: choca con lo que haya donde va cayendo
				ficha.tramo(_centro + Vector3.UP * (antes + MEDIO), _centro + Vector3.UP * (_y + MEDIO), RADIO)
				ficha.bajo = _centro.y + _y
				ficha.alto = _centro.y + antes + 1.0
			if u >= 1.0:
				_posa()
		Fase.ESPERA:
			if _t >= ESPERA:
				_dispara()
		Fase.DISPARADO:
			_vuelan(dt)
			if _t > SOBRA and alfileres.all(func(a: Dictionary) -> bool: return a["fin"] >= CLAVADO):
				queue_free()


func _posa() -> void:
	if not ficha.ahora():
		return
	ficha.vivo = false
	fase = Fase.ESPERA
	_t = 0.0
	_y = 0.0
	var mundo: Node3D = get_parent()
	Efectos.aro(mundo, _centro + Vector3.UP * 0.02, 1.9, HilvanPiezas.VAQUERO, 0.4, 0.22)
	Efectos.humo(mundo, _centro + Vector3.UP * 0.15, HilvanPiezas.LANA, 8, 0.24, 3.4, 0.55)
	_sacude(0.045, 0.3)
	# a los que pilla debajo los aparta sin hacerles dano
	for e in HilvanPiezas.rivales(quien, _centro, RADIO + 0.2):
		if e.preso or e.aplomo <= 0.0 or Barrera.detiene(get_tree(), _centro + Vector3.UP * 2.6, e.pecho(), 0.0, quien) != null:
			continue
		var d := e.global_position - _centro
		d.y = 0.0
		var va := HilvanPiezas.llano(d, HilvanPiezas.llano(e.global_position - quien.global_position))
		e.empuje = va * sqrt(2.0 * 16.0 * maxf(0.1, APARTA - d.length()))
		e.aturde(0.25)


func _sacude(fuerza: float, dura: float) -> void:
	if quien is Jugador:
		(quien as Jugador).camara.sacude(fuerza, dura)


func _dispara() -> void:
	fase = Fase.DISPARADO
	_t = 0.0
	var mundo: Node3D = get_parent()
	for i in ALFILERES:
		var g := TAU * (i + 0.5) / ALFILERES
		var d := Vector3(cos(g), 0.0, sin(g))
		var p := _centro + d * 0.45 + Vector3.UP * VUELO
		var a := {"p": p, "antes": p, "d": d, "fin": -1.0, "hecho": 0.45, "color": i % HilvanPiezas.CABEZAS.size(), "ficha": null, "en": null, "suyo": Vector3.ZERO}
		a["ficha"] = Choque.nuevo(quien, "acerico", _pierde.bind(i))
		alfileres.append(a)
	Efectos.aro(mundo, _centro + Vector3.UP * 0.02, ALCANCE * 0.6, HilvanPiezas.ROJO, 0.35, 0.10)
	_sacude(0.05, 0.28)


## Uno de los alfileres ha perdido contra otro ataque
func _pierde(punto: Vector3, _por: Choque.Ataque, i: int) -> void:
	var a := alfileres[i]
	if a["fin"] < 0.0:
		a["p"] = punto
		a["d"] = (a["d"] as Vector3 + Vector3.UP * 0.8).normalized()
		a["fin"] = 0.0


func _vuelan(dt: float) -> void:
	for a in alfileres:
		a["antes"] = a["p"]
		if a["fin"] >= 0.0:
			a["fin"] += dt
			continue
		var p: Vector3 = a["p"]
		var d: Vector3 = a["d"]
		var q := p + d * RAPIDEZ * dt
		var f: Choque.Ataque = a["ficha"]
		if Barrera.detiene(get_tree(), p, q, 0.08, quien, 0.5, f) != null or not HilvanPiezas.pared(quien, p, q).is_empty():
			_clava(a, p, null)
			continue
		f.tramo(p, q, GRUESO)
		var e := _toca(p, q)
		if e != null:
			if f.ahora():
				_dados[e] = int(_dados.get(e, 0)) + 1
				e.recibe(DANO, d, EMPUJE)
				Efectos.chispas(get_parent(), q - d * 0.1, -d, HilvanPiezas.CABEZAS[a["color"]], 5)
				_clava(a, q, e)
			continue
		a["p"] = q
		a["hecho"] += RAPIDEZ * dt
		if a["hecho"] >= ALCANCE:
			# sin fuerza: se clava en el suelo, inclinado
			a["d"] = (d + Vector3.DOWN * 0.9).normalized()
			_clava(a, Vector3(q.x, _centro.y + 0.12, q.z), null)


func _toca(p: Vector3, q: Vector3) -> Luchador:
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == quien or e.bando == quien.bando or not e.en_pie() or e.intocable or int(_dados.get(e, 0)) >= MAXIMO:
			continue
		if e.global_position.y > p.y + 0.2:
			continue
		var c := Geometry3D.get_closest_point_to_segment(Vector3(e.global_position.x, p.y, e.global_position.z), p, q)
		if Vector2(c.x - e.global_position.x, c.z - e.global_position.z).length() < e.radio + GRUESO:
			return e
	return null


func _clava(a: Dictionary, donde: Vector3, e: Luchador) -> void:
	a["p"] = donde
	a["antes"] = donde
	a["fin"] = 0.0
	(a["ficha"] as Choque.Ataque).vivo = false
	if e != null:
		a["en"] = e
		a["suyo"] = e.global_transform.affine_inverse() * (donde + (a["d"] as Vector3) * 0.1)


# ---------------------------------------------------------------- lo que se ve

func _process(dt: float) -> void:
	_pinta(dt)


func _pinta(dt: float) -> void:
	var f := Engine.get_physics_interpolation_fraction()
	var y := MEDIO
	var talla := Vector3.ONE
	match fase:
		Fase.CAE:
			var u := clampf((_t + (f - 1.0) * get_physics_process_delta_time()) / TARDA, 0.0, 1.0)
			y = MEDIO + ALTO * (1.0 - u * u)
			talla = Vector3(0.92, 1.12, 0.92)
			_sombra.pon("nace", clampf(u * 1.6, 0.0, 1.0))
		Fase.ESPERA:
			# se aplasta, rebota y coge aire antes de soltarlos
			var s := exp(-_t * 9.0) * cos(_t * 26.0) * 0.42
			var hincha := smoothstep(ESPERA - 0.16, ESPERA, _t) * 0.16
			talla = Vector3(1.0 + s * 0.6 + hincha, 1.0 - s + hincha * 0.5, 1.0 + s * 0.6 + hincha)
			y = MEDIO * talla.y
		Fase.DISPARADO:
			var u := clampf(_t / SOBRA, 0.0, 1.0)
			var s := exp(-_t * 10.0) * 0.30
			talla = Vector3(1.0 + s, 1.0 - s, 1.0 + s) * (1.0 - u * u)
			talla.y *= 1.0 - 0.6 * u
			y = MEDIO * talla.y
			_sombra.pon("borra", u)
	_bola.visible = not _roto
	_bola.position = Vector3(0.0, y, 0.0)
	_bola.scale = (talla * TALLA).max(Vector3.ONE * 0.01)
	_pinta_hilo(y + 0.55 * talla.y * TALLA)
	_pinta_pinchos()


## El hilo del que cuelga: tirante mientras cae; luego se suelta y cae detras
func _pinta_hilo(boton: float) -> void:
	if _roto:
		_hilo.visible = false
		return
	var o := global_position + Vector3.UP * boton
	if fase == Fase.CAE:
		_hilo.tiende(o, o + Vector3.UP * 9.0, 0.0, 0.0)
		_hilo.tension = 0.6
	elif fase == Fase.ESPERA:
		var u := clampf(_t / ESPERA, 0.0, 1.0)
		_hilo.tension = 0.0
		_hilo.tiende(o, o + Vector3(0.9 * u, lerpf(9.0, 0.6, u), 0.5 * u), 0.0, 0.5 * u, _t * 20.0)
	else:
		_hilo.tiende(o, o + Vector3(1.0, 0.1, 0.6), 0.2, 0.15, _t * 8.0, global_position.y)
		_hilo.gasta = clampf(_t / 0.35, 0.0, 1.0)


func _pinta_pinchos() -> void:
	var mm := _pinchos.multimesh
	var n := 0
	var inv := global_transform.affine_inverse()
	if fase != Fase.DISPARADO:
		# clavados alrededor, con la cabeza fuera: los de abajo son los que van a salir
		var saca := smoothstep(ESPERA - 0.18, ESPERA, _t) * 0.10 if fase == Fase.ESPERA else 0.0
		for i in ALFILERES:
			var g := TAU * (i + 0.5) / ALFILERES
			var d := Vector3(cos(g), 0.12, sin(g)).normalized()
			mm.set_instance_transform(n, _bola.transform * Transform3D(HilvanAlfiletero.ejes(-d), d * (0.52 - saca)))
			mm.set_instance_custom_data(n, Color(i % HilvanPiezas.CABEZAS.size(), 0.0, 0.0, 0.0))
			n += 1
	if not _roto:
		for i in 9:   # los de arriba son de adorno
			var g := TAU * i / 9.0 + 0.2
			var alza := 0.62 if i % 2 == 0 else 1.15
			var d := Vector3(cos(g), alza, sin(g)).normalized()
			mm.set_instance_transform(n, _bola.transform * Transform3D(HilvanAlfiletero.ejes(-d), d * Vector3(0.50, 0.36, 0.50)))
			mm.set_instance_custom_data(n, Color((i + 2) % HilvanPiezas.CABEZAS.size(), 0.0, 0.0, 0.0))
			n += 1
	var f := Engine.get_physics_interpolation_fraction()
	for a in alfileres:
		var fin: float = a["fin"]
		if fin >= CLAVADO:
			continue
		var p := (a["antes"] as Vector3).lerp(a["p"], f)
		if a["en"] != null:
			if not is_instance_valid(a["en"]):
				continue
			p = (a["en"] as Luchador).get_global_transform_interpolated() * (a["suyo"] as Vector3)
		var d: Vector3 = a["d"]
		var k := 1.0 - smoothstep(CLAVADO - 0.25, CLAVADO, fin)
		# al clavarse, tiembla
		var b := HilvanAlfiletero.ejes(d)
		if fin >= 0.0:
			b = Basis(b.x, sin(fin * 80.0) * 0.16 * exp(-fin * 9.0)) * b
		mm.set_instance_transform(n, inv * Transform3D(b.scaled(Vector3.ONE * maxf(k, 0.01)), p - d * HilvanPiezas.ALFILER * 0.8 * k))
		mm.set_instance_custom_data(n, Color(a["color"], 0.0, 0.0, 0.0))
		n += 1
	mm.visible_instance_count = n


static func ejes(y: Vector3) -> Basis:
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y))


static func muestra(padre: Node3D) -> void:
	padre.add_child(HilvanPiezas.pieza(HilvanPiezas.acerico(), 0.0052))
	var p := HilvanPiezas.copias(HilvanPiezas.alfiler(), 1, 0.0045)
	p.multimesh.visible_instance_count = 1
	p.multimesh.set_instance_transform(0, Transform3D())
	padre.add_child(p)
