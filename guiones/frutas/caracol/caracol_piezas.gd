class_name CaracolPiezas
extends RefCounted
## Las mallas de la fruta Caracol: la concha de caramelo, el caracol entero (el de carreras, con su dorsal, y el gigante), los cuernos y el pegote. Una vez cada una.

const CARAMELO := Color(0.80, 0.46, 0.20)
const CREMA := Color(0.99, 0.91, 0.74)
const CUERPO := Color(0.97, 0.80, 0.62)
const BABA := Color(0.71, 0.86, 0.38)
const BABA_OSCURA := Color(0.45, 0.63, 0.20)
const BABA_CLARA := Color(0.93, 0.99, 0.74)
const OJO := Color(0.99, 0.98, 0.94)
const NEGRO := Color(0.10, 0.08, 0.09)
const HONDO := Color(0.36, 0.18, 0.11)

## De XY, con el frente en +X, a mirar hacia +Z
const DE_FRENTE := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))


## La caracola, de radio 1: cada vuelta toca a la de dentro y es algo mas del doble. Va en XY con el frente en +X, y acaba abajo, en una boca que se abre hacia delante.
## Por cada lado lleva un cordon de crema que sigue la espiral: es lo que hace que se lea de lejos
static func _concha(m: ComunMalla, donde: Transform3D, tramos: int, caras: int) -> void:
	const VUELTAS := 2.29         ## acaba a 285 grados
	const CRECE := 2.25
	const GORDO := 0.41           ## el tubo, en partes de lo que dista del centro
	const ANCHA := 1.30           ## y de ancho, algo mas
	var g := donde * Transform3D(DE_FRENTE * Basis.from_scale(Vector3(1.0, 1.0, ANCHA)), Vector3.ZERO)
	var fuera := 1.0 / (1.0 + GORDO)
	var c := PackedVector3Array()
	var r := PackedFloat32Array()
	for i in tramos + 1:
		var falta := VUELTAS * (1.0 - float(i) / tramos)
		var d := fuera * pow(CRECE, -falta)
		var a := TAU * (0.7917 - falta)
		c.append(Vector3(cos(a), sin(a), 0.0) * d)
		r.append(d * GORDO)
	var va := Vector3(0.966, 0.259, 0.0)
	c.append(c[tramos] + va * 0.20)
	r.append(r[tramos] * 1.10)
	m.pinta(CARAMELO, ComunMalla.PULIDO)
	m.tubo(c, r, caras, g)
	m.pinta(CREMA)
	for s: float in [-1.0, 1.0]:
		var l := PackedVector3Array()
		var q := PackedFloat32Array()
		for i in range(tramos / 4, tramos + 1, 1 if caras > 8 else 2):
			l.append(c[i] + Vector3(0.0, 0.0, s * r[i] * 0.90))
			q.append(r[i] * 0.26)
		m.tubo(l, q, 4 if caras > 8 else 3, g)
	var boca := g * Transform3D(Basis(va.cross(Vector3.BACK), va, Vector3.BACK), c[tramos + 1])
	m.torno(PackedVector2Array([Vector2(r[tramos + 1] * 0.90, -0.05), Vector2(r[tramos + 1] * 1.20, -0.03), Vector2(r[tramos + 1] * 1.20, 0.06), Vector2(r[tramos + 1] * 0.86, 0.07)]), boca, caras + 3)
	m.pinta(HONDO)
	m.torno(PackedVector2Array([Vector2(r[tramos + 1] * 0.92, 0.05), Vector2(0.0, 0.055)]), boca, caras + 3)


static func concha() -> ArrayMesh:
	return ComunMalla.una("caracol_concha", func() -> ArrayMesh:
		var m := ComunMalla.new()
		_concha(m, Transform3D(), 38, 11)
		return m.malla())


## Un ojo en la punta de su cuerno, con el parpado a medio cerrar: nada le corre prisa
static func _cuerno(m: ComunMalla, de: Vector3, a: Vector3, r: float, ojo: float, caras := 6) -> void:
	m.pinta(CUERPO)
	m.tubo(PackedVector3Array([de, de.lerp(a, 0.5) + Vector3(0, 0, -0.10) * de.distance_to(a), a]), PackedFloat32Array([r * 1.25, r, r * 0.9]), caras)
	m.pinta(OJO, ComunMalla.PULIDO)
	m.bola(ojo, Transform3D(Basis(), a), caras + 3, caras)
	m.pinta(NEGRO)
	var mira := Basis(Vector3.UP, 0.92 * signf(a.x))      # algo hacia fuera: asi se le ve la pupila de frente y de lado
	m.bola(ojo * 0.46, Transform3D(mira * Basis.from_scale(Vector3(1.0, 1.0, 0.30)), a + mira * Vector3(0.0, -0.12, 0.95) * ojo), caras + 1, 4)
	m.pinta(CUERPO.darkened(0.10))
	var p := PackedVector2Array()
	for i in 4:
		var u := PI * 0.5 * i / 3.0
		p.append(Vector2(cos(u), sin(u)) * ojo * 1.12)
	m.torno(p, Transform3D(Basis(Vector3.RIGHT, 0.12), a), caras + 3)


static func _punto(m: ComunMalla, donde: Transform3D, r: float) -> void:
	var o := PackedVector2Array()
	for i in 8:
		o.append(Vector2.from_angle(TAU * i / 8.0) * r)
	m.calca(o, donde)


