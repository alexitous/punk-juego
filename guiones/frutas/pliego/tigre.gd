class_name PliegoTigre
extends Node3D
## El tigre de papel. Una hoja enorme se desdobla en el suelo, se levanta plegandose de la cola a la cabeza, ruge de perfil, se vuelve y embiste.
## Asusta mas que hiere: al acabar se le escapa el aire como a un globo, vuelve dando vueltas a donde se doblo el suelo y alli cae hecho una hoja arrugada.

enum Fase { PLIEGA, RUGE, SE_VUELVE, EMBISTE, DESINFLA, ROTO }

const PLIEGA := 0.60           ## segundos en levantarse
const RUGE := 0.50
const SE_VUELVE := 0.17
const EMBISTE := 0.62
const DERRAPA := 0.24          ## segundos en quedar de lado al parar
const FRENA := 0.36            ## segundos plantado, hinchandose, antes de soltar el aire
const ESCAPA := 1.10           ## lo que vuela mientras lo pierde
const VUELTA := 1.5            ## metros de radio de las dos vueltas que da
const POSA := 0.45             ## lo que tarda la hoja en llegar al suelo
const QUEDA := 1.6             ## lo que sigue alli
const ENCOGE := 0.35
const HOJA := 1.9              ## metros de lado de la hoja arrugada
const LARGO := 8.0             ## metros de la embestida
const ASUSTA := 5.0            ## a los que espanta el rugido
const SUSTO := 11.0            ## m/s con que salen hacia atras
const PASA := 2.4              ## metros por delante del tigre a los que manda, como poco, al que estaba entre los dos
const ROCE := 16.0             ## m/s cada segundo que pierde un empujon (Luchador._frena_empuje)
const HOCICO := 1.9            ## metros que asoma por delante cuando salta
const ATURDE := 0.75
const DANO := 18.0
const EMPUJE := 8.0
const GRUESO := 1.15           ## radio con el que toca: cabeza y zarpas
const SOMBRA := Vector2(1.25, 2.35)
const TALLA := 1.14            ## la malla mide 4 m del hocico a la grupa

var quien: Jugador
var fase := Fase.PLIEGA
var ficha: Choque.Ataque
var _t := 0.0
var _dir := Vector3.BACK       ## hacia donde va a embestir
var _mira := 0.0               ## y hacia donde mira ahora
var _de := 0.0
var _desde := Vector3.ZERO
var _salto := 0.0
var _heridos: Array[Luchador] = []
var _q: ShaderMaterial
var _qs: ShaderMaterial
var _cuerpo: MeshInstance3D
var _hoja: MeshInstance3D
var _sombra: MeshInstance3D
var _rastro: PliegoRastro
var _ultima := Vector3.INF     ## donde puso la ultima raya


static func pliega(j: Jugador, donde: Vector3, dir: Vector3, perfil: float) -> PliegoTigre:
	var g := PliegoTigre.new()
	g.quien = j
	g._dir = dir
	g._mira = atan2(dir.x, dir.z) + perfil
	g._monta()
	g.position = Vector3(donde.x, 0.0, donde.z)
	g.rotation.y = g._mira
	g.ficha = Choque.nuevo(j, "tigre", g._anula)
	j.get_parent().add_child(g)
	g._dibuja(0.0)
	return g


func _monta() -> void:
	_q = PliegoPapel.pintura({"pliega": 0.0, "partes": 13, "ejes": PliegoFiguras.EJES_TIGRE, "giros": _giros({}), "grosor": 0.0076, "linea": 0.014})
	_cuerpo = PliegoPapel.pieza(PliegoFiguras.tigre(), _q)
	_cuerpo.scale = Vector3.ONE * TALLA
	_cuerpo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # la postura cambia en cada fotograma; el sitio, en cada paso
	add_child(_cuerpo)
	_qs = PliegoPapel.pintura({"pliega": 0.0, "alza": 0.0, "grosor": 0.0076})
	_hoja = PliegoPapel.pieza(_hoja_en_rojo(), _qs)
	_hoja.position.y = 0.03
	_hoja.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_hoja)
	_sombra = PliegoPapel.sombra(SOMBRA)
	_sombra.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_sombra)
	_rastro = PliegoRastro.new()
	_rastro.gruesa = 1.5
	add_child(_rastro)


