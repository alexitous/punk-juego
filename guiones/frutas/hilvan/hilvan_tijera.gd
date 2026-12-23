class_name HilvanTijera
extends Node3D
## La tijera de sastre gigante: baja del cielo abriendose a los dos lados del rival, sobre una linea de corte marcada en el suelo, y a los
## 0,6 s se cierra. A quien este cosido le hace la mitad mas, y le corta el hilo. La raja que deja se cose sola. Se borra sola.

enum Fase { ABRE, CERRADA, SE_VA }

const AVISO := 0.60            ## segundos hasta que se cierra
const SIGUE := 0.36            ## hasta entonces va con el rival; despues se queda donde este
const CIERRA := 0.075          ## lo que tarda en cerrarse
const ATAQUE := 0.15           ## segundos antes del golpe en que ya puede chocar
const DANO := 30.0
const COSIDO := 1.5            ## multiplica el dano a quien tiene el hilo puesto
const ANCHO := 1.45            ## metros a cada lado del centro que barren las hojas
const GRUESO := 0.62           ## y lo que perdona de grueso, mas el cuerpo del rival
const EMPUJE := 6.5
const ATONTA := 0.35
const ABIERTA := 0.50          ## radianes de cada hoja
const HUNDE := 0.12            ## lo que entran las puntas en el suelo
const LADEA := 0.17            ## inclinacion, para que no caiga a plomo
const SESGO := 0.38            ## radianes que se gira respecto al que la lanza: se le ve el grueso
const QUEDA := 0.34
const SUBE := 0.30
const LARGO := 2.1                   ## medio largo de la linea de corte
const COSE := Vector2(0.42, 0.95)    ## segundos tras el corte en que se cose la raja...
const BORRA := 1.85                  ## ...y en que ya no queda nada
const CRUCES := 7

var quien: Luchador
var blanco: Luchador
var fase := Fase.ABRE
var ficha: Choque.Ataque
var cerrado := false           ## ya ha cortado, o la han anulado

var _t := 0.0
var _tras := 0.0               ## segundos desde el corte
var _lado := Vector3.RIGHT     ## direccion en la que se abren las hojas
var _rota := false
var _raiz := Node3D.new()
var _uno: MeshInstance3D
var _dos: MeshInstance3D
var _linea: HilvanHilo         ## por donde va a cortar
var _raja: HilvanSuelo


static func lanza(j: Luchador, a_quien: Luchador, donde: Vector3) -> HilvanTijera:
	var t := HilvanTijera.new()
	t.quien = j
	t.blanco = a_quien
	t.position = donde
	var va := HilvanPiezas.llano(donde - j.global_position, j.global_basis.z)
	t._lado = va.cross(Vector3.UP).normalized().rotated(Vector3.UP, SESGO)
	j.get_parent().add_child(t)
	return t


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_raiz)
	_uno = HilvanPiezas.pieza(HilvanPiezas.media_tijera(true), 0.0085)
	_dos = HilvanPiezas.pieza(HilvanPiezas.media_tijera(false), 0.0085)
	_raiz.add_child(_uno)
	_raiz.add_child(_dos)
	_linea = HilvanHilo.nuevo(self, 0.036)
	_raja = HilvanSuelo.corte(LARGO)
	_raja.position.y = 0.019
	_raja.rotation.y = atan2(-_lado.z, _lado.x)
	add_child(_raja)
	_raiz.basis = Basis(_lado, Vector3.UP, _lado.cross(Vector3.UP)) * Basis(Vector3.BACK, LADEA)
	if quien != null:
		ficha = Choque.nuevo(quien, "tijera", _anula)
	_pinta()


## Otro ataque la parte: las dos hojas salen cada una por su lado
func _anula(punto: Vector3, _por: Choque.Ataque) -> void:
	if cerrado:
		return
	cerrado = true
	_rota = true
	fase = Fase.SE_VA
	_tras = 0.0
	for m: MeshInstance3D in [_uno, _dos]:
		var s := HilvanSuelto.lanza(get_parent(), m.mesh, m.global_transform, _lado * (3.5 if m == _uno else -3.5) + Vector3.UP * 4.5, 0.8, 0.0, 0.0085)
		s.giro = _raiz.global_basis.z * (4.0 if m == _uno else -4.0)
		m.visible = false
	Efectos.chispas(get_parent(), punto, Vector3.UP, HilvanPiezas.FILO, 16)


func _physics_process(dt: float) -> void:
	if not is_instance_valid(quien):
		queue_free()
		return
	_t += dt
	if fase == Fase.ABRE:
		if _t < SIGUE and HilvanPiezas.vale(blanco) and not blanco.intocable and not blanco.oculto:
			var p := blanco.global_position
			if p.distance_to(global_position) < 4.0:
				global_position = global_position.lerp(p, 1.0 - exp(-22.0 * dt))
		if _t >= AVISO - ATAQUE:
			ficha.disco(global_position, 1.1, 2.6)
		if _t >= AVISO:
			_corta()
		return
	_tras += dt
	if fase == Fase.CERRADA and _tras >= QUEDA:
		fase = Fase.SE_VA
	if _tras >= BORRA:
		queue_free()


