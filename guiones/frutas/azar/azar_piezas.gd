class_name AzarPiezas
extends RefCounted
## Lo comun de la fruta Azar: colores, figuras recortadas (palos, siete, trebol, estrella), el molde que las junta en una malla
## de una sola llamada, las piezas ya hechas y a quien toca un golpe.

const TAPETE := Color(0.10, 0.42, 0.28)
const TAPETE_OSC := Color(0.05, 0.25, 0.17)
const ORO := Color(0.95, 0.69, 0.16)
const ORO_OSC := Color(0.70, 0.43, 0.07)
const ROJO := Color(0.79, 0.13, 0.14)
const MARFIL := Color(0.97, 0.93, 0.81)
const NEGRO := Color(0.15, 0.12, 0.16)
const TINTA := Color(0.05, 0.04, 0.047)

enum { CORAZON = 1, DIAMANTE, PICA, TREBOL }      ## los palos de los naipes
const FIGURAS := ["10", "J", "Q", "K", "A"]       ## las de la escalera, de la 1 a la 5; la 0 es un palo grande
const PEGA := 0.004                               ## lo que se separa una figura de la cara en que va
const BRILLAN := ["oro", "lacado"]                ## los demas materiales son mates: en una cara plana el brillo se come el color

const LADO_DADO := 0.9
const CARTA := Vector2(0.50, 0.70)
const MONEDA := 0.46                              ## radio
const GAJOS := 12
## de que color es cada gajo de la ruleta: 0 rojo, 1 negro, 2 cero
const COLORES := [2, 0, 1, 0, 1, 0, 2, 1, 0, 1, 0, 1]
const NUMEROS := ["0", "7", "8", "19", "4", "21", "0", "2", "25", "17", "34", "6"]
const DENTRO := 0.78                              ## radios de la ruleta: el buje, lo que se levanta, los numeros y el borde
const MEDIO := 2.50
const FUERA := 3.12
const BORDE := 3.50

const RODILLO := 0.80                             ## del eje a la cara de un rodillo de la tragaperras
const ANCHO_RODILLO := 0.68
const EJE := Vector3(0.0, 1.66, -0.29)            ## donde esta el eje de los rodillos dentro del mueble

static var _mallas := {}
static var _pinturas := {}


# ---------------------------------------------------------------- el molde