static var _hoja_roja: ArrayMesh

## La misma hoja que el resto, en el color del tigre
static func _hoja_en_rojo() -> ArrayMesh:
	if _hoja_roja == null:
		var a := PliegoFiguras.pliego().surface_get_arrays(0)
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		for i in c.size():
			c[i] = Color(PliegoPapel.BERMELLON, c[i].a)
		a[Mesh.ARRAY_COLOR] = c
		_hoja_roja = ArrayMesh.new()
		_hoja_roja.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
		_hoja_roja.custom_aabb = AABB(Vector3.ONE * -1.4, Vector3.ONE * 2.8)
	return _hoja_roja


static func muestra(padre: Node3D) -> void:
	var g := PliegoTigre.new()
	g._monta()
	g._q.set_shader_parameter("pliega", 1.0)
	g._rastro.muestra()
	padre.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	Onda.muestra(padre)


## Giro de cada parte, en radianes: hacia arriba o hacia abajo (eje X). Las que falten, quietas
static func _giros(g: Dictionary) -> Array:
	var r := []
	for i in 13:
		var q := Quaternion(Vector3.RIGHT, g.get(i, 0.0))
		r.append(Vector4(q.x, q.y, q.z, q.w))
	return r


func _pasa(f: Fase) -> void:
	fase = f
	_t = 0.0


func _physics_process(dt: float) -> void:
	_t += dt
	match fase:
		Fase.PLIEGA:
			if _t >= PLIEGA:
				_pasa(Fase.RUGE)
				_ruge()
		Fase.RUGE:
			if _t >= RUGE:
				_apunta()
				_de = _mira
				_pasa(Fase.SE_VUELVE)
		Fase.SE_VUELVE:
			_mira = lerp_angle(_de, atan2(_dir.x, _dir.z), smoothstep(0.0, 1.0, _t / SE_VUELVE))
			rotation.y = _mira
			ficha.disco(global_position, GRUESO, 2.4)
			if _t >= SE_VUELVE:
				_desde = global_position
				_pasa(Fase.EMBISTE)
				_recortes(_desde - _dir * 1.2)
		Fase.EMBISTE:
			if is_instance_valid(quien):
				_embiste()
			else:
				_para()
		Fase.DESINFLA:
			# derrapa hasta quedar de lado: de espaldas no se le veria desinflarse
			_mira = _de + 1.45 * smoothstep(0.0, 1.0, _t / DERRAPA)
			rotation.y = _mira
			if _t >= FRENA + ESCAPA + POSA + QUEDA + ENCOGE:
				queue_free()
		Fase.ROTO:
			if _t >= 1.6:
				queue_free()


## Ultima mirada al rival, que con el susto se ha movido
func _apunta() -> void:
	var mejor: Luchador = null
	var nota := INF
	for e in PliegoPapel.rivales(quien) if is_instance_valid(quien) else []:
		if e.oculto or e.intocable:
			continue
		var d := PliegoPapel.llano(e.global_position - global_position)
		var v := d.length() - 6.0 * d.normalized().dot(_dir)
		if d.length() < LARGO + 3.0 and d.normalized().dot(_dir) > 0.2 and v < nota:
			nota = v
			mejor = e
	if mejor != null:
		_dir = PliegoPapel.llano(mejor.global_position - global_position).normalized()


