class_name TecnicaAlmohada
extends Tecnica
## Almohadazo: dos golpes encadenados con un almohadon mas grande que el. El primero barre; el segundo cae desde arriba y deja chafado al que pilla.
## Hacen poco dano, empujan el doble que un punetazo y sueltan plumas.

const ALCANCE := 2.25          ## hasta el borde del enemigo
const CONO := 0.25             ## coseno del angulo que coge
const DANO := 3.0
const BUSCA := 3.6
const SALE := 0.15             ## segundos antes del impacto en que ya choca con otros ataques
const ENCADENA := 0.55
const DURA := 0.85             ## segundos que sigue con el almohadon en la mano
const CHAFA := 0.24            ## los que el rival sigue plano

## toma: animacion. da: segundo del impacto. acaba: segundo en que ya se encadena. de, a: grados que recorre el almohadon
const GOLPES: Array[Dictionary] = [
	{"toma": "tajo1", "desde": 0.0, "ritmo": 1.0, "da": 0.23, "acaba": 0.42, "sale": 0.12, "dura": 0.20, "de": -128.0, "a": 78.0, "cae": false, "empuje": 4.4, "sacude": 0.018},
	{"toma": "mazazo", "desde": 0.12, "ritmo": 1.12, "da": 0.28, "acaba": 0.54, "sale": 0.13, "dura": 0.17, "de": 168.0, "a": -12.0, "cae": true, "empuje": 5.6, "sacude": 0.034},
]

var almohadon: SiestaAlmohadon

var _paso := -1
var _t := 0.0
var _dado := false
var _otro := false
var _pausa := 0.0
var _ficha: Choque.Ataque


func _init() -> void:
	super("almohada", "Almohadazo")


func puede() -> bool:
	return lista   # pulsar durante un golpe encadena el siguiente


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	almohadon = SiestaAlmohadon.pon(j, DURA)
	if activa:
		_otro = true
	else:
		_empieza(j, _paso + 1 if _pausa > 0.0 else 0)


func _empieza(j: Jugador, i: int) -> void:
	if activa:
		ZarzaGesto.deja(j, GOLPES[_paso]["toma"])
	_paso = i % GOLPES.size()
	_t = 0.0
	_dado = false
	_otro = false
	activa = true
	_ficha = Choque.nuevo(j, "almohada", _anula.bind(j), Choque.GOLPE)
	var g := GOLPES[_paso]
	ZarzaGesto.lanza(j, g["toma"], g["desde"], g["ritmo"])
	if is_instance_valid(almohadon):
		almohadon.queda = maxf(almohadon.queda, DURA)
		almohadon.golpea(g)
	j.encara(BUSCA)
	var b := j.blanco(BUSCA)
	var falta := 0.10
	if b != null:
		var d := b.global_position - j.global_position
		d.y = 0.0
		j._encarar = atan2(d.x, d.z)
		falta = clampf(d.length() - 1.35, 0.04, 0.9)
		j.empuje += d.normalized() * sqrt(2.0 * 16.0 * falta)
	else:
		j.empuje += j.global_basis.z * sqrt(2.0 * 16.0 * falta)


## Otro ataque se lo ha llevado: el golpe no llega
func _anula(punto: Vector3, _por: Choque.Ataque, j: Jugador) -> void:
	_dado = true
	SiestaPlumas.suelta(j.get_parent(), punto, j.global_position - punto + Vector3.UP * 0.4)
	Choque.recula(j, punto)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		_pausa = maxf(0.0, _pausa - dt)
		return
	_t += dt
	var j := quien as Jugador
	var g := GOLPES[_paso]
	if not _dado and _t >= float(g["da"]) - SALE:
		_ficha.arco(j.global_position, j.global_basis.z, ALCANCE + 0.1, CONO)
	if not _dado and _t >= g["da"]:
		_dado = true
		if _ficha.ahora():
			_ficha.vivo = false
			_pega(j, g)
	if _t >= g["acaba"]:
		if _otro:
			_empieza(j, _paso + 1)
		else:
			activa = false
			_pausa = ENCADENA
			ZarzaGesto.deja(j, g["toma"])


