class_name HilvanCostura
extends Node3D
## Un rival cosido: al suelo, con la aguja clavada de estaca, o a otro rival. Durante DURA segundos no puede alejarse del otro cabo mas de
## LARGO metros: al llegar, el hilo se tensa y tira de el. Vive por su cuenta aunque cambie la fruta de quien lo lanzo, y al acabar se descose.
## HilvanCostura.de(rival) dice quien lo tiene cosido, o null.

enum Fase { PASA, SUJETA, DESCOSE }

const GRUPO := "hilvan_costuras"
const DURA := 3.0
const LARGO := 2.5             ## metros: lo que da de si el hilo
const TIRON := 5.6             ## m/s con que lo devuelve al tensarse: un metro
const CADA := 0.42             ## segundos entre dos tirones
const ROMPE := 2.6             ## metros de mas con los que se parte: se lo ha llevado algo mas fuerte, o ha cambiado de sitio de golpe
const RAPIDEZ := 24.0          ## m/s de la aguja del primero al segundo
const DANO := 8.0              ## al segundo, cuando lo atraviesa
const JUNTA := 0.40            ## segundos que tarda en juntar a los dos...
const JUNTOS := 1.5            ## ...hasta esta distancia
const ATONTA := 0.35
const DETRAS := 1.1            ## metros de el a los que se clava la aguja...
const APARTE := 1.05           ## ...y radianes que se desvia a un lado: justo detras la taparia su cuerpo
const CENTRO := 1.6            ## si esta a menos metros del centro de la pantalla se desvia hacia fuera, para que no la tape quien lo cose; si no, hacia dentro
const HUNDE := 0.42            ## lo que entra la aguja en el suelo
const CLAVA := 0.13
const ACABA := 0.55
const LAZO := 0.33             ## radio de las vueltas en la cintura

var quien: Luchador
var a: Luchador
var b: Luchador                ## null: cosido al suelo
var clavo := Vector3.ZERO      ## donde esta clavada la aguja
var fase := Fase.PASA

var _t := 0.0
var _desde := 0.0              ## distancia entre los dos al empezar a juntarlos
var _juntos := false
var _ultimo := 9.0             ## segundos desde el ultimo tiron
var _tensa := 0.0              ## 0..1, lo que se ve
var _punta := Vector3.ZERO     ## la aguja mientras pasa: donde esta...
var _antes := Vector3.ZERO
var _dir := Vector3.BACK       ## ...y hacia donde va
var _esq_a: Skeleton3D
var _esq_b: Skeleton3D
var _c_a := Vector3.ZERO       ## cinturas, donde se han dibujado
var _c_b := Vector3.ZERO
var _hilo: HilvanHilo
var _lazo_a: HilvanHilo
var _lazo_b: HilvanHilo
var _aguja: MeshInstance3D
var _corro: HilvanHilo         ## el limite: puntadas alrededor de la estaca, o de los dos
var _zona: HilvanSuelo
var _nace := 0.0
var _fase_onda := 0.0
var _roto := false


static func de(e: Luchador) -> HilvanCostura:
	if is_instance_valid(e) and e.is_inside_tree():
		for n in e.get_tree().get_nodes_in_group(GRUPO):
			var c := n as HilvanCostura
			if c.fase != Fase.DESCOSE and (c.a == e or (c.b == e and c.fase == Fase.SUJETA)):
				return c
	return null


## Cose a `e`: a `otro` si lo hay, o al suelo. desde: donde esta la aguja; hacia: por donde venia
static func cose(quien_: Luchador, e: Luchador, otro: Luchador, desde: Vector3, hacia: Vector3) -> HilvanCostura:
	for q: Luchador in [e, otro]:
		var vieja := de(q)
		if vieja != null:
			vieja.descose()
	var c := HilvanCostura.new()
	c.quien = quien_
	c.a = e
	c.b = otro
	c._punta = desde
	c._antes = desde
	c._dir = hacia
	quien_.get_parent().add_child(c)
	return c