## No hiere: los de alrededor salen hacia atras y sueltan lo que esten haciendo
func _ruge() -> void:
	if not is_instance_valid(quien):
		return
	Onda.abre(get_parent(), global_position, ASUSTA)
	Efectos.aro(get_parent(), global_position, ASUSTA, PliegoPapel.BERMELLON, 0.45, 0.16)
	quien.camara.sacude(0.085, 0.6)
	for e in PliegoPapel.rivales(quien):
		var d := PliegoPapel.llano(e.global_position - global_position)
		if d.length() > ASUSTA or e.intocable or e.preso or PliegoPapel.tapado(quien, global_position + Vector3.UP, e.pecho()):
			continue
		var fuera := d.normalized() if d.length() > 0.1 else _dir
		var va := (fuera + _dir * 0.35).normalized() * SUSTO
		# al que estaba entre quien lo llama y el tigre lo manda por delante: si se queda detras, la embestida no lo pilla
		var falta := PASA - d.dot(_dir)
		if falta > 0.0 and PliegoPapel.llano(e.global_position - quien.global_position).dot(_dir) > 0.0:
			va = _dir * maxf(SUSTO, sqrt(2.0 * ROCE * falta))
		e.empuje = va * e.aplomo
		e.eleva(2.6)
		e.aturde(ATURDE)
		if e.marcador:
			e.marcador.texto(e.global_position + Vector3.UP * (e.alto + 0.2), "¡!", PliegoPapel.BERMELLON)


func _embiste() -> void:
	var u := clampf(_t / EMBISTE, 0.0, 1.0)
	var antes := global_position
	var meta := _desde + _dir * LARGO * _avance(u)
	var a := antes + Vector3.UP * 1.2
	var b := meta + Vector3.UP * 1.2
	# una barrera lo para en seco, y una pared tambien, pero a esta llega dando: el rival suele estar contra ella
	if ficha.vivo and Barrera.detiene(get_tree(), a + _dir * 0.8, b + _dir * 1.2, 0.5, quien, 2.0, ficha) != null:
		_para()
		return
	var tope := PliegoPapel.hasta_la_pared(quien, a, b + _dir * HOCICO, 0.0)
	var choca := tope.distance_to(b + _dir * HOCICO) > 0.05
	if choca:
		b = a + _dir * maxf(0.0, a.distance_to(tope) - HOCICO)
		meta = b + Vector3.DOWN * 1.2
	global_position = meta
	_salto = 0.85 * sin(PI * clampf(u * 1.12, 0.0, 1.0))
	ficha.tramo(a + _dir * 0.9, b + _dir * 1.2, GRUESO)
	ficha.bajo = 0.0
	for e in PliegoPapel.rivales(quien):
		if e in _heridos or e.intocable:
			continue
		var p := Geometry3D.get_closest_point_to_segment(PliegoPapel.llano(e.global_position), PliegoPapel.llano(antes - _dir * 0.6), PliegoPapel.llano(meta + _dir * 1.4))
		if p.distance_to(PliegoPapel.llano(e.global_position)) > GRUESO + e.radio or e.global_position.y > 2.8:
			continue
		if PliegoPapel.tapado(quien, a, e.pecho()):
			continue
		if not ficha.ahora():
			return
		_heridos.append(e)
		var lado := PliegoPapel.llano(e.global_position) - p
		e.recibe(DANO, _dir + lado.normalized() * 0.5 if lado.length() > 0.05 else _dir, EMPUJE)
		e.eleva(3.6)
		Efectos.chispas(get_parent(), e.pecho(), -_dir + Vector3.UP, PliegoPapel.BERMELLON, 14)
		Efectos.chispas(get_parent(), e.pecho(), _dir + Vector3.UP, PliegoPapel.NOCHE, 8)
		quien.camara.sacude(0.09, 0.4)
	if u >= 1.0 or choca:
		_para()


static func _avance(u: float) -> float:
	return 1.0 - pow(1.0 - u, 1.7)


func _para() -> void:
	ficha.vivo = false
	_salto = 0.0
	_de = _mira
	_recortes(global_position + _dir * 1.0)
	_pasa(Fase.DESINFLA)


## Recortes que saltan al arrancar y al frenar
func _recortes(donde: Vector3) -> void:
	Efectos.chispas(get_parent(), donde + Vector3.UP * 0.1, Vector3.UP - _dir * 0.6, PliegoPapel.ESTRAZA, 12)
	Efectos.chispas(get_parent(), donde + Vector3.UP * 0.1, Vector3.UP - _dir * 0.6, PliegoPapel.BERMELLON, 8)