## Un caracol de 1,3 m de largo: los pies en el origen, mirando a +Z. dorsal: 0, sin el
static func _caracol(m: ComunMalla, dorsal: int, caras: int) -> void:
	m.pinta(CUERPO)
	var c := PackedVector3Array([Vector3(0, 0.03, -0.72), Vector3(0, 0.07, -0.46), Vector3(0, 0.105, -0.12), Vector3(0, 0.115, 0.20), Vector3(0, 0.17, 0.40), Vector3(0, 0.33, 0.50), Vector3(0, 0.45, 0.55), Vector3(0, 0.50, 0.64)])
	m.tubo(c, PackedFloat32Array([0.02, 0.085, 0.135, 0.145, 0.135, 0.115, 0.13, 0.06]), caras)
	m.pinta(BABA)
	m.caja(Vector3(0.34, 0.04, 1.06), ComunMalla.en(Vector3(0, 0.02, -0.10)), 0.015)
	for s: float in [-1.0, 1.0]:
		_cuerno(m, Vector3(s * 0.055, 0.53, 0.55), Vector3(s * 0.165, 0.99, 0.62), 0.032, 0.092, maxi(5, caras - 3))
	_concha(m, ComunMalla.en(Vector3(0, 0.62, -0.14), Vector3(-8, 0, 0), Vector3.ONE * 0.52), 18 if caras < 10 else 34, caras)
	if dorsal <= 0:
		return
	# el dorsal, a la espalda, que es por donde se le ve correr
	var g := ComunMalla.en(Vector3(0, 0.72, -0.575), Vector3(-12, 180, 0))
	m.pinta(OJO)
	m.caja(Vector3(0.42, 0.34, 0.03), g, 0.0)
	m.pinta(NEGRO)
	for i in dorsal:
		_punto(m, g * Transform3D(Basis(), Vector3((i - (dorsal - 1) * 0.5) * 0.13, 0.0, 0.019)), 0.052)


static func corredor(dorsal: int) -> ArrayMesh:
	return ComunMalla.una("caracol_corredor%d" % dorsal, func() -> ArrayMesh:
		var m := ComunMalla.new()
		_caracol(m, dorsal, 6)
		return m.malla())


static func gigante() -> ArrayMesh:
	return ComunMalla.una("caracol_gigante", func() -> ArrayMesh:
		var m := ComunMalla.new()
		_caracol(m, 0, 11)
		return m.malla())


## Los dos cuernos, para la cabeza de quien repta: +Y hacia la coronilla y +Z hacia la cara
static func cuernos() -> ArrayMesh:
	return ComunMalla.una("caracol_cuernos", func() -> ArrayMesh:
		var m := ComunMalla.new()
		for s: float in [-1.0, 1.0]:
			_cuerno(m, Vector3(s * 0.07, 0.12, 0.05), Vector3(s * 0.20, 0.46, 0.13), 0.030, 0.085, 7)
		return m.malla())


## Los ojos que asoman por la boca de la concha
static func ojos() -> ArrayMesh:
	return ComunMalla.una("caracol_ojos", func() -> ArrayMesh:
		var m := ComunMalla.new()
		for s: float in [-1.0, 1.0]:
			_cuerno(m, Vector3(s * 0.10, -0.10, -0.25), Vector3(s * 0.17, 0.10, 0.16), 0.045, 0.125, 7)
		return m.malla())


static func pegote() -> ArrayMesh:
	return ComunMalla.una("caracol_pegote", func() -> ArrayMesh:
		var m := ComunMalla.new()
		m.pinta(BABA, ComunMalla.PULIDO)
		m.bola(0.23, Transform3D(), 14, 9)
		m.bola(0.13, Transform3D(Basis(), Vector3(0.06, 0.09, -0.24)), 10, 7)
		m.bola(0.08, Transform3D(Basis(), Vector3(-0.05, 0.05, -0.44)), 8, 6)
		return m.malla())


## La misma baba, ya pegada: chorrea
static func plasta() -> ArrayMesh:
	return ComunMalla.una("caracol_plasta", func() -> ArrayMesh:
		var m := ComunMalla.new()
		m.pinta(BABA, ComunMalla.PULIDO)
		for q: Array in [[0.0, 0.0, 0.25, 0.23], [-0.20, 0.10, 0.12, 0.11], [0.21, 0.09, 0.13, 0.12], [-0.17, -0.14, 0.11, 0.13], [0.06, 0.20, 0.12, 0.10], [0.15, -0.20, 0.065, 0.20], [-0.05, -0.30, 0.060, 0.17], [0.31, 0.24, 0.045, 0.045], [-0.33, -0.04, 0.05, 0.05]]:
			m.bola(1.0, Transform3D(Basis.from_scale(Vector3(q[2], q[3], 0.09)), Vector3(q[0], q[1], 0.0)), 9, 5)
		return m.malla())


static func muestra(padre: Node3D) -> void:
	for m: ArrayMesh in [corredor(1), corredor(2), corredor(3), gigante(), concha(), cuernos(), ojos(), pegote(), plasta()]:
		padre.add_child(ComunMalla.pieza(m))


static func calado(activa: bool) -> Color:
	return FrutaCaracol.FICHA[2] if activa else FrutaCaracol.FICHA[1]


static func dibuja_espiral(l: CanvasItem, c: Vector2, r: float, col: Color, hueco: Color) -> void:
	l.draw_circle(c, r, col)
	var p := PackedVector2Array()
	for i in 34:
		var u := i / 33.0
		p.append(c + Vector2.from_angle(TAU * 2.0 * u + 0.6) * r * (0.10 + 0.74 * u))
	l.draw_polyline(p, hueco, r * 0.17, true)
