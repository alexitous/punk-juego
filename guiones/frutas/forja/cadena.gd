class_name Cadena
extends MultiMeshInstance3D
## Cadena entre el fondo del canon de un arma y la argolla de lo que lleva atado, en una sola llamada de dibujo.
## Cada copia de la malla son dos eslabones, uno de frente y otro de canto. Cuelgan de la argolla y salen por la boca del
## canon segun se aleja; los ultimos quedan siempre escondidos dentro del arma.

const PASO := 0.10             ## metros de un eslabon al siguiente
const TRAMO := PASO * 2.0      ## lo que ocupa cada pareja
const LARGO := 0.148           ## de cada eslabon, por fuera
const ANCHO := 0.084
const ALAMBRE := 0.012         ## radio del hierro
const PARTES := 3              ## en que se divide cada media vuelta del eslabon
const LADOS := 5
const CABEN := 90              ## parejas: 14 m de tiro y lo que alarga la onda
const LADEO := 0.40            ## radianes: que ninguno quede justo de canto hacia la camara
const OLA := 2.5               ## metros de cresta a cresta
const RECTA := 1.1             ## metros junto a cada extremo en los que la onda se va apagando: ahi siempre esta en su sitio
const SUELO := 0.05            ## altura minima sobre el suelo

static var _eslabones: ArrayMesh

var puntos := PackedVector3Array()     ## centro de cada pareja, empezando por la argolla
var pintura := ShaderMaterial.new()

var _datos := PackedFloat32Array()
# la curva de este fotograma
var _ojo := Vector3.ZERO
var _eje := Vector3.BACK       ## de la argolla hacia el arma
var _lado := Vector3.RIGHT
var _alto := Vector3.UP
var _largo := 1.0
var _tapa := 0.0
var _onda := 0.0
var _comba := 0.0
var _fase := 0.0
var _piso := -INF


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)   # cambia entera cada fotograma: que no la descarte
	if _eslabones == null:
		_eslabones = _hace_eslabones()
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = _eslabones
	m.instance_count = CABEN
	m.visible_instance_count = 0
	multimesh = m
	pintura.shader = load("res://sombreadores/cadena.gdshader")
	material_override = pintura
	_datos.resize(CABEN * 12)


## De `dentro` (el fondo del canon) a `ojo` (la argolla), en coordenadas del mundo. tapa: metros de canon, donde va recta.
## onda: metros que serpentea; comba: metros que cuelga en el centro; fase: la que hace avanzar la onda; piso: altura del suelo
func tiende(dentro: Vector3, ojo: Vector3, tapa := 0.0, onda := 0.0, comba := 0.0, fase := 0.0, piso := -INF) -> void:
	_largo = ojo.distance_to(dentro)
	puntos.clear()
	if _largo < maxf(0.02, tapa):      # la argolla sigue dentro del canon: no hay cadena que ver
		multimesh.visible_instance_count = 0
		return
	_ojo = ojo
	_eje = (dentro - ojo) / _largo
	_lado = _eje.cross(Vector3.UP)
	_lado = _lado.normalized() if _lado.length() > 0.05 else Vector3.RIGHT
	_alto = _lado.cross(_eje)
	_tapa = tapa
	_onda = onda
	_comba = comba
	_fase = fase
	_piso = piso
	if absf(onda) < 0.002 and comba < 0.002:
		_tensa()
	else:
		_floja()
	multimesh.buffer = _datos
	multimesh.visible_instance_count = puntos.size()


func recoge() -> void:
	multimesh.visible_instance_count = 0
	puntos.clear()


## Recta: todas las parejas miran igual
func _tensa() -> void:
	for i in clampi(ceili(_largo / TRAMO), 1, CABEN):
		var p := _ojo + _eje * (TRAMO * (i + 0.5))
		puntos.append(p)
		_pon(i, p, -_eje, _lado)