func _enter_tree() -> void:
	add_to_group(GRUPO)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	process_physics_priority = 20      # despues de los personajes: tiene la ultima palabra sobre donde quedan
	_esq_a = HilvanPiezas.esqueleto(a)
	_c_a = a.global_position + Vector3.UP
	if b != null:
		_esq_b = HilvanPiezas.esqueleto(b)
		_c_b = b.global_position + Vector3.UP
		_lazo_b = HilvanHilo.nuevo(self, 0.042)
	_hilo = HilvanHilo.nuevo(self, 0.052)
	_lazo_a = HilvanHilo.nuevo(self, 0.042)
	_aguja = HilvanPiezas.pieza(HilvanPiezas.aguja(), 0.0040)
	add_child(_aguja)
	if b == null:
		_al_suelo()
	else:
		_pon_corro(LARGO * 0.5 + 0.3, a.global_position)


func _pon_corro(radio: float, donde: Vector3) -> void:
	if _zona != null:
		_zona.queue_free()
	else:
		_corro = HilvanHilo.nuevo(self, 0.040)
	_zona = HilvanSuelo.redondel(radio)
	_zona.position = donde + Vector3.UP * 0.017
	add_child(_zona)


## Elige donde se clava: un poco detras de el, sin meterse en una pared
func _al_suelo() -> void:
	b = null
	fase = Fase.SUJETA
	_t = 0.0
	var d := HilvanPiezas.llano(_dir)
	var o := a.global_position
	var medio := Vector3.UP * 0.5
	var x := _ladeado()
	var giro := APARTE * (1.0 if x > 0.0 else -1.0) * (-1.0 if absf(x) < CENTRO else 1.0)
	clavo = o + d.rotated(Vector3.UP, giro) * DETRAS
	var p := HilvanPiezas.pared(a, o + medio, clavo + medio)
	if not p.is_empty():      # por ese lado hay una pared: por el otro
		clavo = o + d.rotated(Vector3.UP, -giro) * DETRAS
		p = HilvanPiezas.pared(a, o + medio, clavo + medio)
	if not p.is_empty():
		clavo = o
	var s := HilvanPiezas.pared(a, clavo + Vector3.UP * 0.8, clavo + Vector3.DOWN * 4.0)
	clavo.y = (s["position"] as Vector3).y if not s.is_empty() else 0.0
	_pon_corro(LARGO, clavo)


## Metros a la derecha del centro de la pantalla de quien lo ha cosido
func _ladeado() -> float:
	var g := (quien as Jugador).camara.guinada if quien is Jugador else quien.rotation.y + PI
	return (a.global_position - quien.global_position).dot(Vector3(cos(g), 0.0, -sin(g)))


## Lo suelta. roto: de golpe, con el hilo partido en trozos
func descose(roto := false) -> void:
	if fase == Fase.DESCOSE:
		return
	fase = Fase.DESCOSE
	_t = 0.0
	_roto = roto
	if roto:
		var fin := _c_b if b != null else _ojo()
		HilvanPuntadas.de(get_parent()).hilera(_c_a, fin, clampi(roundi(_c_a.distance_to(fin) / 0.45), 2, 9), 0.0, 0.12)
		Efectos.chispas(get_parent(), _c_a.lerp(fin, 0.5), Vector3.UP, HilvanPiezas.ROJO, 12)


# ---------------------------------------------------------------- sujetar

func _physics_process(dt: float) -> void:
	_t += dt
	_ultimo += dt
	if fase == Fase.DESCOSE:
		if _t >= ACABA:
			queue_free()
		return
	if not HilvanPiezas.vale(a):
		descose()
	elif fase == Fase.PASA:
		_pasa(dt)
	elif b != null and not HilvanPiezas.vale(b):
		descose()
	elif not is_instance_valid(b) and _lazo_b != null and _juntos:   # el otro ha desaparecido
		descose()
	elif _t >= DURA:
		descose()
	elif b != null:
		_sujeta_entre_si()
	else:
		_sujeta_al_suelo()