func _corta() -> void:
	if not ficha.ahora():
		return
	cerrado = true
	fase = Fase.CERRADA
	_tras = 0.0
	var mundo: Node3D = get_parent()
	var n := _lado.cross(Vector3.UP)
	var dados: Array[Luchador] = []
	var hilos := {}                # se mira antes de herir a nadie: dos atados con el mismo hilo cuentan los dos como cosidos
	for e in HilvanPiezas.rivales(quien, global_position, 3.0):
		var d := e.global_position - global_position
		if absf(d.dot(_lado)) > ANCHO + e.radio * 0.5 or absf(d.dot(n)) > GRUESO + e.radio or absf(d.y) > 2.4:
			continue
		if Barrera.detiene(get_tree(), global_position + Vector3.UP * 5.0, e.pecho(), 0.0, quien, 1.5, ficha) != null:
			continue
		if not ficha.vivo:             # la han parado justo antes de cerrarse
			return
		dados.append(e)
		hilos[e] = HilvanCostura.de(e)
	ficha.vivo = false
	for e in dados:
		var hilo: HilvanCostura = hilos[e]
		if hilo != null:
			hilo.descose(true)
		e.recibe(DANO * (COSIDO if hilo != null else 1.0), HilvanPiezas.llano(e.global_position - quien.global_position), EMPUJE)
		e.aturde(ATONTA)
		Efectos.chispas(mundo, e.pecho(), _lado + Vector3.UP * 0.4, HilvanPiezas.ROJO, 14)
		Efectos.chispas(mundo, e.pecho(), -_lado + Vector3.UP * 0.4, HilvanPiezas.FILO, 10)
	# cruces que van cosiendo la raja, de una punta a la otra
	var puntadas := HilvanPuntadas.de(mundo)
	for k in CRUCES:
		var o := global_position + _lado * LARGO * 0.88 * (2.0 * k / (CRUCES - 1) - 1.0) + Vector3.UP * 0.05
		var espera := lerpf(COSE.x, COSE.y, float(k) / (CRUCES - 1))
		for s: float in [-1.0, 1.0]:
			var d := (_lado + n * s * 1.25).normalized() * 0.23
			puntadas.pon(o - d, o + d, espera + (0.03 if s > 0.0 else 0.0), BORRA - espera - 0.35, 0.95)
	Efectos.aro(mundo, global_position + Vector3.UP * 0.02, 2.4, HilvanPiezas.GRANATE, 0.40, 0.16)
	if quien is Jugador:
		(quien as Jugador).camara.sacude(0.05 if dados.is_empty() else 0.095, 0.4)


# ---------------------------------------------------------------- lo que se ve

func _process(_dt: float) -> void:
	_pinta()


## Lo abierta que esta en cada momento: baja cerrada, se abre de golpe pasandose un poco, coge impulso y se cierra
func _abertura(t: float) -> float:
	if t >= AVISO:
		return 0.0
	var u := clampf((t - 0.10) / 0.20, 0.0, 1.0)
	var abre := ABIERTA * (u + 0.28 * sin(u * PI)) * smoothstep(0.0, 0.12, t)
	var coge := 0.07 * smoothstep(AVISO - 0.24, AVISO - CIERRA, t)
	return maxf(0.03, (abre + coge) * (1.0 - smoothstep(AVISO - CIERRA, AVISO, t)))


func _pinta() -> void:
	var t := _t + (Engine.get_physics_interpolation_fraction() - 1.0) * get_physics_process_delta_time() if fase == Fase.ABRE else _t
	if not _rota:
		var a := _abertura(maxf(t, 0.0))
		var alto := HilvanPiezas.HOJA * cos(a) - HUNDE
		var talla := 1.0
		if fase == Fase.ABRE:
			# cae rapido y clava las puntas
			var u := clampf(t / 0.20, 0.0, 1.0)
			alto += 6.0 * (1.0 - u) * (1.0 - u)
			talla = lerpf(0.55, 1.0, u)
		elif fase == Fase.CERRADA:
			a = 0.05 * sin(_tras * 60.0) * exp(-_tras * 12.0)
		else:
			var u := clampf((_tras - QUEDA) / SUBE, 0.0, 1.0)
			alto += 4.5 * u * u
			talla = 1.0 - u * u
			a = 0.25 * u
			_raiz.visible = u < 1.0
		_raiz.position = _raiz.basis.y.normalized() * alto
		_raiz.scale = Vector3.ONE * maxf(talla, 0.01)
		_uno.rotation.z = PI + a
		_dos.rotation.z = PI - a
	var va := clampf(t / AVISO, 0.0, 1.0)
	_linea.hilvana(global_position + Vector3.UP * 0.02, _lado, LARGO, clampf(t / 0.24, 0.02, 1.0))
	_linea.tension = smoothstep(0.55, 1.0, va)
	_linea.visible = fase == Fase.ABRE
	if fase != Fase.ABRE and not _rota:
		_raja.pon("abre", clampf(_tras / 0.05, 0.03, 1.0))
		_raja.pon("cose", clampf((_tras - COSE.x) / (COSE.y - COSE.x), 0.0, 1.0))
		_raja.pon("borra", clampf((_tras - COSE.y) / (BORRA - COSE.y), 0.0, 1.0))


static func muestra(padre: Node3D) -> void:
	padre.add_child(HilvanPiezas.pieza(HilvanPiezas.media_tijera(true), 0.0085))
	padre.add_child(HilvanPiezas.pieza(HilvanPiezas.media_tijera(false), 0.0085))
	var l := HilvanSuelo.corte(1.0)
	l.pon("abre", 1.0)
	padre.add_child(l)