## Un ataque mas fuerte lo hace una bola alli mismo
func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	if fase == Fase.ROTO or fase == Fase.DESINFLA:
		return
	_salto = 0.0
	_pasa(Fase.ROTO)
	PliegoRestos.revienta(get_parent(), global_position + Vector3.UP * 1.4, 9, 3.6, 0.20, [PliegoPapel.BERMELLON, PliegoPapel.NOCHE, PliegoPapel.CREMA, PliegoPapel.BERMELLON])


func _process(_dt: float) -> void:
	_dibuja(_t + (Engine.get_physics_interpolation_fraction() - 1.0) * get_physics_process_delta_time())


## Postura de cada momento
func _dibuja(t: float) -> void:
	t = maxf(t, 0.0)
	var g := {}
	_cuerpo.position.y = _salto
	_cuerpo.rotation = Vector3.ZERO
	match fase:
		Fase.PLIEGA:
			# la hoja se desdobla en dos golpes y despues el tigre se la lleva hacia arriba
			var abre := PliegoPapel.a_golpes(t / 0.18, 2)
			var u := clampf((t - 0.15) / (PLIEGA - 0.15), 0.0, 1.0)
			_hoja.visible = t < 0.42
			_hoja.scale = Vector3(4.9 * minf(1.0, abre * 2.0), 1.0, 4.4 * maxf(0.5, abre)) * maxf(0.05, 1.0 - smoothstep(0.18, 0.42, t))
			_cuerpo.visible = t > 0.15
			_q.set_shader_parameter("pliega", PliegoPapel.a_golpes(u, 4))
			g = {PliegoFiguras.Pata.CABEZA: 0.45 * (1.0 - u), PliegoFiguras.Pata.COLA: -0.3 * (1.0 - u)}
		Fase.RUGE:
			_hoja.visible = false
			_q.set_shader_parameter("pliega", 1.0)
			var k := smoothstep(0.0, 0.10, t) * (1.0 - smoothstep(RUGE - 0.10, RUGE, t) * 0.5)
			var tiembla := sin(t * 90.0) * 0.045 * k
			_cuerpo.rotation = Vector3(-0.10 * k + tiembla * 0.4, 0.0, tiembla * 0.6)
			_cuerpo.scale = Vector3.ONE * TALLA * (1.0 + 0.07 * k + tiembla * 0.3)
			g = {PliegoFiguras.Pata.CABEZA: -0.30 * k + tiembla, PliegoFiguras.Pata.QUIJADA: 0.86 * k + tiembla * 2.0, PliegoFiguras.Pata.DEL_IZQ: -0.24 * k, PliegoFiguras.Pata.DEL_DER: 0.10 * k, PliegoFiguras.Pata.TRAS_IZQ: 0.16 * k, PliegoFiguras.Pata.TRAS_DER: -0.06 * k,
				PliegoFiguras.Pata.COLA: 0.25 * k, PliegoFiguras.Pata.PUNTA_COLA: sin(t * 30.0) * 0.25 * k}
		Fase.SE_VUELVE:
			# se encoge para saltar
			var k := smoothstep(0.0, 1.0, t / SE_VUELVE)
			_cuerpo.scale = Vector3.ONE * TALLA
			_cuerpo.position.y = -0.22 * k
			_cuerpo.rotation.x = 0.10 * k
			g = {PliegoFiguras.Pata.CABEZA: 0.18 * k, PliegoFiguras.Pata.QUIJADA: 0.35, PliegoFiguras.Pata.DEL_IZQ: -0.5 * k, PliegoFiguras.Pata.DEL_DER: -0.5 * k, PliegoFiguras.Pata.CANA_DEL_IZQ: 0.9 * k, PliegoFiguras.Pata.CANA_DEL_DER: 0.9 * k,
				PliegoFiguras.Pata.TRAS_IZQ: -0.5 * k, PliegoFiguras.Pata.TRAS_DER: -0.5 * k, PliegoFiguras.Pata.CANA_TRAS_IZQ: 0.8 * k, PliegoFiguras.Pata.CANA_TRAS_DER: 0.8 * k}
		Fase.EMBISTE:
			var u := clampf(t / EMBISTE, 0.0, 1.0)
			var vuela := sin(PI * clampf(u * 1.1, 0.0, 1.0))
			_cuerpo.rotation.x = lerpf(-0.30, 0.22, smoothstep(0.1, 0.9, u)) * smoothstep(0.0, 0.12, u)
			g = {PliegoFiguras.Pata.CABEZA: -0.22 * vuela, PliegoFiguras.Pata.QUIJADA: 0.80 * vuela, PliegoFiguras.Pata.DEL_IZQ: -1.25 * vuela, PliegoFiguras.Pata.DEL_DER: -1.05 * vuela, PliegoFiguras.Pata.CANA_DEL_IZQ: 0.35 * vuela, PliegoFiguras.Pata.CANA_DEL_DER: 0.25 * vuela,
				PliegoFiguras.Pata.TRAS_IZQ: 1.05 * vuela, PliegoFiguras.Pata.TRAS_DER: 0.85 * vuela, PliegoFiguras.Pata.CANA_TRAS_IZQ: 0.35 * vuela, PliegoFiguras.Pata.CANA_TRAS_DER: 0.25 * vuela, PliegoFiguras.Pata.COLA: -0.35 * vuela, PliegoFiguras.Pata.PUNTA_COLA: -0.45 * vuela}
		Fase.DESINFLA:
			g = _se_desinfla(t)
		Fase.ROTO:
			_hoja.visible = false
			_cuerpo.visible = true
			_q.set_shader_parameter("centro", Vector3(0.0, 0.62, 0.0))
			_q.set_shader_parameter("bola", 0.62)
			_q.set_shader_parameter("arruga", clampf(t / 0.24, 0.0, 1.0))
			_cuerpo.scale = Vector3.ONE * TALLA * maxf(0.001, 1.0 - smoothstep(1.2, 1.55, t))
	_q.set_shader_parameter("giros", _giros(g))
	# la sombra crece con el y encoge cuando salta
	if fase != Fase.DESINFLA:
		var hay := smoothstep(0.25, PLIEGA, t) if fase == Fase.PLIEGA else 1.0 - 0.28 * _salto
		_sombra.visible = hay > 0.02 and fase != Fase.ROTO
		_sombra.scale = Vector3(SOMBRA.x * hay, 1.0, SOMBRA.y * hay)


