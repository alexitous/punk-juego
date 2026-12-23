class_name SiestaAro
extends Node3D
## La «O» de un bostezo. Primero se hincha delante de la boca de quien bosteza y luego sale volando despacio, dejando un reguero de oes pequenas.
## La primera atraviesa a todos los que pilla; las del contagio van derechas a uno y se quedan en el.

const RAPIDEZ := 4.8
const ALCANCE := 8.0
const RADIO := 0.72            ## lo que toca, con talla 1
const ALTO := 1.10             ## a la altura del pecho
const DANO := 2.0
const REGUERO := 7             ## oes pequenas que quedan por donde ha pasado
const CADA := 0.70             ## metros entre una y otra
const SECA := 0.95             ## segundos que tarda cada una en encogerse
const GRUPO := "siesta_aros"

var de: Luchador               ## de quien es la fruta
var boca: Luchador             ## quien bosteza
var cadena := {}               ## a quienes ha tocado ya este bostezo: a nadie dos veces
var quedan := 2                ## contagios que le quedan
var talla := 1.0
var meta: Luchador             ## a quien va, si es un contagio
var suelto := false
var contagio := false

var _t := 0.0
var _va := Vector3.BACK
var _ido := 0.0
var _tope := ALCANCE
var _rapidez := RAPIDEZ
var _crece := 0.0
var _abre := 0.4
var _fin := -1.0
var _ultima := 0.0             ## metros en que dejo la ultima o
var _sitios := PackedVector3Array()
var _edades := PackedFloat32Array()
var _turno := 0
var _yaw := INF
var _grupo: MultiMeshInstance3D
var _sombra: MeshInstance3D
var _ficha: Choque.Ataque


## Empieza a hincharse en la boca de `boca_`. tarda: segundos hasta que este entera
static func abre(mundo: Node, de_: Luchador, boca_: Luchador, talla_: float, tarda: float) -> SiestaAro:
	var a := SiestaAro.new()
	a.de = de_
	a.boca = boca_
	a.talla = talla_
	a._abre = tarda
	a.position = _delante(boca_)
	a._monta()
	mundo.add_child(a)
	a.add_to_group(GRUPO)
	return a


func _monta() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_grupo = SiestaMalla.grupo(SiestaPiezas.aro(), REGUERO + 1, 0.0056)
	_grupo.top_level = true
	add_child(_grupo)
	for i in REGUERO:
		_sitios.append(Vector3.ZERO)
		_edades.append(-1.0)
		_grupo.multimesh.set_instance_color(i + 1, Color(1.0, 0.98, 1.0) if i % 2 == 0 else Color(0.66, 0.72, 0.86))
	_sombra = sombra(0.8 * talla)
	_sombra.visible = false
	add_child(_sombra)


static var _disco: PlaneMesh


static func sombra(radio: float) -> MeshInstance3D:
	if _disco == null:
		_disco = PlaneMesh.new()
		_disco.size = Vector2(2.0, 2.0)
	var s := MeshInstance3D.new()
	s.mesh = _disco
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/siesta_suelo.gdshader")
	s.material_override = q
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	s.scale = Vector3(radio, 1.0, radio)
	return s


static func _delante(e: Luchador) -> Vector3:
	return e.global_position + Vector3.UP * e.alto * 0.86 + e.global_basis.z * 0.42


## Sale de la boca hacia ese lado; con `a`, a por el
func suelta(va: Vector3, a: Luchador = null, tope := ALCANCE, rapidez := RAPIDEZ) -> void:
	suelto = true
	va.y = 0.0
	_va = va.normalized() if va.length() > 0.05 else Vector3.BACK
	meta = a
	contagio = a != null or contagio
	_tope = tope
	_rapidez = rapidez
	_t = 0.0
	_crece = 1.0
	_ficha = Choque.nuevo(de, "bostezo", _anula)


## Se deshace sin haber salido (a quien bostezaba le ha pasado algo)
func deshaz() -> void:
	if _fin < 0.0:
		_fin = 0.0


func _anula(_punto: Vector3, _por: Choque.Ataque) -> void:
	_revienta()


func _revienta() -> void:
	if _fin >= 0.0:
		return
	_fin = 0.0
	Efectos.chispas(get_parent(), global_position, Vector3.UP, SiestaMalla.LAVANDA, 10)