## Junta trozos de Forjado y figuras planas en una sola superficie: color y brillo en los vertices y, en UV, de quien es cada trozo.
## El contorno de tinta va en la misma malla: las caras de Forjado otra vez, del reves y con UV.x -1, que el sombreador hincha segun CUSTOM0
class Molde:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var k := PackedFloat32Array()

	func forja(f: Forjado, colores: Dictionary) -> Molde:
		for metal: String in f._capas:
			var sitios: PackedVector3Array = f._capas[metal][0]
			var hacia: PackedVector3Array = f._capas[metal][1]
			var borde: PackedFloat32Array = f._capas[metal][2]
			v.append_array(sitios)
			n.append_array(hacia)
			k.append_array(borde)
			var tono := Color(colores[metal], 1.0 if metal in BRILLAN else 0.0)
			for i in sitios.size():
				c.append(tono)
				u.append(Vector2.ZERO)
			for i in range(0, sitios.size(), 3):
				for j: int in [i, i + 2, i + 1]:
					v.append(sitios[j])
					n.append(hacia[j])
					c.append(tono)
					u.append(Vector2(-1.0, 0.0))
					k.append_array([borde[j * 3], borde[j * 3 + 1], borde[j * 3 + 2]])
		return self

	## Poligono plano que mira hacia +Z de `donde`
	func plano(p: PackedVector2Array, color: Color, donde := Transform3D(), de := Vector2.ZERO) -> Molde:
		return _tapa(p, Geometry2D.triangulate_polygon(p), color, donde, de)

	func _tapa(p: PackedVector2Array, t: PackedInt32Array, color: Color, donde: Transform3D, de: Vector2) -> Molde:
		var tono := Color(color, 0.0)
		var hacia := donde.basis.z.normalized()
		for i in range(0, t.size() - 2, 3):
			var a := p[t[i]]
			var b := p[t[i + 1]]
			var d := p[t[i + 2]]
			var area := (b - a).cross(d - a)
			if absf(area) < 1e-9:
				continue
			for q: Vector2 in ([a, d, b] if area > 0.0 else [a, b, d]):   # Godot pinta la cara que va en el sentido de las agujas
				v.append(donde * Vector3(q.x, q.y, 0.0))
				n.append(hacia)
				c.append(tono)
				u.append(de)
				k.append_array([hacia.x, hacia.y, hacia.z])
		return self

	## Figura de uno o varios trozos con su borde de tinta debajo
	func figura(trozos: Array, color: Color, donde := Transform3D(), borde := 0.02, de := Vector2.ZERO) -> Molde:
		if borde > 0.0:
			for p: PackedVector2Array in trozos:
				for q in Geometry2D.offset_polygon(AzarPiezas.derecho(p), borde, Geometry2D.JOIN_MITER):
					plano(q, AzarPiezas.TINTA, donde, de)
		var encima := donde.translated_local(Vector3(0.0, 0.0, AzarPiezas.PEGA))
		for p: PackedVector2Array in trozos:
			plano(p, color, encima, de)
		return self

	## Numeros o letras de `alto` metros, centrados
	func letra(que: String, alto: float, color: Color, donde := Transform3D(), de := Vector2.ZERO) -> Molde:
		var m := TextMesh.new()
		m.font = ThemeDB.fallback_font
		m.font_size = 48
		m.pixel_size = 1.0
		m.depth = 0.0
		m.curve_step = 8.0
		m.text = que
		var a := m.get_mesh_arrays()
		if a.is_empty() or a[Mesh.ARRAY_VERTEX] == null:
			return self
		var s: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var caja := AABB(s[0], Vector3.ZERO)
		for q in s:
			caja = caja.expand(q)
		var talla := alto / maxf(caja.size.y, 0.001)
		var medio := caja.get_center()
		var p := PackedVector2Array()
		for q in s:
			p.append(Vector2(q.x - medio.x, q.y - medio.y) * talla)
		var t: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(s.size()))
		return _tapa(p, t, color, donde, de)

	func malla() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = u
		a[Mesh.ARRAY_CUSTOM0] = k
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		return m


# ---------------------------------------------------------------- figuras planas, de radio r

static func pon(p: PackedVector2Array, talla: Vector2, donde := Vector2.ZERO, giro := 0.0) -> PackedVector2Array:
	return Transform2D(giro, talla, 0.0, donde) * p


static func derecho(p: PackedVector2Array) -> PackedVector2Array:
	if Geometry2D.is_polygon_clockwise(p):
		p = p.duplicate()
		p.reverse()
	return p


static func disco(r: float, lados := 10, donde := Vector2.ZERO) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in lados:
		p.append(donde + Vector2.from_angle(TAU * (i + 0.5) / lados) * r)
	return p


static func estrella(r: float, puntas := 5, hueco := 0.46) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in puntas * 2:
		p.append(Vector2.from_angle(PI * 0.5 + PI * i / puntas) * r * (1.0 if i % 2 == 0 else hueco))
	return p


static func corazon(r: float, lados := 20) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in lados:
		var t := TAU * i / lados
		p.append(Vector2(16.0 * pow(sin(t), 3.0), 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t) + 2.5) * r / 15.5)
	return p


static func _tallo(r: float) -> PackedVector2Array:
	return pon(PackedVector2Array([Vector2(-0.09, 0.0), Vector2(0.09, 0.0), Vector2(0.13, -0.55), Vector2(0.40, -1.0), Vector2(-0.40, -1.0), Vector2(-0.13, -0.55)]), Vector2.ONE * r)


