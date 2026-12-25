class_name Bisagra
extends Node3D
## La Bisagra: el paso entre el Mar de Nacar y el Mar de Cobre. Dos corrientes van juntas y al reves, una a cada lado de la raya donde se tocan los dos mares, y en la raya
## hay un remolino cada DIENTE metros. Se cruza dejandose llevar por la de tu lado y cambiando a la otra por un hueco entre dos remolinos.
## Todo se cuenta en dos medidas: u, los metros que se ha pasado de la raya (negativos en Nacar, positivos en Cobre), y v, los que se va a lo largo de ella (hacia el sur).
## La raya es un arco alrededor del centro del Mar de Cobre; mar_agua.gdshader hace la misma cuenta. Sus hijos van en metros del mundo, como los de IslasMar.

const ID := "bisagra"
const P := Vector2(7063.0, 5729.0)      ## mundo.json, pasos.bisagra: punto...
const MEDIO := 300.0                    ## ...y la mitad de lo ancho de su canal
const C := Vector2(11700.0, 5600.0)     ## el centro del Mar de Cobre
const RIO := 84.0              ## metros de ancho de cada corriente
const CORRE := 11.0            ## metros por segundo en su centro
const DIENTE := 84.0           ## de remolino a remolino
const REMOLINO := 20.0         ## radio de cada uno
const DIENTES := 3             ## a cada lado del hueco de en medio
const FIN := 225.0             ## metros a lo largo a los que la corriente se abre y te suelta en tu mar
const CERCA := 420.0           ## de P: mas lejos no hay corriente que valga
## Por donde lo lleva el barco cuando va solo, en (u, v), de Nacar a Cobre. De vuelta, el mismo girado media vuelta
const CAMINO := [Vector2(-210.0, -190.0), Vector2(-100.0, -172.0), Vector2(-52.0, -120.0), Vector2(-38.0, -52.0), Vector2(-20.0, -8.0), Vector2(0.0, 4.0), Vector2(26.0, 2.0), Vector2(42.0, -30.0), Vector2(52.0, -110.0), Vector2(100.0, -172.0), Vector2(210.0, -190.0)]

const BRUMAS := [0xffc2d2, 0xffd9b0, 0xd9c8fb, 0xffb994, 0xbfeedd, 0xf7c3e6]
const SE_VE := 3400.0          ## de P: mas lejos no se dibujan sus rocas ni su bruma

var abierta := false           ## tiene las tres llaves
var cadena := true             ## Fuerte Cerrojo la tiene echada
var _cosas := Node3D.new()     ## lo que solo se ve de cerca
var _vapor: ShaderMaterial

static var R := P.distance_to(C)
static var E := (C - P).normalized()          ## hacia el Mar de Cobre
static var N := Vector2(-E.y, E.x)            ## a lo largo de la raya


func _init(llaves: Array) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	abierta = se_puede(llaves)
	cadena = not llaves.has("fuerte_cerrojo")


## Lo que se ve: los bajios de El Lomo, con su hueco; las rocas rojas y los dos pilares del canal; la cadena, si esta echada; y la bruma que sale de los remolinos
func monta(agua: AguaMar, mat: ShaderMaterial) -> void:
	_vapor = vapor()
	add_child(_cosas)
	_cuelga(self, _bajios(), agua.hermano())
	var t := TallerMar.new()
	_rocas(t)
	if cadena:
		_echa_la_cadena(t)
	_cuelga(_cosas, t.malla(mat), mat)
	var b := _cuelga(_cosas, _motas(), _vapor)
	b.custom_aabb = AABB(Vector3(P.x - 140.0, -20.0, P.y - 380.0), Vector3(280.0, 190.0, 760.0))


## Cada cuadro, desde Mar
func sigue(p: Vector2, reloj: float) -> void:
	_cosas.visible = cerca(p, SE_VE)
	if _cosas.visible:
		_vapor.set_shader_parameter("t", reloj)