## Serpentea: avanza a pasos iguales sobre la curva, no sobre la recta, para que el hierro no se estire
func _floja() -> void:
	var s := TRAMO * 0.5
	var salto := TRAMO
	var p := _curva(s)
	puntos.append(p)
	while s < _largo - TRAMO * 0.5 and puntos.size() < CABEN:
		var q := _curva(s + salto)
		salto *= TRAMO / maxf(p.distance_to(q), TRAMO * 0.5)     # se corrige con lo que acaba de medir
		s += salto
		p = _curva(s) if absf(p.distance_to(q) - TRAMO) > 0.004 else q
		puntos.append(p)
	var n := puntos.size()
	for i in n:
		var y := -_eje
		if n > 1:
			# la primera mira justo a la argolla
			y = ((_ojo - puntos[0]) if i == 0 else (puntos[i - 1] - puntos[mini(i + 1, n - 1)])).normalized()
		_pon(i, puntos[i], y, y.cross(-_alto).normalized())


func _curva(s: float) -> Vector3:
	var m := smoothstep(0.0, RECTA, s) * smoothstep(0.0, RECTA, _largo - _tapa - s)
	var a := s * TAU / OLA + _fase
	var u := clampf(s / _largo, 0.0, 1.0)
	var p := _ojo + _eje * s + _lado * (sin(a) * _onda * m) + _alto * (cos(a * 0.83) * _onda * 0.6 * m)
	p.y = maxf(p.y - _comba * 4.0 * u * (1.0 - u) * m, _piso + SUELO)
	return p


## Una pareja en `p`, con el largo hacia `y`
func _pon(i: int, p: Vector3, y: Vector3, x: Vector3) -> void:
	var z := x.cross(y)
	var k := i * 12
	_datos[k] = x.x
	_datos[k + 1] = y.x
	_datos[k + 2] = z.x
	_datos[k + 3] = p.x
	_datos[k + 4] = x.y
	_datos[k + 5] = y.y
	_datos[k + 6] = z.y
	_datos[k + 7] = p.y
	_datos[k + 8] = x.z
	_datos[k + 9] = y.z
	_datos[k + 10] = z.z
	_datos[k + 11] = p.z


## Dos eslabones seguidos a lo largo de Y, girados 90 grados entre si. Cada uno lleva su contorno de tinta en la misma malla
## (UV.x = 1), un casco con las caras al reves que el sombreador engorda
static func _hace_eslabones() -> ArrayMesh:
	var radio := ANCHO * 0.5 - ALAMBRE
	var recto := (LARGO - ANCHO) * 0.5
	var centros := PackedVector3Array()
	var fueras := PackedVector3Array()
	for mitad in 2:
		for k in PARTES + 1:
			var a := PI * mitad + PI * k / PARTES
			var f := Vector3(cos(a), sin(a), 0.0)
			centros.append(f * radio + Vector3(0.0, recto * (1.0 if mitad == 0 else -1.0), 0.0))
			fueras.append(f)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var caras := PackedInt32Array()
	var tramos := centros.size()
	for cual in 2:
		var giro := Basis(Vector3.UP, LADEO + PI * 0.5 * cual)
		var sitio := Vector3(0.0, PASO * (0.5 - cual), 0.0)
		for tinta in 2:
			var base := v.size()
			for i in tramos:
				for k in LADOS:
					var b := TAU * k / LADOS
					var h := fueras[i] * cos(b) + Vector3.BACK * sin(b)
					v.append(giro * (centros[i] + h * ALAMBRE) + sitio)
					n.append(giro * h)
					uv.append(Vector2(tinta, 0.0))
			for i in tramos:
				for k in LADOS:
					var i2 := (i + 1) % tramos
					var k2 := (k + 1) % LADOS
					var q := [base + i * LADOS + k, base + i * LADOS + k2, base + i2 * LADOS + k2, base + i2 * LADOS + k]
					# Godot ve de frente las caras que giran como las agujas del reloj
					var normal := (v[q[1]] - v[q[0]]).cross(v[q[2]] - v[q[0]])
					var horario := normal.dot(n[q[0]] + n[q[2]]) < 0.0
					for o: int in ([0, 1, 2, 0, 2, 3] if horario != (tinta == 1) else [0, 2, 1, 0, 3, 2]):
						caras.append(q[o])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = caras
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