static func palo(cual: int, r: float, lados := 20) -> Array:
	match cual:
		CORAZON:
			return [corazon(r, lados)]
		DIAMANTE:
			return [pon(PackedVector2Array([Vector2(0.0, 1.1), Vector2(-0.80, 0.0), Vector2(0.0, -1.1), Vector2(0.80, 0.0)]), Vector2.ONE * r)]
		PICA:
			return [_tallo(r), pon(corazon(r * 0.92, lados), Vector2(1.0, -1.0), Vector2(0.0, r * 0.18))]
	var n := lados * 3 / 5
	return [_tallo(r), disco(r * 0.45, n, Vector2(0.0, 0.52) * r), disco(r * 0.45, n, Vector2(-0.50, -0.14) * r), disco(r * 0.45, n, Vector2(0.50, -0.14) * r), disco(r * 0.26, 6)]


static func siete(r: float) -> Array:
	return [pon(PackedVector2Array([Vector2(-0.74, 1.0), Vector2(0.78, 1.0), Vector2(0.78, 0.58), Vector2(0.10, -1.0), Vector2(-0.46, -1.0), Vector2(0.16, 0.44), Vector2(-0.38, 0.44), Vector2(-0.42, 0.24), Vector2(-0.74, 0.24)]), Vector2.ONE * r)]


## Trebol de cuatro hojas
static func suerte(r: float) -> Array:
	var l := [pon(PackedVector2Array([Vector2(-0.04, 0.0), Vector2(0.08, 0.0), Vector2(0.38, -1.02), Vector2(0.20, -1.06)]), Vector2.ONE * r)]
	for i in 4:
		var a := PI * 0.25 + PI * 0.5 * i
		l.append(pon(corazon(r * 0.46, 14), Vector2.ONE, Vector2(-sin(a), cos(a)) * r * 0.46, a))
	return l


# ---------------------------------------------------------------- las piezas

static func _de(que: String, hazla: Callable) -> ArrayMesh:
	if not _mallas.has(que):
		_mallas[que] = hazla.call()
	return _mallas[que]


## Hacia donde mira (+Z) y donde tiene lo alto (+Y) la cara `i` del dado; las opuestas suman siete
static func cara(i: int) -> Basis:
	var z: Vector3 = [Vector3.UP, Vector3.BACK, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN][i]
	var y := Vector3.UP if absf(z.y) < 0.5 else Vector3.BACK
	return Basis(y.cross(z), y, z)


static func dado() -> ArrayMesh:
	return _de("dado", func() -> ArrayMesh:
		var m := Molde.new().forja(Forjado.new().caja("marfil", Vector3.ONE * LADO_DADO, Transform3D(), 0.085), {"marfil": MARFIL})
		const S := 0.225
		var puntos := [[Vector2.ZERO], [Vector2(-S, S), Vector2(S, -S)], [Vector2(-S, S), Vector2.ZERO, Vector2(S, -S)],
			[Vector2(-S, S), Vector2(S, S), Vector2(-S, -S), Vector2(S, -S)],
			[Vector2(-S, S), Vector2(S, S), Vector2.ZERO, Vector2(-S, -S), Vector2(S, -S)],
			[Vector2(-S, S), Vector2(-S, 0.0), Vector2(-S, -S), Vector2(S, S), Vector2(S, 0.0), Vector2(S, -S)]]
		for i in 6:
			var b := cara(i)
			var t := Transform3D(b, b.z * (LADO_DADO * 0.5 + PEGA))
			for q: Vector2 in puntos[i]:
				m.plano(disco(0.19 if i == 0 else 0.098, 14 if i == 0 else 10, q), ROJO if i == 0 else NEGRO, t)
		return m.malla())


static func _marco(tam: Vector2, r: float, pasos := 4) -> PackedVector2Array:
	var p := PackedVector2Array()
	for e in 4:
		var c := Vector2([1.0, -1.0, -1.0, 1.0][e] * (tam.x * 0.5 - r), [1.0, 1.0, -1.0, -1.0][e] * (tam.y * 0.5 - r))
		for i in pasos + 1:
			p.append(c + Vector2.from_angle(PI * 0.5 * (e + float(i) / pasos)) * r)
	return p