static func se_puede(llaves: Array) -> bool:
	return Carta.paso(ID)["llaves"].all(func(id: String) -> bool: return llaves.has(id))


# ---------------------------------------------------------------- medidas

static func uv(p: Vector2) -> Vector2:
	return Vector2(R - p.distance_to(C), (p - P).dot(N))


static func mundo(q: Vector2) -> Vector2:
	var r := R - q.x
	return C - E * sqrt(r * r - q.y * q.y) + N * q.y


static func cerca(p: Vector2, metros := CERCA) -> bool:
	return p.distance_squared_to(P) < metros * metros


## En el paso o a la puerta: desde ahi ya se sabe por donde ir (camino)
static func dentro(q: Vector2) -> bool:
	return absf(q.x) < 235.0 and absf(q.y) < MEDIO


## El trozo de canal que se navega desde ese mar. Cerrada, hasta la raya; abierta, un poco mas alla, que es donde se cambia de mar
func canal(zona: int) -> PackedVector2Array:
	var s := -1.0 if zona == 0 else 1.0
	var r := PackedVector2Array()
	var hasta := -30.0 if abierta else 6.0
	for q: Array in [[230.0, -1.0], [hasta, -1.0], [hasta, 0.0], [hasta, 1.0], [230.0, 1.0]]:
		r.append(mundo(Vector2(s * float(q[0]), float(q[1]) * (MEDIO - 50.0))))
	return r


# ---------------------------------------------------------------- el agua que empuja

## A que v cae el remolino mas cercano
static func remolino(v: float) -> float:
	return clampf((floorf(v / DIENTE) + 0.5) * DIENTE, -(DIENTES - 0.5) * DIENTE, (DIENTES - 0.5) * DIENTE)


## [a donde lleva el agua en ese punto, en metros por segundo; cuanto zarandea, de 0 a 1; y lo que hace girar, en radianes por segundo]
func corriente(p: Vector2) -> Array:
	if not cerca(p):
		return [Vector2.ZERO, 0.0, 0.0]
	var q := uv(p)
	var a := absf(q.x)
	var s := signf(q.x) if q.x != 0.0 else 1.0
	var e := (C - p).normalized()
	var n := Vector2(-e.y, e.x)
	var abajo := -s * q.y      # lo que lleva recorrido con la corriente: crece aguas abajo
	var largo := 1.0 - smoothstep(FIN - 60.0, FIN + 60.0, absf(q.y))
	# el rio: mas fuerte en su centro, quieto en la raya y en su orilla
	var w := smoothstep(2.0, 20.0, a) * (1.0 - smoothstep(RIO * 0.72, RIO, a)) * largo
	var r := n * (-s * CORRE * w)
	# aguas abajo del todo se abre y devuelve a quien no ha cambiado
	r += e * (s * 9.0 * smoothstep(FIN - 90.0, FIN - 10.0, abajo) * (1.0 - smoothstep(RIO, RIO * 1.7, a)))
	var zarandea := 0.0
	var vuelta := 0.0
	# los remolinos: dan la vuelta con las dos corrientes y echan a quien se les arrima por donde ha venido
	var c := Vector2(0.0, remolino(q.y))
	var d := q - c
	var lejos := d.length()
	if lejos < REMOLINO * 1.5:
		var k := 1.0 - smoothstep(REMOLINO * 0.55, REMOLINO * 1.5, lejos)
		var va := d / maxf(lejos, 0.1)
		r += (e * va.y - n * va.x) * (7.0 * k)      # gira como las corrientes que lo rozan: por Nacar baja y por Cobre sube
		r += (e * (va.x + s * 0.7) + n * va.y * 0.6) * (38.0 * pow(1.0 - minf(lejos / (REMOLINO * 1.25), 1.0), 0.8))
		zarandea = k
		vuelta = 2.6 * k * k
	# cerrada, la raya entera devuelve
	if not abierta:
		var k := 1.0 - smoothstep(8.0, 40.0, a)
		r += e * (s * 32.0 * k * k)
		zarandea = maxf(zarandea, k)
	return [r, zarandea, vuelta]