func _physics_process(dt: float) -> void:
	_t += dt
	if _fin >= 0.0:
		return
	if not is_instance_valid(de):
		deshaz()
		return
	if not suelto:
		if not is_instance_valid(boca) or not boca.en_pie():
			deshaz()
			return
		_crece = clampf(_t / _abre, 0.0, 1.0)
		global_position = _delante(boca)
		return
	if meta != null and is_instance_valid(meta) and meta.en_pie():
		var d := meta.global_position - global_position
		var quiere := atan2(d.x, d.z)
		var ahora := lerp_angle(atan2(_va.x, _va.z), quiere, 1.0 - exp(-9.0 * dt))
		_va = Vector3(sin(ahora), 0.0, cos(ahora))
	var a := global_position
	var b := a + _va * _rapidez * dt
	b.y = lerpf(a.y, ALTO, 1.0 - exp(-6.0 * dt))
	_ido += _rapidez * dt
	if Barrera.detiene(get_tree(), a, b, 0.30 * talla, de, 1.0, _ficha) != null or SiestaMalla.pared(self, a, b + _va * 0.2):
		_revienta()
		return
	_ficha.tramo(a, b, RADIO * talla)
	global_position = b
	if _ido - _ultima > CADA * lerpf(0.75, 1.0, talla):
		_ultima = _ido
		_sitios[_turno] = a - _va * 0.35
		_edades[_turno] = 0.0
		_turno = (_turno + 1) % REGUERO
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == boca or e.bando == de.bando or cadena.has(e) or not e.en_pie() or e.intocable:
			continue
		var d := Vector2(e.global_position.x - b.x, e.global_position.z - b.z)
		if d.length() > RADIO * talla + e.radio or absf(e.global_position.y + 0.9 - b.y) > 1.7:
			continue
		if not _ficha.ahora():
			return
		_toca(e)
		if contagio:
			_ficha.vivo = false
			_fin = 0.0
			return
	if _ido >= _tope:
		_ficha.vivo = false
		_fin = 0.0


func _toca(e: Luchador) -> void:
	cadena[e] = true
	e.recibe(DANO, _va, 0.8)
	Efectos.aro(get_parent(), e.global_position + Vector3.UP * 0.02, 1.25, SiestaMalla.LAVANDA, 0.5, 0.30)
	if e.en_pie():
		SiestaSueno.de_quien(e).contagia(de, quedan, cadena)


func _process(dt: float) -> void:
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	if _fin >= 0.0:
		_fin += dt
	var hay := false
	# de plano a la camara: de canto una O es una raya
	var ojo := global_position - c.global_position
	var mira := atan2(ojo.x, ojo.z)
	var va := _va if suelto else (boca.global_basis.z if is_instance_valid(boca) else Vector3.BACK)
	var quiere := mira + clampf(wrapf(atan2(va.x, va.z) - mira, -PI * 0.5, PI * 0.5), -0.80, 0.80)
	_yaw = quiere if _yaw == INF else lerp_angle(_yaw, quiere, 1.0 - exp(-10.0 * dt))
	var gira := Basis(Vector3.UP, _yaw)
	var k := talla
	if not suelto:
		k *= 0.10 + 0.42 * smoothstep(0.0, 1.0, _crece)
	else:
		k *= lerpf(0.52, 1.0, smoothstep(0.0, 0.30, _t))
	if _fin >= 0.0:
		var u := _fin / 0.22
		k *= maxf(0.0, (1.0 + 0.9 * u) * (1.0 - u))
	# late como una boca: se estira y se ensancha
	var late := sin(_t * 9.0) * (0.09 if suelto else 0.04)
	_grupo.multimesh.set_instance_transform(0, Transform3D(gira * Basis.from_scale(Vector3(1.0 + late, 1.0 - late, 1.0) * k), global_position) if k > 0.001 else SiestaMalla.NADA)
	hay = k > 0.001
	for i in REGUERO:
		if _edades[i] < 0.0:
			continue
		_edades[i] += dt / SECA
		var u := _edades[i]
		if u >= 1.0:
			_edades[i] = -1.0
			_grupo.multimesh.set_instance_transform(i + 1, SiestaMalla.NADA)
			continue
		hay = true
		var r := talla * 0.34 * (1.0 - u * u) * smoothstep(0.0, 0.12, u)
		_grupo.multimesh.set_instance_transform(i + 1, Transform3D(gira * Basis.from_scale(Vector3.ONE * maxf(r, 0.0001)), _sitios[i] + Vector3.UP * (0.22 * sin(u * 5.0 + i))))
	_sombra.visible = suelto and _fin < 0.0
	_sombra.position = Vector3(0.0, 0.03 - global_position.y, 0.0)
	if _fin > 0.22 and not hay:
		queue_free()
