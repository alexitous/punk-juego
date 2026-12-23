class_name AbismoTentaculos
extends Node3D
## Un charco negro de cinco metros del que salen cinco tentaculos que azotan el suelo durante tres segundos. Cada uno busca al rival que tenga a mano;
## si no hay nadie, golpea hacia fuera para que no se pueda pasar. Cada latigazo choca por su cuenta: el que pierde se hunde y los demas siguen.

const RADIO := 2.5             ## del charco
const CUANTOS := 5
const CORRO := 1.45            ## metros del centro a cada tentaculo
const LARGO := 4.1             ## metros que alcanza tumbado
const GRUESO := 0.45
const ABRE := 0.34             ## segundos en abrirse el charco
const SALE := 0.34             ## y en salir los tentaculos
const PRIMERO := 0.62          ## cuando empieza a coger impulso el primero
const DESFASE := 0.17
const DURA := 3.0              ## segundos azotando
const IMPULSO := 0.30          ## se echa atras...
const CAE := 0.12              ## ...cae...
const QUEDA := 0.18            ## ...se queda en el suelo...
const SUBE := 0.34             ## ...y vuelve arriba
const HUNDE := 0.55
const DANO := 12.0
const POR_RIVAL := 3
const EMPUJE := 3.4
const AVISA := 0.15            ## desde cuanto antes del golpe choca con otros ataques
const ALEJA := 1.3             ## metros que se aparta la camara de quien los lanza: miden mas de cuatro
const ALTO := 1.3              ## pies por encima de esto: el latigazo pasa por debajo

enum { ESPERA, COGE, GOLPEA, TUMBADO, LEVANTA, HUNDIDO }

var quien: Luchador
var golpes := {}               ## rival -> los que lleva
var latigazos := 0
var _mirando := false

var _t := 0.0
var _brazos: Array[Dictionary] = []
var _banco: MultiMeshInstance3D
var _suelo: AbismoSuelo


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_suelo = AbismoSuelo.crea(RADIO, RADIO * 2.6)
	add_child(_suelo)
	_banco = AbismoMalla.banco(AbismoMalla.tentaculo(), AbismoMalla.TENTACULO, CUANTOS, 0.012)
	add_child(_banco)
	# el primero en golpear, el que tiene mas cerca a quien lo lanza: los de detras no se tapan entre ellos
	var giro := randf() * TAU
	for i in CUANTOS:
		var a := giro + TAU * i / CUANTOS
		_brazos.append({"base": Vector3(sin(a), 0.0, cos(a)) * CORRO, "mira": a, "quiere": a, "fase": randf(), "que": ESPERA, "t": 0.0, "sale": 0.0,
			"cuando": PRIMERO + DESFASE * ((i * 2) % CUANTOS), "ficha": null, "roto": false})
	_pinta()


func _physics_process(dt: float) -> void:
	_t += dt
	if not is_instance_valid(quien) or _t > PRIMERO + DURA + HUNDE + 0.35:
		queue_free()
		return
	if _t < 0.05:
		_sacude(0.02, 0.4)
	var acaba := _t > PRIMERO + DURA
	if not acaba:
		_mirando = true
		AbismoMira.pon(self, AbismoMira.de(quien), ALEJA)
	else:
		_deja_mirar()
	var quedan := 0
	for b in _brazos:
		b["t"] += dt
		var t: float = b["t"]
		match b["que"]:
			ESPERA:
				if acaba:
					_pasa(b, HUNDIDO)
				elif _t >= b["cuando"]:
					_pasa(b, COGE)
					_apunta(b)
			COGE:
				b["mira"] = lerp_angle(b["mira"], b["quiere"], 1.0 - exp(-14.0 * dt))
				if t > IMPULSO + CAE - AVISA:
					_anuncia(b)
				if t >= IMPULSO:
					_pasa(b, GOLPEA)
			GOLPEA:
				_anuncia(b)
				if t >= CAE:
					_pasa(b, TUMBADO)
					_azota(b)
			TUMBADO:
				if t >= QUEDA:
					_pasa(b, LEVANTA)
			LEVANTA:
				if t >= SUBE:
					b["cuando"] = _t + randf_range(0.02, 0.12)
					_pasa(b, ESPERA)
		if b["que"] != HUNDIDO:
			quedan += 1
	if quedan == 0 and _t < PRIMERO + DURA:   # los han cortado todos
		_t = PRIMERO + DURA


func _pasa(b: Dictionary, a: int) -> void:
	b["que"] = a
	b["t"] = 0.0
	if a == COGE:
		b["ficha"] = Choque.nuevo(quien, "tentaculos", func(_p: Vector3, _x: Choque.Ataque) -> void: _pierde(b))
	elif a == HUNDIDO and b["ficha"] != null:
		b["ficha"].vivo = false


## Hacia el rival que alcance, mejor si lleva menos golpes; sin nadie, hacia fuera
func _apunta(b: Dictionary) -> void:
	var base: Vector3 = global_position + b["base"]
	var fuera := atan2(b["base"].x, b["base"].z)
	var mejor := INF
	b["quiere"] = fuera + randf_range(-0.7, 0.7)
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == quien.bando or not e.en_pie() or e.intocable or e.oculto:
			continue
		var d := e.global_position + e.velocity * Vector3(0.22, 0.0, 0.22) - base
		var lejos := Vector2(d.x, d.z).length()
		var nota: float = lejos + 1.6 * float(golpes.get(e, 0)) + (100.0 if golpes.get(e, 0) >= POR_RIVAL else 0.0)
		if lejos < LARGO + 0.5 and nota < mejor:
			mejor = nota
			b["quiere"] = atan2(d.x, d.z) if lejos > 0.25 else fuera