## Del primero al segundo. Si el otro se escapa por el camino, se queda cosido al suelo
func _pasa(dt: float) -> void:
	_antes = _punta
	if not HilvanPiezas.vale(b) or b.intocable or _t > 0.6 or not hay_paso(quien, a, b):
		_dir = HilvanPiezas.llano(b.global_position - a.global_position) if is_instance_valid(b) else _dir
		_al_suelo()
		return
	var meta := b.global_position + Vector3.UP
	_dir = (meta - _punta).normalized() if meta.distance_to(_punta) > 0.05 else _dir
	_punta = _punta.move_toward(meta, RAPIDEZ * dt)
	if _punta.distance_to(meta) > b.radio:
		return
	fase = Fase.SUJETA
	_t = 0.0
	_desde = _entre(a, b).length()
	var va := HilvanPiezas.llano(_dir)
	Efectos.chispas(get_parent(), meta, va, HilvanPiezas.ROJO, 12)
	b.recibe(DANO, va, 0.0)


static func _entre(p: Luchador, q: Luchador) -> Vector3:
	var d := q.global_position - p.global_position
	d.y = 0.0
	return d


## Sin barreras de otros ni paredes entre los dos
static func hay_paso(de_quien: Luchador, p: Luchador, q: Luchador) -> bool:
	var u := p.pecho()
	var v := q.pecho()
	for n in p.get_tree().get_nodes_in_group(Barrera.GRUPO):
		var w := n as Barrera
		if w.duenno != de_quien and w.bloquea() and not w.corta(u, v, 0.1).is_empty():
			return false
	return HilvanPiezas.pared(p, u, v).is_empty()


## Si se le puede mover: ni bajo tierra, ni en manos de otra habilidad
static func _movible(e: Luchador) -> bool:
	return not e.intocable and not e.preso and e.aplomo > 0.0


func _sujeta_al_suelo() -> void:
	var d := a.global_position - clavo
	d.y = 0.0
	var lejos := d.length()
	_tensa_a(smoothstep(LARGO * 0.72, LARGO, lejos))
	if lejos <= LARGO:
		return
	if lejos > LARGO + ROMPE:
		descose(true)
	elif _movible(a):
		var n := d / lejos
		_lleva(a, a.global_position - n * (lejos - LARGO))
		_da_tiron(a, -n)


func _sujeta_entre_si() -> void:
	var d := _entre(a, b)
	var lejos := d.length()
	var tope := LARGO
	if not _juntos:
		tope = lerpf(_desde, minf(_desde, JUNTOS), smoothstep(0.0, 1.0, _t / JUNTA))
		if _t >= JUNTA:
			_juntos = true
			for e: Luchador in [a, b]:
				if _movible(e):
					e.aturde(ATONTA)
			Efectos.chispas(get_parent(), _c_a.lerp(_c_b, 0.5), Vector3.UP, HilvanPiezas.ROJO, 10)
			_sacude(0.03)
	_tensa_a(1.0 if not _juntos else smoothstep(LARGO * 0.72, LARGO, lejos))
	if lejos <= tope or lejos < 0.05:
		return
	if lejos > tope + ROMPE + 1.0:
		descose(true)
		return
	var n := d / lejos
	var pa := 1.0 if _movible(a) else 0.0
	var pb := 1.0 if _movible(b) else 0.0
	if pa + pb <= 0.0:
		return
	var sobra := (lejos - tope) / (pa + pb)
	if pa > 0.0:
		_lleva(a, a.global_position + n * sobra)
	if pb > 0.0:
		_lleva(b, b.global_position - n * sobra)
	if _juntos:
		_da_tiron(a, n)
		_da_tiron(b, -n, true)


func _tensa_a(v: float) -> void:
	_tensa = maxf(v, move_toward(_tensa, v, 0.06))