## Se planta, se hincha y suelta el aire por la boca: sale de espaldas dando dos vueltas y cae hecho una hoja. Devuelve la postura
func _se_desinfla(t: float) -> Dictionary:
	var g := {}
	var s := clampf((t - FRENA) / ESCAPA, 0.0, 1.0)
	if s <= 0.0:
		var k := smoothstep(0.35, 1.0, t / FRENA)
		_cuerpo.scale = Vector3(1.0 + 0.16 * k, 1.0 + 0.07 * k, 1.0 + 0.04 * k) * TALLA
		_cuerpo.rotation.z = sin(t * 70.0) * 0.035 * k
		_sombra.scale = Vector3(SOMBRA.x * (1.0 + 0.16 * k), 1.0, SOMBRA.y)
		return {PliegoFiguras.Pata.QUIJADA: 0.10, PliegoFiguras.Pata.COLA: 0.3 * k}
	var volando := s < 1.0
	_cuerpo.visible = volando
	_hoja.visible = not volando
	if volando:
		var p := _globo(s)
		var va := (_globo(minf(s + 0.01, 1.0)) - _globo(maxf(s - 0.01, 0.0))).normalized()
		var vuelve := Basis.looking_at(va, Vector3.UP if absf(va.y) < 0.97 else _dir) * Basis(Vector3.BACK, s * 13.0)
		var talla := TALLA * lerpf(1.08, 0.36, smoothstep(0.0, 0.9, s))
		_q.set_shader_parameter("desinfla", 0.60 * s)
		_cuerpo.global_transform = Transform3D(vuelve.scaled_local(Vector3.ONE * talla), p) * Transform3D(Basis(), Vector3.DOWN * lerpf(1.5, 0.6, s))
		for i: int in [PliegoFiguras.Pata.DEL_IZQ, PliegoFiguras.Pata.DEL_DER, PliegoFiguras.Pata.TRAS_IZQ, PliegoFiguras.Pata.TRAS_DER]:
			g[i] = sin(t * 38.0 + i * 1.9) * 0.55
		g[PliegoFiguras.Pata.QUIJADA] = 0.86
		g[PliegoFiguras.Pata.CABEZA] = sin(t * 31.0) * 0.18
		g[PliegoFiguras.Pata.COLA] = sin(t * 34.0) * 0.5
		_sombra.global_transform = Transform3D(Basis(Vector3.UP, s * 9.0).scaled_local(Vector3(SOMBRA.x, 1.0, SOMBRA.y) * talla * 0.55), Vector3(p.x, 0.024, p.z))
		if _ultima == Vector3.INF or p.distance_to(_ultima) > PliegoRastro.CADA * 1.4:
			_rastro.raya(p, va)
			_ultima = p
		return g
	# la hoja cae meciendose
	var q := clampf((t - FRENA - ESCAPA) / POSA, 0.0, 1.0)
	var derecha := _dir.cross(Vector3.UP)
	var meces := sin(q * TAU) * (1.0 - q)
	var donde := _globo(1.0) + derecha * meces * 0.45
	donde.y = lerpf(donde.y, 0.03, smoothstep(0.0, 1.0, q))
	var encoge := 1.0 - smoothstep(FRENA + ESCAPA + POSA + QUEDA, FRENA + ESCAPA + POSA + QUEDA + ENCOGE, t)
	_qs.set_shader_parameter("pliega", 1.0)
	_hoja.global_transform = Transform3D((Basis(_dir, meces * 0.7) * Basis(Vector3.UP, 0.5 + _mira)).scaled_local(Vector3.ONE * HOJA * lerpf(0.55, 1.0, minf(1.0, q * 3.0)) * maxf(0.001, encoge)), donde)
	_sombra.visible = q < 1.0
	_sombra.global_transform = Transform3D(Basis.from_scale(Vector3(0.8, 1.0, 0.8)), Vector3(donde.x, 0.024, donde.z))
	return g


