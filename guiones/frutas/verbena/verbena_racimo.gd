class_name VerbenaRacimo
extends Node3D
## Cinco globos con sus hilos. Se hinchan de uno en uno, tiran de la mano de quien los lleva, se pinchan y, al soltarlos, se van:
## unos suben tan tranquilos y otros se desinflan dando bandazos. Dos llamadas de dibujo.

const CUANTOS := 5
const TALLA := 0.37              ## el globo mide 2,27 veces esto
const HINCHA := 0.12             ## segundos que tarda cada uno...
const CADA := 0.065              ## ...y los que pasan entre uno y otro
const VUELA := 2.2               ## segundos que se ven despues de soltarlos
const SITIOS: Array[Vector3] = [Vector3(0.0, 1.12, 0.0), Vector3(0.52, 0.80, 0.12), Vector3(-0.52, 0.84, 0.10), Vector3(0.27, 0.62, -0.42), Vector3(-0.29, 0.66, -0.40)]
const TONOS: Array[Color] = [Color(0.86, 0.15, 0.47), Color(1.0, 0.80, 0.18), Color(0.10, 0.64, 0.66), Color(0.98, 0.45, 0.18), Color(0.55, 0.28, 0.72)]

var cuerpo: VerbenaCuerpo        ## de quien es la mano que los lleva
var quedan := CUANTOS
var suelto := false

var _t := 0.0
var _libre := 0.0                ## segundos desde que los solto
var _p: Array[Vector3] = []
var _va: Array[Vector3] = []
var _talla: Array[float] = []    ## negativa: pinchado
var _mano := Vector3.ZERO
var _globos: MultiMeshInstance3D
var _hilos: MultiMeshInstance3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	_globos = VerbenaPiezas.varias("globo", CUANTOS)
	_hilos = VerbenaPiezas.varias("hilo", CUANTOS)
	add_child(_globos)
	add_child(_hilos)
	_mano = global_position
	for i in CUANTOS:
		_globos.multimesh.set_instance_color(i, TONOS[i])
		_p.append(_mano + SITIOS[i] * 0.3)
		_va.append(Vector3.ZERO)
		_talla.append(0.0)
	global_transform = Transform3D()
	_pinta(0.0)


static func muestra(padre: Node3D) -> void:
	for c: String in ["globo", "hilo"]:
		var m := VerbenaPiezas.varias(c, 1)
		m.multimesh.set_instance_transform(0, Transform3D())
		padre.add_child(m)


## Le pinchan uno, el mas alto que quede
func pincha() -> void:
	Sonido.toca("verbena_pincha", global_position)
	for i in CUANTOS:
		if _talla[i] >= 0.0:
			_talla[i] = -1.0
			quedan -= 1
			var p := _p[i] + Vector3.UP * TALLA * 1.2
			Efectos.chispas(get_parent(), p, Vector3.UP, TONOS[i], 12)
			VerbenaPapeles.lanza(get_parent(), p, Vector3.UP, 7, 4.0, 1.7, 1.2, 0.8)
			for k in CUANTOS:   # los demas se llevan el susto
				_va[k] += (_p[k] - p).normalized() * 3.0
			return


## Los suelta: ya van por su cuenta
func suelta() -> void:
	if suelto:
		return
	suelto = true
	for i in CUANTOS:
		_va[i] = Vector3(randf_range(-0.8, 0.8), randf_range(1.5, 2.6), randf_range(-0.8, 0.8))


func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	_t += dt
	if suelto:
		_libre += dt
		if _libre >= VUELA or quedan <= 0:
			queue_free()
			return
	elif not is_instance_valid(cuerpo):
		suelta()
	else:
		_mano = cuerpo.mano
	_pinta(dt)


func _pinta(dt: float) -> void:
	for i in CUANTOS:
		var infla := clampf((_t - CADA * i) / HINCHA, 0.0, 1.0)
		var talla := infla * (1.0 + 0.35 * sin(infla * PI))
		if _talla[i] < 0.0:
			_globos.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), _p[i]))
			_hilos.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), _p[i]))
			continue
		var arriba := Vector3.UP
		if suelto:
			if i % 2 == 1:   # se desinfla dando bandazos
				var g := _libre * 15.0 + i * 2.0
				_va[i] = Vector3(sin(g) * 6.5, 2.0 + cos(g * 1.3) * 4.0, cos(g * 0.8) * 6.5)
				talla *= 1.0 - 0.9 * clampf(_libre / 1.3, 0.0, 1.0)
				arriba = _va[i].normalized()
				if _libre > 1.3:
					talla = 0.0001
			else:
				_va[i].y = minf(_va[i].y + 3.0 * dt, 5.0)
				talla *= 1.0 - smoothstep(VUELA - 0.35, VUELA, _libre)
			_p[i] += _va[i] * dt
		else:
			var meta := _mano + SITIOS[i] * lerpf(0.35, 1.0, infla) + Vector3(sin(_t * 2.3 + i * 1.7), 0.5 * sin(_t * 3.1 + i), cos(_t * 1.9 + i * 2.1)) * 0.07
			_va[i] += ((meta - _p[i]) * 110.0 - _va[i] * 11.0) * dt
			_p[i] += _va[i] * dt
			arriba = (_p[i] - _mano + Vector3.UP * 0.5).normalized()
		var x := arriba.cross(Vector3.BACK).normalized()
		_globos.multimesh.set_instance_transform(i, Transform3D(Basis(x, arriba, x.cross(arriba)) * Basis.from_scale(Vector3.ONE * maxf(TALLA * talla, 0.0001)), _p[i]))
		var pie := _p[i] - arriba * 0.75 if suelto else _mano
		var d := _p[i] - pie
		var largo := maxf(d.length(), 0.01)
		var u := d / largo
		var l := u.cross(Vector3.BACK)
		l = l.normalized() if l.length() > 0.01 else Vector3.RIGHT
		_hilos.multimesh.set_instance_transform(i, Transform3D(Basis(l * 0.007, u * largo, l.cross(u) * 0.007), pie))
