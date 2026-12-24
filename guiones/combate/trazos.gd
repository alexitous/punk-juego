class_name Trazos
extends MeshInstance3D
## Los trazos que deja en el aire quien corre mucho mas que cualquiera: pinceladas que salen de su cuerpo y se afilan hasta acabar en punta. Una sola malla y un
## solo dibujo, que se rehace mientras corre y se apaga al parar. Se pinta con el sombreador de los personajes, que ya esta compilado.

const DESDE := 1.9                     ## veces Jugador.CORRE a las que empiezan a verse
const DURA := Vector2(0.09, 0.17)      ## segundos de carrera que abarcan, desde que se ven hasta diez veces: de un metro a once
const GRUESO := Vector2(0.010, 0.024)  ## media anchura en lo mas gordo
const BORDE := 0.006                   ## metros de tinta alrededor
const DETRAS := 0.38                   ## metros por detras del centro del cuerpo donde nacen
const COLOR := Color(0.97, 0.95, 0.88)
const TINTA := Color(0.05, 0.04, 0.047)
## De donde sale cada uno, a un lado y de alto, y que parte del camino abarca: si fueran iguales parecerian varas
const SALEN: Array[Vector3] = [Vector3(-0.30, 1.42, 0.62), Vector3(0.33, 1.16, 1.0), Vector3(-0.27, 0.74, 0.86), Vector3(0.24, 0.36, 0.52)]
const PUNTOS := 10

var quien: Jugador

var _malla := ArrayMesh.new()
var _tinte: ShaderMaterial
var _camino := PackedVector3Array()    ## por donde ha pasado, lo ultimo delante
var _cuando := PackedFloat32Array()
var _reloj := 0.0
var _meta := 0.0
var _fuerza := 0.0
var _puntos := PackedVector3Array()
var _normales := PackedVector3Array()
var _pinta := PackedVector2Array()     ## cada mitad de la textura es un color
var _orden := PackedInt32Array()


func _init(j: Jugador) -> void:
	quien = j
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = _malla
	visible = false
	set_process(false)
	var dos := Image.create_empty(2, 1, false, Image.FORMAT_RGBA8)
	dos.set_pixel(0, 0, COLOR)
	dos.set_pixel(1, 0, TINTA)
	_tinte = Aspecto.liso(Color.WHITE, 0.0)
	_tinte.next_pass = null
	_tinte.set_shader_parameter("textura", ImageTexture.create_from_image(dos))
	# por cada punto de cada trazo, los dos bordes de la tinta y los dos del color
	_puntos.resize(SALEN.size() * PUNTOS * 4)
	_normales.resize(_puntos.size())
	for i in _puntos.size():
		_pinta.append(Vector2(0.75 if i % 4 < 2 else 0.25, 0.5))
	for s in SALEN.size():
		for capa in [0, 2]:
			for i in PUNTOS - 1:
				var v: int = (s * PUNTOS + i) * 4 + capa
				_orden.append_array([v, v + 1, v + 4, v + 1, v + 5, v + 4])


## En cada paso: de 0 a 1, cuanto corre de mas
func corre(cuanto: float) -> void:
	_meta = cuanto
	if cuanto > 0.0 and not visible:
		visible = true
		set_process(true)


func _process(dt: float) -> void:
	_reloj += dt
	_fuerza = move_toward(_fuerza, _meta, dt * 5.0)
	var dura := lerpf(DURA.x, DURA.y, _fuerza)
	var sitio := quien.get_global_transform_interpolated().origin
	if _camino.size() > 1 and _camino[0].distance_to(sitio) > 12.0:      # ha aparecido en otro lado
		_camino.clear()
		_cuando.clear()
	if _camino.size() < 2 or _reloj - _cuando[1] > dura / (PUNTOS - 2):
		_camino.insert(0, sitio)
		_cuando.insert(0, _reloj)
	_camino[0] = sitio
	_cuando[0] = _reloj
	while _camino.size() > 2 and (_camino.size() > PUNTOS or _reloj - _cuando[_camino.size() - 2] > dura):
		_camino.remove_at(_camino.size() - 1)
		_cuando.remove_at(_cuando.size() - 1)
	if _fuerza <= 0.0 or (_meta <= 0.0 and _camino[0].distance_to(_camino[_camino.size() - 1]) < 0.3):
		_fuerza = 0.0
		visible = false
		set_process(false)
		_camino.clear()
		_cuando.clear()
		return
	_traza(dura)


func _traza(dura: float) -> void:
	var ojo := get_viewport().get_camera_3d().global_position
	var gordo := lerpf(GRUESO.x, GRUESO.y, _fuerza) * minf(1.0, _fuerza * 5.0)
	var hay := _camino.size()
	var hacia := Vector3.FORWARD
	for i in PUNTOS:
		var k := mini(i, hay - 1)
		var va := _camino[maxi(k - 1, 0)] - _camino[mini(k + 1, hay - 1)]
		va.y = 0.0
		if va.length_squared() > 0.0001:
			hacia = va.normalized()
		var lado := hacia.cross(Vector3.UP)
		var parte := float(k) / maxi(1, hay - 1)
		var sitio := _camino[k] - (hacia * minf(DETRAS, _camino[0].distance_to(_camino[1]) * 0.9) if k == 0 and hay > 1 else Vector3.ZERO)
		for s in SALEN.size():
			var suya := parte / SALEN[s].z      # acaban siempre en punta
			var ancho := gordo * minf(1.0, 0.25 + suya * 4.0) * maxf(0.0, 1.0 - suya)
			var c := sitio + lado * SALEN[s].x + Vector3.UP * SALEN[s].y
			var mira := (ojo - c).normalized()
			var a := hacia.cross(mira)
			a = a.normalized() if a.length_squared() > 0.000001 else lado
			var v := (s * PUNTOS + i) * 4
			var tinta := a * (ancho + BORDE * minf(1.0, ancho * 200.0))
			var detras := c - mira * 0.03
			_puntos[v] = detras - tinta
			_puntos[v + 1] = detras + tinta
			_puntos[v + 2] = c - a * ancho
			_puntos[v + 3] = c + a * ancho
			for n in 4:
				_normales[v + n] = mira
	var trozos := []
	trozos.resize(Mesh.ARRAY_MAX)
	trozos[Mesh.ARRAY_VERTEX] = _puntos
	trozos[Mesh.ARRAY_NORMAL] = _normales
	trozos[Mesh.ARRAY_TEX_UV] = _pinta
	trozos[Mesh.ARRAY_INDEX] = _orden
	_malla.clear_surfaces()
	_malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, trozos)
	_malla.surface_set_material(0, _tinte)