## Por donde va el globo: del final de la embestida a donde se doblo el suelo, con dos vueltas por el camino
func _globo(s: float) -> Vector3:
	var a := global_position + Vector3.UP * 1.5
	var b := _desde + Vector3.UP * 1.1
	var abre := sin(PI * s)
	var w := TAU * 2.0 * s
	return a.lerp(b, smoothstep(0.0, 1.0, s)) + _dir.cross(Vector3.UP) * sin(w) * VUELTA * abre + Vector3.UP * ((1.0 - cos(w)) * VUELTA * 0.5 + 0.9) * abre


## La onda del rugido: una tira plisada que se abre por el suelo
class Onda:
	extends MeshInstance3D

	const DURA := 0.42

	static var _pintura: ShaderMaterial

	var _edad := 0.0
	var _radio := 5.0

	static func _hazla() -> Onda:
		if _pintura == null:
			_pintura = PliegoPapel.pintura({"grosor": 0.0062})
		var o := Onda.new()
		o.mesh = PliegoFiguras.onda()
		o.material_override = _pintura
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		return o

	static func abre(padre: Node3D, donde: Vector3, radio: float) -> void:
		var o := _hazla()
		o._radio = radio
		o.position = padre.to_local(Vector3(donde.x, 0.0, donde.z))
		o.scale = Vector3(0.4, 0.5, 0.4)
		padre.add_child(o)

	static func muestra(padre: Node3D) -> void:
		var o := _hazla()
		padre.add_child(o)
		o.set_process(false)

	func _process(dt: float) -> void:
		_edad += dt / DURA
		if _edad >= 1.0:
			queue_free()
			return
		var r := lerpf(0.8, _radio, 1.0 - pow(1.0 - _edad, 2.2))
		scale = Vector3(r, 0.75 * sin(PI * minf(1.0, 0.15 + _edad * 0.85)) + 0.01, r)
		rotation.y = _edad * 0.25