## Naipe de pie en XY: la cara hacia +Z y el reverso hacia -Z
static func carta() -> ArrayMesh:
	return _de("carta", func() -> ArrayMesh:
		const G := 0.022
		var m := Molde.new().forja(Forjado.new().placa("marfil", _marco(CARTA, 0.055, 3), G, Transform3D(), 0.004), {"marfil": MARFIL})
		var frente := Transform3D(Basis(), Vector3(0.0, 0.0, G * 0.5 + 0.002))
		for s in range(1, 5):
			var tono := ROJO if s <= DIAMANTE else NEGRO
			for q in palo(s, 0.175):
				m.plano(q, tono, frente, Vector2(s, -1.0))
			for e: float in [1.0, -1.0]:   # en dos esquinas, el palo pequeno; la de abajo, del reves
				var t := frente * Transform3D(Basis(Vector3.BACK, 0.0 if e > 0.0 else PI), Vector3(-0.175 * e, 0.255 * e, 0.0))
				for q in palo(s, 0.052, 10):
					m.plano(q, tono, t, Vector2(s, 0.0))
		for i in FIGURAS.size():
			m.letra(FIGURAS[i], 0.33, NEGRO, frente, Vector2(0.0, i + 1))
		# reverso: tapete rojo con rombos de oro
		var atras := Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, -G * 0.5 - 0.002))
		m.plano(_marco(CARTA - Vector2.ONE * 0.075, 0.035, 2), ROJO, atras)
		atras = atras.translated_local(Vector3(0.0, 0.0, PEGA))
		for y in range(-2, 3):
			for x in range(-1, 2):
				if (x + y) % 2 == 0:
					m.plano(pon(PackedVector2Array([Vector2(0.0, 0.075), Vector2(-0.055, 0.0), Vector2(0.0, -0.075), Vector2(0.055, 0.0)]), Vector2.ONE, Vector2(x, y) * 0.125), ORO, atras)
		return m.malla())


## Moneda tumbada: el eje es Y
static func moneda() -> ArrayMesh:
	return _de("moneda", func() -> ArrayMesh:
		const H := 0.065
		var m := Molde.new().forja(Forjado.new().torno("oro", PackedVector2Array([Vector2(0.0, -H), Vector2(MONEDA, -H), Vector2(MONEDA, H), Vector2(0.0, H)]), Transform3D(), 14), {"oro": ORO})
		for e: float in [1.0, -1.0]:
			var t := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 * e), Vector3(0.0, (H + 0.003) * e, 0.0))
			m.plano(disco(MONEDA * 0.76, 12), ORO_OSC, t)
			m.plano(estrella(MONEDA * 0.62), ORO.lightened(0.35), t.translated_local(Vector3(0.0, 0.0, PEGA)))
		return m.malla())


static func bola() -> ArrayMesh:
	return _de("bola", func() -> ArrayMesh:
		var s := SphereMesh.new()
		s.radius = 0.21
		s.height = 0.42
		s.radial_segments = 14
		s.rings = 7
		return Molde.new().forja(Forjado.new().suma("marfil", s), {"marfil": MARFIL}).malla())


static func _punto(a: float, r: float) -> Vector2:
	return Vector2(sin(a), cos(a)) * r


## Trozo de corona entre dos radios, centrado en el angulo 0 (hacia +Z)
static func _corona(dentro: float, fuera: float, medio: float, pasos: int) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in pasos + 1:
		p.append(_punto(lerpf(-medio, medio, float(i) / pasos), fuera))
	for i in pasos + 1:
		p.append(_punto(lerpf(medio, -medio, float(i) / pasos), dentro))
	return p


## Gajo de la ruleta, de un metro de alto y blanco: cada copia le da su altura y su color
static func gajo() -> ArrayMesh:
	return _de("gajo", func() -> ArrayMesh:
		# la placa se recorta en XY y se tumba: su Y pasa a ser Z del mundo
		var t := Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(0.0, 0.5, 0.0))
		return Molde.new().forja(Forjado.new().placa("blanco", _corona(DENTRO, MEDIO, PI / GAJOS - 0.022, 3), 1.0, t, 0.02), {"blanco": Color.WHITE}).malla())


static func color_gajo(i: int) -> Color:
	return [ROJO, NEGRO, TAPETE.lightened(0.10)][COLORES[posmod(i, GAJOS)]]


