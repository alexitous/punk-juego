class_name TecnicaRebobina
extends Tecnica
## Rebobina: recuerda los ultimos tres segundos y, con un toque, los recorre hacia atras: vuelve a donde estaba y a la vida
## que tenia, intocable, y hiere a los que encuentra por el camino.

const RECUERDA := 180        ## pasos de fisica: 3 s
const DURA := 0.35
const CERCA := 1.3           ## metros del camino a los que alcanza
const DANO := 14.0
const EMPUJE := 3.0
const CADA_POSE := 36        ## pasos entre una silueta y la siguiente: 0,6 s
const SEPARA := 0.55         ## metros entre siluetas: quieto no deja ninguna de mas
const TENUE := 0.50          ## de la marca del suelo
const ADELANTA := 0.06       ## la camara se retrasa esto al seguir a alguien; el guia va por delante
const SUAVIZA := 45.0        ## pasos a cada lado que promedia el camino de la camara

var _sitios := PackedVector3Array()    ## uno por paso, del mas viejo al mas nuevo
var _rumbos := PackedFloat32Array()
var _vidas := PackedFloat32Array()
var _poses: Array[Dictionary] = []     ## con "n": en que paso se tomo
var _n := 0                            ## pasos contados
var _t := 0.0
var _heridos := {}
var _siluetas: PenduloSiluetas
var _ultima := Vector3.ZERO
var _guia: Node3D                      ## lo que sigue la camara mientras tanto
var _j: Jugador
var _marca: PenduloMarca


func _init() -> void:
	super("rebobina", "Rebobina")
	espera = 10.0


func pulsa(quien: Luchador) -> void:
	if _sitios.is_empty():
		return
	var j := quien as Jugador
	_j = j
	activa = true
	recarga = espera
	_t = 0.0
	_heridos.clear()
	j.intocable = true
	_siluetas = PenduloSiluetas.new()
	j.get_parent().add_child(_siluetas)
	_silueta(j, PenduloSiluetas.pose(j.transforma.get_skeleton()), true)
	_guia = Node3D.new()
	_guia.position = j.global_position
	j.get_parent().add_child(_guia)
	j.camara.objetivo = _guia
	Efectos.aro(j.get_parent(), j.global_position, 1.3, PenduloPiezas.AZUL, 0.35, 0.3)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	var j := quien as Jugador
	if activa:
		_vuelve(j, dt)
	else:
		_guarda(j)
	_ensena(j)


func _guarda(j: Jugador) -> void:
	_n += 1
	_sitios.append(j.global_position)
	_rumbos.append(j.rumbo)
	_vidas.append(j.vida)
	if _sitios.size() > RECUERDA:
		_sitios.remove_at(0)
		_rumbos.remove_at(0)
		_vidas.remove_at(0)
	if _n % CADA_POSE == 0:
		var p := PenduloSiluetas.pose(j.transforma.get_skeleton())
		p["n"] = _n
		_poses.append(p)
	while not _poses.is_empty() and _poses[0]["n"] <= _n - _sitios.size():
		_poses.pop_front()


func _vuelve(j: Jugador, dt: float) -> void:
	_t += dt
	var ultimo := _sitios.size() - 1
	var x := (1.0 - smoothstep(0.0, 1.0, _t / DURA)) * ultimo
	var i := int(x)
	var k := mini(i + 1, ultimo)
	var p := _sitios[i].lerp(_sitios[k], x - i)
	_hiere(j, j.global_position, p)
	# las piernas corren hacia atras a la vez que el cuerpo
	j.rapidez = Jugador.CORRE if j.global_position.distance_to(p) > 0.02 else 0.0
	j._atras = true
	j.global_position = p
	j.rumbo = lerp_angle(_rumbos[i], _rumbos[k], x - i)
	j.rotation.y = j.rumbo
	while not _poses.is_empty() and _poses[-1]["n"] - (_n - _sitios.size()) - 1 >= x:
		_silueta(j, _poses.pop_back())
	if is_instance_valid(_guia):
		_guia.global_position = _suave((1.0 - smoothstep(0.0, 1.0, (_t + ADELANTA) / DURA)) * ultimo)
	if _t >= DURA:
		_llega(j)


## El camino sin sus quiebros: por aqui va la camara, para que no de bandazos
func _suave(x: float) -> Vector3:
	var ancho := minf(SUAVIZA, minf(x, _sitios.size() - 1 - x))
	var s := Vector3.ZERO
	for i in 5:
		s += _sitios[clampi(roundi(x + ancho * (i - 2) * 0.5), 0, _sitios.size() - 1)]
	return s / 5.0