## Un paso corto hacia el otro cabo: ni se mete en una pared ni en la barrera de otro
func _lleva(e: Luchador, meta: Vector3) -> void:
	var medio := Vector3.UP * 0.6
	var va := meta - e.global_position
	var p := HilvanPiezas.pared(e, e.global_position + medio, meta + medio + va.normalized() * 0.45)
	if not p.is_empty():
		var hasta := (p["position"] as Vector3) - medio - va.normalized() * 0.5
		if (hasta - e.global_position).dot(va) <= 0.0:
			return
		meta = Vector3(hasta.x, meta.y, hasta.z)
	for n in get_tree().get_nodes_in_group(Barrera.GRUPO):
		var q := n as Barrera
		if q.duenno != e and q.bloquea() and not q.expulsa(meta, e.radio).is_equal_approx(meta):
			return
	e.global_position = meta


## El hilo da de si y lo devuelve: se nota y se ve
func _da_tiron(e: Luchador, hacia: Vector3, a_la_vez := false) -> void:
	if _ultimo < CADA and not (a_la_vez and _ultimo == 0.0):
		return
	e.empuje = hacia * TIRON * minf(1.0, e.aplomo)
	if not a_la_vez:
		_ultimo = 0.0
		Efectos.chispas(get_parent(), _c_a, hacia, HilvanPiezas.ROJO, 5)
		_sacude(0.012)


## La camara del que lo ha cosido, y la del jugador si el cosido es el
func _sacude(cuanto: float) -> void:
	for e: Variant in [quien, a, b]:
		if is_instance_valid(e) and e is Jugador:
			(e as Jugador).camara.sacude(cuanto, 0.18)


# ---------------------------------------------------------------- lo que se ve

func _ojo() -> Vector3:
	return _aguja.global_transform * Vector3(0.0, HilvanPiezas.OJO, 0.0)


func _a_dos() -> bool:
	return _lazo_b != null and _zona != null and _zona.radio < LARGO


func _process(dt: float) -> void:
	_fase_onda += dt * 14.0
	_nace = minf(1.0, _nace + dt / 0.22)
	var acaba := clampf(_t / ACABA, 0.0, 1.0) if fase == Fase.DESCOSE else 0.0
	if is_instance_valid(a) and a.is_inside_tree():
		_c_a = HilvanPiezas.hueso(_esq_a, "spine_01", a.global_position + Vector3.UP)
	if is_instance_valid(b) and b.is_inside_tree():
		_c_b = HilvanPiezas.hueso(_esq_b, "spine_01", b.global_position + Vector3.UP)
	_pinta_aguja(dt, acaba)
	var fin := _ojo()
	if _a_dos() and fase != Fase.PASA:
		fin = _c_b
	_pinta_hilo(fin, acaba)
	_ata(_lazo_a, _c_a, 0.4, acaba)
	_lazo_a.tramo(0.0, _nace)
	if _lazo_b != null:
		if _a_dos() and fase != Fase.PASA:
			_ata(_lazo_b, _c_b, 2.0, acaba)
		else:
			_lazo_b.visible = false
	_pinta_corro(fin, acaba)


## Las vueltas de la cintura: se aprietan al tensarse y, al descoserse, se abren y caen
func _ata(lazo: HilvanHilo, centro: Vector3, giro: float, acaba: float) -> void:
	lazo.enrolla(centro + Vector3.DOWN * acaba * 0.8, LAZO * (1.0 - 0.10 * _tensa + 0.7 * acaba), 2.4, 0.24, giro)
	lazo.tension = _tensa * (1.0 - acaba)
	lazo.gasta = acaba