## Lo que no se levanta de la ruleta: fondo de oro, casillas con su numero, borde y buje
static func plato() -> ArrayMesh:
	return _de("plato", func() -> ArrayMesh:
		var m := Molde.new()
		var tumba := Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP)     # de XY al suelo, con lo alto hacia fuera
		m.plano(disco(BORDE + 0.055, 48), TINTA, Transform3D(tumba, Vector3(0.0, 0.005, 0.0)))   # el contorno que toca el suelo
		m.plano(disco(FUERA + 0.05, 48), ORO, Transform3D(tumba, Vector3(0.0, 0.010, 0.0)))
		for i in GAJOS:
			var t := Transform3D(Basis(Vector3.UP, TAU * i / GAJOS) * tumba, Vector3(0.0, 0.022, 0.0))
			m.plano(_corona(MEDIO + 0.05, FUERA, PI / GAJOS - 0.018, 3), color_gajo(i), t)
			# lo alto del numero, hacia el centro: los que quedan cerca de quien mira se leen derechos
			m.letra(NUMEROS[i], 0.42, MARFIL, t.translated_local(Vector3(0.0, (MEDIO + FUERA) * 0.5 + 0.02, 0.006)).rotated_local(Vector3.BACK, PI))
		m.forja(Forjado.new() \
			.torno("oro", PackedVector2Array([Vector2(BORDE, 0.0), Vector2(BORDE - 0.08, 0.20), Vector2(FUERA + 0.06, 0.17), Vector2(FUERA, 0.0)]), Transform3D(), 48) \
			.torno("oro", PackedVector2Array([Vector2(DENTRO, 0.0), Vector2(DENTRO, 0.10), Vector2(0.56, 0.20), Vector2(0.22, 0.38), Vector2(0.13, 0.62), Vector2(0.22, 0.72), Vector2(0.20, 0.86), Vector2(0.0, 0.94)]), Transform3D(), 16) \
			.caja("oro", Vector3(1.10, 0.09, 0.09), en(0.55), 0.02).caja("oro", Vector3(0.09, 0.09, 1.10), en(0.55), 0.02), {"oro": ORO})
		return m.malla())


static func en(alto: float) -> Transform3D:
	return Transform3D(Basis(), Vector3(0.0, alto, 0.0))


## Los seis dibujos de un rodillo, en orden: siete, trebol, estrella, corazon, pica y rombo
static func dibujo(i: int, r: float) -> Array:
	match i:
		0:
			return [siete(r * 0.98), ROJO]
		1:
			return [suerte(r), Color(0.13, 0.52, 0.24)]
		2:
			return [[estrella(r * 1.12)], ORO]
		3:
			return [palo(CORAZON, r), Color(0.88, 0.26, 0.30)]
		4:
			return [palo(PICA, r), NEGRO]
	return [palo(DIAMANTE, r), Color(0.93, 0.45, 0.10)]


## Rodillo de seis caras que gira sobre X; con el giro a cero, la cara 0 mira hacia +Z y al girar -60 grados llega la 1
static func rodillo() -> ArrayMesh:
	return _de("rodillo", func() -> ArrayMesh:
		var m := Molde.new()
		var alto := RODILLO * tan(PI / 6.0) * 2.0
		var a := ANCHO_RODILLO * 0.5
		for i in 6:
			var b := Basis(Vector3.RIGHT, PI / 3.0 * i)
			var t := Transform3D(b, b.z * RODILLO)
			m.plano(PackedVector2Array([Vector2(-a, -alto * 0.5), Vector2(a, -alto * 0.5), Vector2(a, alto * 0.5), Vector2(-a, alto * 0.5)]), MARFIL, t)
			m.plano(PackedVector2Array([Vector2(-a, -alto * 0.5), Vector2(a, -alto * 0.5), Vector2(a, -alto * 0.5 + 0.035), Vector2(-a, -alto * 0.5 + 0.035)]), ORO_OSC, t.translated_local(Vector3(0.0, 0.0, PEGA)))
			var d := dibujo(i, 0.27)
			m.figura(d[0], d[1], t.translated_local(Vector3(0.0, 0.02, PEGA)), 0.028)
		return m.malla())