func _silueta(j: Jugador, p: Dictionary, primera := false) -> void:
	var donde: Vector3 = (p["donde"] as Transform3D).origin
	# ni amontonadas ni encima de donde va a aparecer el
	if not is_instance_valid(_siluetas):
		return
	if primera or (donde.distance_to(_ultima) > SEPARA and donde.distance_to(_sitios[0]) > SEPARA * 1.5):
		_ultima = donde
		_siluetas.deja(j.transforma.get_skeleton(), p)


func _hiere(j: Jugador, a: Vector3, b: Vector3) -> void:
	for e in PenduloPiezas.rivales(j, b, CERCA + a.distance_to(b)):
		if _heridos.has(e):
			continue
		var s := Vector2(e.global_position.x, e.global_position.z)
		var c := Geometry2D.get_closest_point_to_segment(s, Vector2(a.x, a.z), Vector2(b.x, b.z))
		if s.distance_to(c) > CERCA or absf(e.global_position.y - b.y) > 1.6:
			continue
		_heridos[e] = true
		var desde := Vector3(c.x, b.y + 1.2, c.y)
		if Barrera.detiene(j.get_tree(), desde, e.pecho(), 0.0, j) != null:
			continue
		var d := Vector3(s.x - c.x, 0.0, s.y - c.y)
		e.recibe(DANO, d if d.length() > 0.05 else b - a, EMPUJE)
		Efectos.chispas(j.get_parent(), e.pecho(), Vector3.UP, PenduloPiezas.AZUL, 12)
		j.camara.sacude(0.02)


func _llega(j: Jugador) -> void:
	activa = false
	j.intocable = false
	j.rapidez = 0.0
	j._atras = false
	j.camara.objetivo = j
	_guia.queue_free()
	_siluetas.cerrada = true
	_siluetas = null
	if _vidas[0] > j.vida:
		j.cura(_vidas[0] - j.vida)
	Efectos.aro(j.get_parent(), j.global_position, 1.7, PenduloPiezas.LATON, 0.45, 0.3)
	# lo recordado ya se ha gastado: vuelve a empezar desde aqui
	_sitios.clear()
	_rumbos.clear()
	_vidas.clear()
	_poses.clear()


## Cambia de fruta o de isla: lo recordado ya no vale, que lo mandaria a un sitio que no es de aqui
func deja() -> void:
	if activa:
		activa = false
		_j.intocable = false
		_j.camara.objetivo = _j
		_guia.queue_free()
		if is_instance_valid(_siluetas):
			_siluetas.cerrada = true
		_siluetas = null
	_sitios.clear()
	_rumbos.clear()
	_vidas.clear()
	_poses.clear()
	if is_instance_valid(_marca):
		_marca.queue_free()
	_marca = null


## La marca del suelo: solo en modo fruta, mas tenue en la recarga y nada si esta debajo de los pies
func _ensena(j: Jugador) -> void:
	if activa or _sitios.is_empty() or j.repertorio.modo != Repertorio.Modo.FRUTA:
		return
	if not is_instance_valid(_marca) or _marca.is_queued_for_deletion():
		_marca = PenduloMarca.new()
		_marca.position = _sitios[0]
		j.get_parent().add_child(_marca)
	var cerca := smoothstep(0.4, 1.1, _sitios[0].distance_to(j.global_position))
	_marca.ve(_sitios[0], TENUE * cerca * (0.35 if recarga > 0.0 else 1.0))


## Mientras vuelve, el sitio lo pone el recuerdo
func mueve(_quien: Luchador, _v: Vector3, _dt: float) -> Vector3:
	return Vector3.ZERO


func muestra(padre: Node3D) -> void:
	padre.add_child(PenduloPiezas.esfera(1.0))
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/pendulo_silueta.gdshader")
	m.material_override = q
	padre.add_child(m)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var g := maxf(3.0, r * 0.11)
	# dos triangulos hacia atras y una flecha que da la vuelta al reves que un reloj
	for i in 2:
		var x := r * (-0.50 + 0.46 * i)
		lienzo.draw_colored_polygon(PackedVector2Array([c + Vector2(x, 0.0), c + Vector2(x + r * 0.44, -r * 0.34), c + Vector2(x + r * 0.44, r * 0.34)]), col)
	lienzo.draw_arc(c, r * 0.95, -PI * 0.86, PI * 0.72, 40, col, g, true)
	var p := c + Vector2.from_angle(-PI * 0.86) * r * 0.95
	var t := Vector2.from_angle(-PI * 0.86 - PI / 2.0)
	lienzo.draw_colored_polygon(PackedVector2Array([p + t * r * 0.40, p + t.orthogonal() * r * 0.26, p - t.orthogonal() * r * 0.26]), col)
	return true