# ---------------------------------------------------------------- por donde se cruza solo

## Los puntos que quedan para cruzar desde ahi hasta el otro mar, en metros del mundo. hacia: a que mar va
static func camino(p: Vector2, hacia: int) -> PackedVector2Array:
	var gira := 1.0 if hacia == 1 else -1.0      # de vuelta es el mismo camino con las dos medidas cambiadas de signo
	var q := uv(p) * gira
	var r := PackedVector2Array([p])
	var desde := 0
	if q.x > 0.0:      # ya ha cambiado de corriente
		desde = 6
		while desde < CAMINO.size() - 1 and (CAMINO[desde].x < q.x + 5.0 or CAMINO[desde].y > q.y + 12.0):
			desde += 1
	elif q.y > -8.0:      # se le ha pasado el hueco: se sale de la corriente y vuelve a empezar
		if q.x > -RIO - 25.0:
			r.append(mundo(Vector2(-RIO - 40.0, q.y) * gira))
		r.append(mundo(Vector2(-RIO - 40.0, -120.0) * gira))
		desde = 2
	else:      # aun llega al hueco
		desde = 1
		while desde < 4 and (CAMINO[desde].y < q.y + 14.0 or CAMINO[desde].x < q.x - 30.0):
			desde += 1
	for i in range(desde, CAMINO.size()):
		r.append(mundo(CAMINO[i] * gira))
	return r


## Donde empieza (o donde acaba) el paso visto desde ese mar
static func puerta(zona: int, entrando := true) -> Vector2:
	if zona == 0:
		return mundo(CAMINO[0] if entrando else -CAMINO[-1])
	return mundo(-CAMINO[0] if entrando else CAMINO[-1])


# ---------------------------------------------------------------- lo que se ve