## Tragaperras de tres metros, de cara a +Z: cuerpo verde de tapete con remates de oro y una ventana para los tres rodillos
static func mueble() -> ArrayMesh:
	return _de("mueble", func() -> ArrayMesh:
		var arco := PackedVector2Array([Vector2(-1.22, 0.26), Vector2(1.22, 0.26), Vector2(1.22, 2.42)])
		for i in range(1, 12):
			arco.append(Vector2(0.0, 2.42) + Vector2(cos(PI * i / 12.0) * 1.22, sin(PI * i / 12.0) * 0.58))
		arco.append(Vector2(-1.22, 2.42))
		var alto := 1.0
		var f := Forjado.new() \
			.placa("verde", arco, 1.72, Transform3D(Basis(), Vector3(0.0, 0.0, -0.42)), 0.05) \
			.caja("oro", Vector3(2.76, 0.30, 2.02), Transform3D(Basis(), Vector3(0.0, 0.15, -0.36)), 0.06) \
			.caja("oro", Vector3(2.44, 0.17, 0.30), Transform3D(Basis(), Vector3(0.0, EJE.y + alto * 0.5 + 0.05, 0.50)), 0.03) \
			.caja("oro", Vector3(2.44, 0.17, 0.30), Transform3D(Basis(), Vector3(0.0, EJE.y - alto * 0.5 - 0.05, 0.50)), 0.03) \
			.caja("lacado", Vector3(1.50, 0.34, 0.36), Transform3D(Basis(), Vector3(0.0, 0.62, 0.52)), 0.05)
		for e: float in [-1.0, 1.0]:
			f.caja("oro", Vector3(0.15, alto + 0.05, 0.30), Transform3D(Basis(), Vector3(1.145 * e, EJE.y, 0.50)), 0.03)
			f.caja("oro", Vector3(0.07, alto, 0.24), Transform3D(Basis(), Vector3((ANCHO_RODILLO + 0.04) * 0.5 * e, EJE.y, 0.48)), 0.02)
		var m := Molde.new().forja(f, {"verde": TAPETE, "oro": ORO, "lacado": ROJO})
		var delante := Transform3D(Basis(), Vector3(0.0, 0.0, 0.445))
		m.plano(PackedVector2Array([Vector2(-1.10, EJE.y - 0.5), Vector2(1.10, EJE.y - 0.5), Vector2(1.10, EJE.y + 0.5), Vector2(-1.10, EJE.y + 0.5)]), NEGRO, delante)
		m.figura([estrella(0.36)], ORO, delante * Transform3D(Basis(), Vector3(0.0, 2.63, 0.0)), 0.035)
		for e: float in [-1.0, 1.0]:
			m.figura([disco(0.10, 10)], ROJO, delante * Transform3D(Basis(), Vector3(0.60 * e, 2.55, 0.0)), 0.025)
			m.figura([disco(0.10, 10)], ROJO, delante * Transform3D(Basis(), Vector3(0.92 * e, 2.43, 0.0)), 0.025)
		m.plano(PackedVector2Array([Vector2(-0.60, 0.53), Vector2(0.60, 0.53), Vector2(0.60, 0.71), Vector2(-0.60, 0.71)]), NEGRO, Transform3D(Basis(), Vector3(0.0, 0.0, 0.704)))
		return m.malla())


## La palanca: gira en su base
static func palanca() -> ArrayMesh:
	return _de("palanca", func() -> ArrayMesh:
		var s := SphereMesh.new()
		s.radius = 0.19
		s.height = 0.38
		s.radial_segments = 12
		s.rings = 6
		return Molde.new().forja(Forjado.new() \
			.torno("oro", PackedVector2Array([Vector2(0.0, -0.05), Vector2(0.055, -0.05), Vector2(0.045, 1.0), Vector2(0.0, 1.0)]), Transform3D(), 8) \
			.torno("oro", PackedVector2Array([Vector2(0.0, -0.10), Vector2(0.16, -0.10), Vector2(0.16, 0.10), Vector2(0.0, 0.10)]), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO), 10) \
			.suma("lacado", s, en(1.08)), {"oro": ORO, "lacado": ROJO}).malla())


