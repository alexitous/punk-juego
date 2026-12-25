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


## La espiral, de radio 1 mas o menos, con la boca abajo y hacia +Z
static func _concha(m: ComunMalla, donde: Transform3D, tramos: int, caras: int) -> void:
	var g := donde * Transform3D(DE_FRENTE, Vector3.ZERO)
	m.pinta(CARAMELO, ComunMalla.LISTAS)
	m.espiral(2.75, 0.62, 0.10, 0.40, g, 0.0, tramos, caras)
	# por los lados, el ombligo de la espiral asoma un poco
	m.pinta(CREMA, ComunMalla.PULIDO)
	for s: float in [-1.0, 1.0]:
		m.bola(0.15, g * Transform3D(Basis(), Vector3(0.0, 0.0, s * 0.10)), 10, 7)
	# y la boca, con su labio
	var boca := g * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.02, -0.62, 0.0))
	m.pinta(CREMA, ComunMalla.PULIDO)
	m.toro(0.38, 0.38, 0.075, boca, caras + 5, 7)
	m.pinta(HONDO)
	m.torno(PackedVector2Array([Vector2(0.37, 0.0), Vector2(0.36, 0.02), Vector2(0.0, 0.02)]), boca * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), caras + 5)


static func concha() -> ArrayMesh:
	return ComunMalla.una("caracol_concha", func() -> ArrayMesh:
		var m := ComunMalla.new()
		_concha(m, Transform3D(), 40, 12)
		return m.malla())


## Un ojo en la punta de su cuerno, con el parpado a medio cerrar: nada le corre prisa
static func _cuerno(m: ComunMalla, de: Vector3, a: Vector3, r: float, ojo: float, caras := 6) -> void:
	m.pinta(CUERPO)
	m.tubo(PackedVector3Array([de, de.lerp(a, 0.5) + Vector3(0, 0, -0.10) * de.distance_to(a), a]), PackedFloat32Array([r * 1.25, r, r * 0.9]), caras)
	m.pinta(OJO, ComunMalla.PULIDO)
	m.bola(ojo, Transform3D(Basis(), a), caras + 6, caras + 2)
	m.pinta(NEGRO)
	m.bola(ojo * 0.46, Transform3D(Basis(), a + Vector3(0.0, -0.10, 0.80) * ojo), caras + 2, caras)
	m.pinta(CUERPO.darkened(0.10))
	var p := PackedVector2Array()
	for i in 5:
		var u := PI * 0.5 * i / 4.0
		p.append(Vector2(cos(u), sin(u)) * ojo * 1.10)
	m.torno(p, Transform3D(Basis(Vector3.RIGHT, 0.10), a), caras + 6)


## Un caracol de 1 m de largo: los pies en el origen, mirando a +Z. dorsal: 0, sin el
static func _caracol(m: ComunMalla, dorsal: int, caras: int) -> void:
	m.pinta(CUERPO)
	var c := PackedVector3Array([Vector3(0, 0.025, -0.60), Vector3(0, 0.055, -0.42), Vector3(0, 0.085, -0.18), Vector3(0, 0.095, 0.08), Vector3(0, 0.13, 0.28), Vector3(0, 0.24, 0.40), Vector3(0, 0.35, 0.45), Vector3(0, 0.41, 0.52)])
	m.tubo(c, PackedFloat32Array([0.018, 0.062, 0.105, 0.120, 0.115, 0.105, 0.115, 0.055]), caras)
	m.pinta(BABA)
	m.caja(Vector3(0.24, 0.03, 0.92), ComunMalla.en(Vector3(0, 0.02, -0.10)), 0.012)
	_cuerno(m, Vector3(-0.045, 0.43, 0.45), Vector3(-0.115, 0.68, 0.50), 0.024, 0.066, maxi(6, caras - 4))
	_cuerno(m, Vector3(0.045, 0.43, 0.45), Vector3(0.115, 0.68, 0.50), 0.024, 0.066, maxi(6, caras - 4))
	_concha(m, ComunMalla.en(Vector3(0, 0.44, -0.08), Vector3(-14, 0, 0), Vector3.ONE * 0.345), 20 if caras < 10 else 40, caras)
	if dorsal <= 0:
		return
	# el dorsal, a la espalda y a los lados, que es por donde se le ve correr
	for g: Transform3D in [ComunMalla.en(Vector3(0, 0.54, -0.425), Vector3(-24, 180, 0)), ComunMalla.en(Vector3(0.165, 0.45, -0.08), Vector3(0, 90, 0)), ComunMalla.en(Vector3(-0.165, 0.45, -0.08), Vector3(0, -90, 0))]:
		m.pinta(OJO)
		m.caja(Vector3(0.27, 0.23, 0.02), g, 0.008)
		m.pinta(NEGRO)
		for i in dorsal:
			m.bola(0.036, g * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.35)), Vector3((i - (dorsal - 1) * 0.5) * 0.085, 0.0, 0.012)), 8, 5)


static func corredor(dorsal: int) -> ArrayMesh:
	return ComunMalla.una("caracol_corredor%d" % dorsal, func() -> ArrayMesh:
		var m := ComunMalla.new()
		_caracol(m, dorsal, 7)
		return m.malla())


static func gigante() -> ArrayMesh:
	return ComunMalla.una("caracol_gigante", func() -> ArrayMesh:
		var m := ComunMalla.new()
		_caracol(m, 0, 13)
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
		m.hinchado(SiestaMalla.curva([Vector2(-0.30, 0.20), Vector2(0.0, 0.28), Vector2(0.32, 0.18), Vector2(0.30, -0.10), Vector2(0.24, -0.46), Vector2(0.16, -0.12), Vector2(0.02, -0.26), Vector2(-0.10, -0.62), Vector2(-0.18, -0.16), Vector2(-0.32, -0.08)], 3), 0.11, Transform3D(), 0.0, 3)
		return m.malla())


static func muestra(padre: Node3D) -> void:
	for m: ArrayMesh in [corredor(1), corredor(2), corredor(3), gigante(), concha(), cuernos(), ojos(), pegote(), plasta()]:
		padre.add_child(ComunMalla.pieza(m, 0.0055, CREMA))


static func calado(activa: bool) -> Color:
	return FrutaCaracol.FICHA[2] if activa else FrutaCaracol.FICHA[1]


static func dibuja_espiral(l: CanvasItem, c: Vector2, r: float, col: Color, hueco: Color) -> void:
	l.draw_circle(c, r, col)
	var p := PackedVector2Array()
	for i in 34:
		var u := i / 33.0
		p.append(c + Vector2.from_angle(TAU * 2.0 * u + 0.6) * r * (0.10 + 0.74 * u))
	l.draw_polyline(p, hueco, r * 0.17, true)