func _punta(b: Dictionary) -> Vector3:
	return global_position + b["base"] + Vector3(sin(b["mira"]), 0.0, cos(b["mira"])) * LARGO


func _anuncia(b: Dictionary) -> void:
	var f: Choque.Ataque = b["ficha"]
	f.tramo(global_position + b["base"] + Vector3.UP * 0.5, _punta(b) + Vector3.UP * 0.5, GRUESO)


func _azota(b: Dictionary) -> void:
	var f: Choque.Ataque = b["ficha"]
	var base: Vector3 = global_position + b["base"]
	var punta := _punta(b)
	latigazos += 1
	var medio := base.lerp(punta, 0.62)
	AbismoCorona.lanza(get_parent(), medio, 1.05, 1.15, 0.50, 8.0, 0.14)
	Efectos.aro(get_parent(), Vector3(medio.x, 0.0, medio.z), 1.7, AbismoMalla.PIEL.lightened(0.12), 0.36, 0.22)
	_sacude(0.032, 0.22)
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == quien.bando or not e.en_pie() or e.intocable or golpes.get(e, 0) >= POR_RIVAL or e.global_position.y > ALTO:
			continue
		var p := Vector2(e.global_position.x, e.global_position.z)
		var c := Geometry2D.get_closest_point_to_segment(p, Vector2(base.x, base.z), Vector2(punta.x, punta.z))
		if p.distance_to(c) > GRUESO + e.radio:
			continue
		if Barrera.detiene(get_tree(), Vector3(base.x, 1.0, base.z), e.pecho(), 0.1, quien, 1.2, f) != null:
			continue
		if not f.ahora():
			return
		golpes[e] = golpes.get(e, 0) + 1
		var d := Vector3(p.x - c.x, 0.0, p.y - c.y)
		if d.length() < 0.05:
			d = (punta - base) * Vector3(1.0, 0.0, 1.0)
		e.frena(0.55, 0.6)
		e.recibe(DANO, d, EMPUJE)
		Efectos.chispas(get_parent(), e.global_position + Vector3.UP * 0.5, Vector3.UP, AbismoCorona.LUZ, 8)
	f.vivo = false


## Un ataque mas fuerte lo corta: se hunde. Los demas siguen
func _pierde(b: Dictionary) -> void:
	b["roto"] = true
	_pasa(b, HUNDIDO)
	AbismoCorona.gotas(get_parent(), global_position + b["base"] + Vector3.UP * 0.6, 7, 0.17, 3.6, 0.55)


func _deja_mirar() -> void:
	if _mirando:
		_mirando = false
		AbismoMira.quita(self, AbismoMira.de(quien))


func _exit_tree() -> void:
	_deja_mirar()
	for b in _brazos:
		b["ficha"] = null   # se guardan el uno a la otra: sin esto no se borraria ninguno


func _sacude(fuerza: float, dura: float) -> void:
	if quien is Jugador:
		(quien as Jugador).camara.sacude(fuerza, dura)


func _process(_dt: float) -> void:
	_pinta()


func _pinta() -> void:
	var fin := _t - PRIMERO - DURA
	_suelo.abre = smoothstep(0.0, ABRE, _t) * (1.0 - smoothstep(HUNDE * 0.55, HUNDE + 0.3, fin))
	for i in CUANTOS:
		var b := _brazos[i]
		var t: float = b["t"]
		var base := 0.0
		var punta := 0.0
		var sale := smoothstep(0.0, 1.0, (_t - ABRE * 0.6 - 0.035 * i) / SALE)
		sale += 0.06 * sin(clampf((_t - ABRE * 0.6 - 0.035 * i) / SALE - 0.6, 0.0, 1.0) * PI)
		match b["que"]:
			COGE:
				var u := smoothstep(0.0, 1.0, t / IMPULSO)
				base = -0.24 * u
				punta = -0.42 * u
			GOLPEA:
				var u := clampf(t / CAE, 0.0, 1.0)
				base = lerpf(-0.24, 1.0, u * u)
				punta = lerpf(-0.42, 1.0, u * u * u * u)
			TUMBADO:
				var bota := 0.07 * exp(-t * 14.0) * absf(sin(t * 32.0))
				base = 1.0 - bota
				punta = 1.0 - bota * 2.5
			LEVANTA:
				var u := clampf(t / SUBE, 0.0, 1.0)
				base = 1.0 - smoothstep(0.0, 0.85, u)
				punta = 1.0 - smoothstep(0.20, 1.0, u)
			HUNDIDO:
				sale *= 1.0 - smoothstep(0.0, 1.0, t / HUNDE)
		_banco.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, b["mira"]), b["base"]))
		_banco.multimesh.set_instance_custom_data(i, Color(sale, base, punta, b["fase"]))


static func muestra(padre: Node3D) -> void:
	var b := AbismoMalla.banco(AbismoMalla.tentaculo(), AbismoMalla.TENTACULO, 1)
	b.multimesh.set_instance_custom_data(0, Color(1.0, 0.2, 0.1, 0.0))
	padre.add_child(b)
	padre.add_child(AbismoSuelo.crea(1.0, 2.0, 1.0))