# ---------------------------------------------------------------- dibujo

## El mismo material para todas las copias de una pieza; solo cambia el grosor de la tinta con su tamanno
static func pintura(grosor := 0.007) -> ShaderMaterial:
	if not _pinturas.has(grosor):
		var m := ShaderMaterial.new()
		m.shader = load("res://sombreadores/azar_pieza.gdshader")
		m.set_shader_parameter("grosor", grosor)
		_pinturas[grosor] = m
	return _pinturas[grosor]


## Varias copias de una pieza en una sola llamada
static func copias(malla: Mesh, cuantas: int, grosor := 0.007) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true   # sin el, en Compatibilidad el color de los vertices sale negro
	mm.mesh = malla
	mm.instance_count = cuantas
	for i in cuantas:
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))
		mm.set_instance_transform(i, Transform3D())
	mm.visible_instance_count = cuantas
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = pintura(grosor)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3.ONE * -30.0, Vector3.ONE * 60.0)
	return n


## La camara que esta viendo el jugador de verdad: lo que hay que leer se vuelve hacia ella, lo lance quien lo lance
static func ojo(n: Node3D) -> Vector3:
	var c := n.get_viewport().get_camera_3d()
	return c.global_position if c else n.global_position + Vector3(0.0, 2.0, 6.0)


## Giro que pone el vector `n` de una pieza hacia `hacia`, con su `u` lo mas arriba posible
static func vuelve(n: Vector3, u: Vector3, hacia: Vector3) -> Basis:
	var z := hacia.normalized()
	var x := Vector3.UP.cross(z)
	x = x.normalized() if x.length() > 0.01 else Vector3.RIGHT
	return Basis(x, z.cross(x), z) * Basis(u.cross(n), u, n).transposed()


# ---------------------------------------------------------------- a quien

## Los rivales en pie de `quien` a menos de `radio` metros de `centro`, medidos en el suelo
static func rivales(quien: Luchador, centro: Vector3, radio: float) -> Array[Luchador]:
	var l: Array[Luchador] = []
	for n in quien.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e != quien and e.bando != quien.bando and e.en_pie() and not e.intocable and Vector2(e.global_position.x - centro.x, e.global_position.z - centro.z).length() < radio:
			l.append(e)
	return l


## Primer sitio en que algo que va de `a` a `b` da contra una pared: {} si no hay ninguna
static func pared(en_: Node3D, a: Vector3, b: Vector3) -> Dictionary:
	if a.is_equal_approx(b):
		return {}
	return en_.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))


## De donde sale algo que se lanza: de `hasta`, salvo que haya una pared pegada a el; entonces, de su propio cuerpo
static func sale(j: Luchador, hasta: Vector3) -> Vector3:
	var a := Vector3(j.global_position.x, hasta.y, j.global_position.z)
	return hasta if pared(j, a, hasta).is_empty() else a


## Lleva a alguien hasta `b` por el suelo; si hay una pared en medio, se queda medio metro antes
static func lleva(e: Luchador, b: Vector3) -> void:
	var a := e.global_position
	var d := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var lejos := d.length()
	if lejos < 0.0001:
		return
	d /= lejos
	var ojos := a + Vector3.UP * 0.7
	var q := pared(e, ojos, ojos + d * (lejos + 0.5))
	if not q.is_empty():
		lejos = clampf(ojos.distance_to(q["position"]) - 0.5, 0.0, lejos)
	e.global_position = a + d * lejos


## Hacia donde lanzar: al blanco si lo hay o, si no, adonde mira la camara
static func frente(j: Jugador, alcance: float) -> Vector3:
	var b := j.blanco(alcance)
	var d := Vector3(-sin(j.camara.guinada), 0.0, -cos(j.camara.guinada))
	if b != null:
		var a := b.global_position + b.velocity * 0.12 - j.global_position
		a.y = 0.0
		if a.length() > 0.05:
			d = a.normalized()
	return d