func _pinta_aguja(dt: float, acaba: float) -> void:
	if fase == Fase.PASA:
		_pon_aguja(_antes.lerp(_punta, Engine.get_physics_interpolation_fraction()), _dir, 1.0)
	elif _a_dos():
		# ya ha cosido al segundo: sigue de largo, hacia arriba, y desaparece
		var u := clampf(_t / 0.35, 0.0, 1.0) if fase == Fase.SUJETA else 1.0
		_dir = (_dir + Vector3.UP * dt * 7.0).normalized()
		_punta += _dir * dt * 11.0
		_pon_aguja(_punta, _dir, 1.0 - u * u)
		_aguja.visible = u < 1.0
	else:
		var u := smoothstep(0.0, 1.0, _t / CLAVA) if fase == Fase.SUJETA else 1.0
		# de estaca: inclinada hacia fuera, y cede hacia el que tira
		var hacia := HilvanPiezas.llano(_c_a - clavo)
		var recta := (Vector3.DOWN + hacia * (0.30 - 0.34 * _tensa)).normalized()
		var eje := _dir.lerp(recta, u).normalized() if u < 1.0 else recta
		if _ultimo < 0.3:
			eje = (eje - hacia * sin(_ultimo * 60.0) * 0.10 * exp(-_ultimo * 11.0)).normalized()
		_pon_aguja(_punta.lerp(clavo + recta * HUNDE, u) + Vector3.UP * acaba * 0.9, eje, 1.0 - acaba * acaba)


## Con la punta en `p`, mirando hacia `eje`
func _pon_aguja(p: Vector3, eje: Vector3, talla: float) -> void:
	var x := eje.cross(Vector3.FORWARD if absf(eje.z) < 0.9 else Vector3.RIGHT).normalized()
	talla = maxf(talla, 0.01)
	_aguja.global_transform = Transform3D(Basis(x, eje, x.cross(eje)).scaled(Vector3.ONE * talla), p - eje * HilvanPiezas.PUNTA * talla)


func _pinta_hilo(fin: Vector3, acaba: float) -> void:
	var d := _c_a.distance_to(fin)
	var eje := (fin - _c_a) / maxf(d, 0.01)
	var ini := _c_a + eje * minf(LAZO, d * 0.3)
	var meta := fin - (eje * minf(LAZO, d * 0.3) if _a_dos() and fase != Fase.PASA else Vector3.ZERO)
	# lo que le sobra al hilo cuelga; al tensarse queda recto y vibra
	var sobra := maxf(0.0, LARGO + 0.15 - d)
	var comba := sqrt(0.375 * (LARGO + 0.15) * sobra) * (1.0 - _tensa)
	if fase == Fase.PASA:
		comba = 0.0
	var vibra := sin(_ultimo * 110.0) * 0.03 * exp(-_ultimo * 8.0)
	_hilo.tiende(ini, meta, comba + acaba * 0.8, vibra + 0.05 * (1.0 - _tensa) + acaba * 0.12, _fase_onda * 0.4, a.global_position.y if is_instance_valid(a) else 0.0)
	_hilo.tension = _tensa * (1.0 - acaba)
	_hilo.gasta = acaba
	_hilo.visible = not _roto


func _pinta_corro(fin: Vector3, acaba: float) -> void:
	if _a_dos():
		var m := _c_a.lerp(fin, 0.5)
		_zona.global_position = Vector3(m.x, 0.017, m.z)
	_zona.visible = fase != Fase.PASA
	var nace := clampf(_t / 0.30, 0.0, 1.0) if fase == Fase.SUJETA else 1.0
	_zona.pon("nace", nace)
	_zona.pon("borra", acaba)
	_zona.pon("tira", _tensa * (1.0 - acaba))
	var d := _c_a - _zona.global_position
	_zona.pon("hacia", Vector2(d.x, d.z).normalized())
	_corro.rodea(_zona.global_position + Vector3.UP * 0.01, _zona.radio, nace, _zona.global_position + HilvanPiezas.llano(d) * _zona.radio)
	_corro.visible = _zona.visible
	_corro.tension = _tensa * (1.0 - acaba)
	_corro.gasta = acaba