static func _cuelga(donde: Node3D, malla: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	donde.add_child(m)
	return m


static func vapor() -> ShaderMaterial:
	var r := ShaderMaterial.new()
	r.shader = load("res://sombreadores/mar_bruma.gdshader")
	r.set_shader_parameter("ondas", load("res://mar/ondas.png"))
	return r


## Si ese tramo del borde de un mar es El Lomo, que es de los dos y se dibuja aqui
static func es_lomo(p: Vector2) -> bool:
	var l: Array = CartaDatos.FRONTERAS[0]["linea"]
	for i in range(0, l.size(), 2):
		if absf(l[i] - p.x) < 2.0 and absf(l[i + 1] - p.y) < 2.0:
			return true
	return false


## El Lomo: una franja de agua clara de punta a punta de la frontera, menos en el canal
static func _bajios() -> ArrayMesh:
	var o := TallerMar.new()
	var linea := IslasMar.poligono(CartaDatos.FRONTERAS[0]["linea"])
	var p := PackedVector2Array()      # mas menudo cerca del paso, que ahi se abre
	for i in linea.size() - 1:
		var n := maxi(1, ceili(linea[i].distance_to(linea[i + 1]) / 30.0)) if cerca(linea[i], 900.0) else 1
		for k in n:
			p.append(linea[i].lerp(linea[i + 1], float(k) / n))
	p.append(linea[-1])
	var anchos := [-IslasMar.SOMERA * 1.6, -40.0, 40.0, IslasMar.SOMERA * 1.6]
	var tonos := [0.0, 0.62, 0.62, 0.0]
	for i in p.size() - 1:
		var q := [p[i], p[i + 1]]
		var fuera := []
		var tapa := []
		for j in 2:
			var a := p[maxi(0, i + j - 1)]
			var b := p[mini(p.size() - 1, i + j + 1)]
			fuera.append((b - a).normalized().orthogonal())
			tapa.append(smoothstep(MEDIO - 50.0, MEDIO + 40.0, absf(uv(q[j]).y)) if cerca(q[j], 900.0) else 1.0)
		for k in 3:
			var v := func(j: int, n: int) -> Vector3:
				var w: Vector2 = q[j] + fuera[j] * float(anchos[n])
				return Vector3(w.x, 0.0, w.y)
			for j in 2:      # el tono cambia tambien a lo largo: cada mitad, el de su punta
				var c: Vector3 = (v.call(0, k) + v.call(1, k)) * 0.5
				var d: Vector3 = (v.call(0, k + 1) + v.call(1, k + 1)) * 0.5
				if tapa[j] > 0.02:
					o.tira(v.call(j, k), c, d, v.call(j, k + 1), Color(tonos[k] * tapa[j], 1, 0), Color(tonos[k + 1] * tapa[j], 1, 0))
	return o.malla(null)


## Rocas rojas a los dos lados del canal y, en sus dos puntas, un pilar con su argolla: de lejos dicen donde esta la puerta
static func _rocas(t: TallerMar) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 21
	var claro := TallerMar.color(0xe2aa80)
	var rojo := TallerMar.color(0xc9826a)
	for lado: float in [-1.0, 1.0]:
		var v := MEDIO + 34.0
		while v < 1150.0:
			var c := mundo(Vector2(r.randf_range(-52.0, 52.0), v * lado))
			var h := r.randf_range(2.5, 11.0) * (1.0 if v < 700.0 else 0.7)
			var g := h * r.randf_range(0.8, 1.3)
			t.m = Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(c.x, 0.0, c.y))
			t.torno(PackedFloat32Array([-1.5, 0.0, g * 1.15, h * 0.35, 0.2 * g, g * 0.92, h * 0.7, 0.1 * g, g * 0.74, h, 0.15 * g, g * 0.30]), r.randf_range(0.6, 0.9), rojo.lerp(claro, r.randf()), 0.6, 6)
			v += r.randf_range(24.0, 60.0)
		var b := mundo(Vector2(0.0, (MEDIO + 6.0) * lado))
		t.m = Transform3D(Basis(Vector3.UP, 0.4 * lado), Vector3(b.x, 0.0, b.y))
		for q: Array in [[[-2.0, 0.0, 27.0, 4.0, 0.0, 23.0, 7.0, 1.0, 20.0], rojo], [[7.0, 1.0, 17.0, 15.0, 0.0, 14.5, 17.0, 0.0, 15.5], claro], [[17.0, 0.0, 15.5, 25.0, -1.0, 11.0, 27.0, -1.0, 12.5], rojo], [[27.0, -1.0, 12.5, 36.0, 0.5, 8.5, 38.0, 0.5, 9.5], claro], [[38.0, 0.5, 9.5, 44.0, 1.0, 6.0, 45.5, 1.0, 2.0], rojo]]:
			t.torno(PackedFloat32Array(q[0]), 0.86, q[1], 0.7, 9)
		t.palo(Vector3(1.0, 45.0, 0.0), Vector3(1.0, 60.0, 0.0), 0.35, TallerMar.color(0x966c5a))
		for s: int in 2:
			var f := [Vector3(1.2, 59.5, 0.0), Vector3(1.2, 53.0, 0.0), Vector3(12.0, 54.6, 1.5), Vector3(12.0, 58.0, 1.5)]
			if s == 1:
				f.reverse()
			t.cara(f[0], f[1], f[2], f[3], TallerMar.color(0xf8a9ba if lado < 0.0 else 0xf0a066), 0.6)
	t.m = Transform3D.IDENTITY