func _pega(j: Jugador, g: Dictionary) -> void:
	var arbol := j.get_tree()
	var frente := j.global_basis.z
	var tope := ALCANCE
	var dio := false
	for n in arbol.get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == j.bando or not e.en_pie() or absf(e.global_position.y - j.global_position.y) > 1.7:
			continue
		var d := e.global_position - j.global_position
		d.y = 0.0
		if d.length() > ALCANCE + e.radio or (d.length() > 0.3 and d.normalized().dot(frente) < CONO):
			continue
		if Barrera.detiene(arbol, j.pecho(), e.pecho(), 0.0, j, 1.0, _ficha) != null:
			tope = minf(tope, d.length())
			continue
		d = d.normalized() if d.length() > 0.05 else frente
		dio = true
		# el que barre los manda de lado; el que cae, hacia atras y planos
		e.recibe(DANO, d if g["cae"] else d + j.global_basis.x * 0.5, g["empuje"])
		if g["cae"] and not e.preso and e.en_pie():
			e.chafa(Vector3(1.42, 0.34, 1.42), CHAFA)
			Efectos.aro(j.get_parent(), e.global_position + Vector3.UP * 0.02, 1.4, SiestaMalla.LAVANDA, 0.4, 0.24)
			Efectos.humo(j.get_parent(), e.global_position + Vector3.UP * 0.25, SiestaMalla.CREMA, 6, 0.22, 3.4, 0.45, 0.4)
		SiestaPlumas.suelta(j.get_parent(), e.pecho() - d * e.radio + Vector3.UP * (0.5 if g["cae"] else 0.1), -d + Vector3.UP * 0.6)
	if not dio and Barrera.detiene(arbol, j.pecho(), j.pecho() + frente * tope, 0.12, j, 1.0, _ficha) != null:
		dio = true
		SiestaPlumas.suelta(j.get_parent(), j.pecho() + frente * 1.1, -frente + Vector3.UP * 0.5)
	if dio and is_instance_valid(almohadon):
		almohadon.da()
	j.camara.sacude(float(g["sacude"]) if dio else 0.006, 0.22)


func paso() -> float:
	return 0.35


func deja() -> void:
	if is_instance_valid(almohadon):
		almohadon.guarda()


func muestra(padre: Node3D) -> void:
	padre.add_child(SiestaMalla.nodo(SiestaPiezas.almohada()))
	var g := SiestaMalla.grupo(SiestaPiezas.pluma(), 1)
	g.multimesh.set_instance_transform(0, Transform3D())
	padre.add_child(g)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# almohadon ladeado con dos rayas y una pluma que se le escapa
	var gira := Transform2D(-0.42, c + Vector2(-r * 0.12, r * 0.14))
	var p := PackedVector2Array()
	for q in SiestaMalla.cojin(r * 0.98, r * 0.70, r * 0.15, 6):
		p.append(gira * q)
	l.draw_colored_polygon(p, col)
	for x: float in [-0.30, 0.0, 0.30]:
		l.draw_line(gira * Vector2(x * r, -r * 0.50), gira * Vector2(x * r, r * 0.50), Color(0.10, 0.10, 0.24, col.a * 0.55), r * 0.10, true)
	var f := Transform2D(-0.9, c + Vector2(r * 0.78, -r * 0.78))
	var pluma := PackedVector2Array()
	for q: Vector2 in SiestaMalla.curva([Vector2(-0.42, 0.0), Vector2(-0.12, 0.17), Vector2(0.28, 0.15), Vector2(0.46, 0.0), Vector2(0.24, -0.14), Vector2(-0.10, -0.14)], 3):
		pluma.append(f * (q * r))
	l.draw_colored_polygon(pluma, col)
	return true