## De pilar a pilar por encima de la raya, colgando entre boya y boya
static func _echa_la_cadena(t: TallerMar) -> void:
	var hierro := TallerMar.color(0x6b6f8c)
	var blanco := TallerMar.color(0xfff6ea)
	var coral := TallerMar.color(0xe9695f)
	var cada := 27.0
	var n := roundi((MEDIO * 2.0 - 40.0) / cada)
	var boya := func(i: int) -> Vector3:
		var q := mundo(Vector2(-7.0 + 3.0 * sin(i * 2.3), (float(i) / n - 0.5) * (MEDIO * 2.0 - 40.0)))
		return Vector3(q.x, 0.0, q.y)
	for i in n + 1:
		var c: Vector3 = boya.call(i)
		t.m = Transform3D(Basis(Vector3.UP, i * 1.1) * Basis(Vector3.BACK, 0.12 * sin(i * 1.7)), c)
		t.torno(PackedFloat32Array([-1.2, 0.0, 1.5, 0.35, 0.0, 2.3]), 1.0, coral, 0.6, 9)
		t.torno(PackedFloat32Array([0.35, 0.0, 2.3, 1.25, 0.0, 1.9]), 1.0, blanco, 0.6, 9)
		t.torno(PackedFloat32Array([1.25, 0.0, 1.9, 2.3, 0.0, 0.7, 2.5, 0.0, 0.7]), 1.0, coral, 0.6, 9)
		t.torno(PackedFloat32Array([2.5, 0.0, 0.26, 3.4, 0.0, 0.26, 3.5, 0.0, 0.62, 4.1, 0.0, 0.62, 4.4, 0.0, 0.1]), 1.0, TallerMar.color(0xffe896), 0.5, 6)
	t.m = Transform3D.IDENTITY
	for i in n:
		var a: Vector3 = (boya.call(i) as Vector3) + Vector3.UP * 1.5
		var b: Vector3 = (boya.call(i + 1) as Vector3) + Vector3.UP * 1.5
		for k in 9:      # eslabones, uno de pie y otro tumbado
			var u0 := k / 9.0
			var u1 := (k + 1.0) / 9.0
			var p0 := a.lerp(b, u0) - Vector3.UP * 5.2 * u0 * (1.0 - u0)
			var p1 := a.lerp(b, u1) - Vector3.UP * 5.2 * u1 * (1.0 - u1)
			t.palo(p0, p1, 0.34 if k % 2 else 0.22, hierro if k % 2 else hierro.lightened(0.18))


## La bruma: una columna de un color en cada remolino, alta para que se vea de lejos, y un banco bajo a cada punta
static func _motas() -> ArrayMesh:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var l := PackedVector2Array()
	var q := PackedInt32Array()
	var r := RandomNumberGenerator.new()
	r.seed = 8
	var pon := func(d: Vector2, y: float, sube: float, mide: float, espesa: float, cual: int, turno: float) -> void:
		var p := mundo(d)
		var tono := TallerMar.color(BRUMAS[cual]).lerp(TallerMar.color(BRUMAS[(cual + 1) % BRUMAS.size()]), r.randf() * 0.45)
		tono.a = espesa
		var i := v.size()
		for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(Vector3(p.x, y, p.y))
			c.append(tono)
			u.append(e)
			l.append(Vector2(roundf(sube) * 100.0 + mide, turno))
		q.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	for k in DIENTES * 2:
		for i in 12:
			pon.call(Vector2(r.randf_range(-5.0, 5.0), (k - DIENTES + 0.5) * DIENTE + r.randf_range(-6.0, 6.0)), 2.0, r.randf_range(66.0, 92.0), r.randf_range(13.0, 21.0), 0.94, k % BRUMAS.size(), (i + r.randf() * 0.6) / 12.0)
	for i in 12:      # y al pie de los pilares
		pon.call(Vector2(r.randf_range(-16.0, 16.0), (248.0 + 9.0 * (i / 2)) * (1.0 if i % 2 else -1.0)), 0.0, r.randf_range(6.0, 16.0), r.randf_range(12.0, 19.0), 0.66, r.randi() % BRUMAS.size(), r.randf())
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_TEX_UV2] = l
	a[Mesh.ARRAY_INDEX] = q
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
