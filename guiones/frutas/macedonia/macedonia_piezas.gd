class_name MacedoniaPiezas
extends RefCounted
## Las mallas de la fruta Macedonia: las cinco frutas, la cascara, la media sandia en tres pedazos, el cocotero, la ensaladera y su cucharon. Una vez cada una.

const VERDE := Color(0.22, 0.52, 0.24)
const VERDE_CLARO := Color(0.55, 0.78, 0.33)
const PULPA := Color(0.93, 0.27, 0.30)
const BLANCO := Color(0.94, 0.95, 0.80)
const AMARILLO := Color(0.99, 0.80, 0.20)
const CREMA := Color(0.99, 0.93, 0.70)
const PARDO := Color(0.47, 0.30, 0.18)
const UVA := Color(0.50, 0.26, 0.62)
const DORADO := Color(0.93, 0.62, 0.17)
const HOJA := Color(0.30, 0.62, 0.28)
const LOZA := Color(0.97, 0.90, 0.80)
const CORAL := Color(0.90, 0.38, 0.32)
const MADERA := Color(0.78, 0.56, 0.35)
const PEPITA := Color(0.16, 0.10, 0.10)

enum { SANDIA, PLATANO, COCO, UVAS, PINA }

const NOMBRES := ["sandia", "platano", "coco", "uvas", "pina"]
const RADIO := [0.33, 0.24, 0.25, 0.28, 0.27]


static func fruta(cual: int) -> ArrayMesh:
	return ComunMalla.una("macedonia_" + NOMBRES[cual], func() -> ArrayMesh:
		var m := ComunMalla.new()
		match cual:
			SANDIA:
				m.pinta(VERDE, ComunMalla.PULIDO)
				m.gajos(ComunMalla.perfil_bola(0.32, 10, 1.16), [VERDE, VERDE_CLARO], 12, 0.10, 3.0, ComunMalla.en(Vector3.ZERO, Vector3(0, 0, 78)), 24)
				m.pinta(PARDO)
				m.torno(PackedVector2Array([Vector2(0.035, 0.0), Vector2(0.03, 0.09), Vector2(0.0, 0.10)]), ComunMalla.en(Vector3(-0.36, 0.08, 0.0), Vector3(0, 0, 78)), 6)
			PLATANO:
				_platano(m)
			COCO:
				m.pinta(PARDO, ComunMalla.TABLA)
				m.gajos(ComunMalla.perfil_bola(0.25, 9, 1.08), [PARDO, PARDO.lightened(0.10)], 6, 0.25, 2.0, Transform3D(), 18)
				# los tres ojos del coco, arriba y hacia la cara, y una hebra que se le escapa
				m.pinta(PEPITA)
				for q: Array in [[-0.075, 0.55, 0.040], [0.075, 0.55, 0.040], [0.0, 0.27, 0.048]]:
					var d := Vector3(q[0] * 4.0, sin(q[1] * 1.7), cos(q[1] * 1.7)).normalized()
					m.bola(q[2], Transform3D(Basis(), Vector3(d.x * 0.247, d.y * 0.266, d.z * 0.247)), 8, 5)
			UVAS:
				_uvas(m)
			PINA:
				_pina(m, 1.0)
		return m.malla())


static func _platano(m: ComunMalla) -> void:
	var c := PackedVector3Array()
	var g := PackedFloat32Array()
	for i in 10:
		var u := i / 9.0
		var a := deg_to_rad(lerpf(200.0, 340.0, u))
		c.append(Vector3(cos(a) * 0.36, sin(a) * 0.36 + 0.24, 0.0))
		g.append([0.030, 0.055, 0.078, 0.092, 0.098, 0.098, 0.090, 0.075, 0.050, 0.026][i])
	m.pinta(AMARILLO, ComunMalla.PULIDO)
	m.tubo(c, g, 7)
	m.pinta(PARDO)
	m.bola(0.042, Transform3D(Basis(), c[0]), 6, 4)
	m.torno(PackedVector2Array([Vector2(0.030, 0.0), Vector2(0.026, 0.09), Vector2(0.0, 0.10)]), ComunMalla.en(c[9], Vector3(0, 0, -26)), 6)


static func _uvas(m: ComunMalla) -> void:
	m.pinta(UVA, ComunMalla.PULIDO)
	for q: Array in [[0.0, -0.26, 0.0], [-0.09, -0.11, 0.05], [0.09, -0.11, -0.04], [0.0, -0.10, -0.11], [-0.16, 0.05, -0.03], [0.0, 0.05, 0.12], [0.16, 0.05, 0.03], [0.02, 0.05, -0.13], [-0.08, 0.18, 0.05], [0.09, 0.18, -0.03]]:
		m.bola(0.108, Transform3D(Basis(), Vector3(q[0], q[1], q[2])), 9, 6)
	m.pinta(PARDO)
	m.torno(PackedVector2Array([Vector2(0.025, 0.0), Vector2(0.022, 0.16), Vector2(0.0, 0.17)]), ComunMalla.en(Vector3(0, 0.24, 0)), 6)
	m.pinta(HOJA)
	m.placa(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.14, -0.06), Vector2(0.17, 0.05), Vector2(0.30, 0.06), Vector2(0.20, 0.15), Vector2(0.20, 0.26), Vector2(0.08, 0.20), Vector2(-0.02, 0.12)]), 0.03, ComunMalla.en(Vector3(0.01, 0.30, 0.0), Vector3(-20, 20, 10)), 0.006)


static func _pina(m: ComunMalla, k: float) -> void:
	m.pinta(DORADO, ComunMalla.ROMBOS)
	m.gajos(ComunMalla.perfil_bola(0.25 * k, 9, 1.30), [DORADO], 1, 0.0, 1.0, Transform3D(), 16)
	var hoja := PackedVector2Array([Vector2(-0.055, -0.03), Vector2(0.055, -0.03), Vector2(0.050, 0.13), Vector2(0.0, 0.31), Vector2(-0.050, 0.13)])
	for i in 6:
		m.pinta(HOJA if i % 2 == 0 else HOJA.darkened(0.18))
		m.placa(hoja, 0.03, Transform3D(Basis(Vector3.UP, TAU * i / 6.0) * Basis(Vector3.RIGHT, 0.52), Vector3(0.0, 0.29, 0.0) * k).scaled_local(Vector3.ONE * k), 0.008)
	m.pinta(HOJA.lightened(0.12))
	m.placa(hoja, 0.03, ComunMalla.en(Vector3(0.0, 0.32, 0.0) * k, Vector3(0, 30, 0), Vector3(1.0, 1.35, 1.0) * k), 0.008)


static func uva() -> ArrayMesh:
	return ComunMalla.una("macedonia_uva", func() -> ArrayMesh:
		var m := ComunMalla.new()
		m.pinta(UVA, ComunMalla.PULIDO)
		m.bola(0.13, Transform3D(), 10, 7)
		return m.malla())


## Cascara de platano abierta en el suelo, con el rabo hacia arriba
static func cascara() -> ArrayMesh:
	return ComunMalla.una("macedonia_cascara", func() -> ArrayMesh:
		var m := ComunMalla.new()
		for i in 4:
			var filas: Array[PackedVector3Array] = []
			var largo := 0.62 if i % 2 == 0 else 0.52
			for k in 6:
				var u := 1.0 - k / 5.0      # de la punta al centro
				var medio := 0.115 * sqrt(maxf(0.05, 1.0 - u * u * 0.95))
				var y := 0.24 * pow(1.0 - u, 1.7) + 0.045 + 0.05 * maxf(0.0, u - 0.75)
				var z := largo * (0.06 + 0.94 * u)
				filas.append(PackedVector3Array([Vector3(-medio, y - 0.025, z), Vector3(-medio * 0.45, y + 0.012, z), Vector3(medio * 0.45, y + 0.012, z), Vector3(medio, y - 0.025, z)]))
			m.pinta(AMARILLO if i != 1 else AMARILLO.darkened(0.06))
			m.tela(filas, Transform3D(Basis(Vector3.UP, TAU * i / 4.0 + 0.3), Vector3.ZERO), false, false, 0.03)
		m.pinta(PARDO)
		m.torno(PackedVector2Array([Vector2(0.055, 0.0), Vector2(0.040, 0.13), Vector2(0.0, 0.15)]), ComunMalla.en(Vector3(0, 0.24, 0), Vector3(0, 0, 14)), 7)
		return m.malla())


## Un tercio de la media sandia puesta boca abajo: verde por fuera y pulpa con pepitas por dentro. Mide 1 de radio
static func casco(cual: int) -> ArrayMesh:
	return ComunMalla.una("macedonia_casco%d" % cual, func() -> ArrayMesh:
		var m := ComunMalla.new()
		var de := TAU * cual / 3.0
		const RAYAS := 4
		for r in RAYAS:
			m.pinta(VERDE if r % 2 == 0 else VERDE_CLARO)
			m.tela(_gajo_de(de + TAU / 3.0 * r / RAYAS, de + TAU / 3.0 * (r + 1.0) / RAYAS, 1.0, false), Transform3D(), false)
		m.pinta(PULPA)
		m.tela(_gajo_de(de, de + TAU / 3.0, 0.90, true), Transform3D(), false)
		# el corte, blanco, por los tres bordes
		m.pinta(BLANCO)
		for a: float in [de, de + TAU / 3.0]:
			var filas: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
			for k in 7:
				var b := PI * 0.5 * k / 6.0
				var d := Vector3(cos(a) * cos(b), sin(b), sin(a) * cos(b))
				filas[0].append(d * 0.90)
				filas[1].append(d)
			if a == de:
				filas.reverse()
			m.tela(filas, Transform3D(), false)
		var aro: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
		for k in 9:
			var a := de + TAU / 3.0 * (1.0 - k / 8.0)
			aro[0].append(Vector3(cos(a), 0.0, sin(a)) * 0.90)
			aro[1].append(Vector3(cos(a), 0.0, sin(a)))
		m.tela(aro, Transform3D(), false)
		m.pinta(PEPITA)
		for k in 7:
			var a := de + TAU / 3.0 * (0.12 + 0.76 * fmod(k * 0.382, 1.0))
			var b := 0.25 + 0.75 * fmod(k * 0.618, 1.0)
			var d := Vector3(cos(a) * cos(b), sin(b), sin(a) * cos(b))
			m.bola(0.045, Transform3D(Basis(), d * 0.885), 5, 4)
		return m.malla())


static func _gajo_de(de: float, a: float, r: float, dentro: bool) -> Array[PackedVector3Array]:
	var filas: Array[PackedVector3Array] = []
	var pasos := 4 if not dentro else 8
	for k in 10:
		var b := PI * 0.5 * k / 9.0
		var fila := PackedVector3Array()
		for i in pasos + 1:
			var u := i / float(pasos)
			var ang := lerpf(de, a, u if dentro else 1.0 - u)
			fila.append(Vector3(cos(ang) * cos(b), sin(b), sin(ang) * cos(b)) * r)
		filas.append(fila)
	return filas


## Cocotero de cinco metros, vencido hacia +Z, con los cocos arriba
static func cocotero() -> ArrayMesh:
	return ComunMalla.una("macedonia_cocotero", func() -> ArrayMesh:
		var m := ComunMalla.new()
		var c := PackedVector3Array()
		var g := PackedFloat32Array()
		for i in 11:
			var u := i / 10.0
			c.append(Vector3(0.12 * sin(u * 5.0), -0.5 + 4.9 * u, 1.05 * u * u))
			g.append(lerpf(0.27, 0.15, u) * (1.0 + 0.14 * (i % 2)))
		m.pinta(MADERA.darkened(0.08), ComunMalla.TABLA)
		m.tubo(c, g, 9, Transform3D(), 0.45)
		var copa := c[10]
		for i in 8:
			var filas: Array[PackedVector3Array] = []
			var largo := 2.15 if i % 2 == 0 else 1.75
			for k in 10:
				var u := 1.0 - k / 9.0
				var medio := 0.30 * sin(PI * clampf(0.10 + 0.86 * (1.0 - u), 0.0, 1.0)) * (1.0 if k % 2 == 0 else 0.66) + 0.02
				var y := 0.55 * sin(PI * 0.62 * u) - 1.15 * u * u
				filas.append(PackedVector3Array([Vector3(-medio, y - 0.16 * medio / 0.3, largo * u), Vector3(0.0, y + 0.03, largo * u), Vector3(medio, y - 0.16 * medio / 0.3, largo * u)]))
			m.pinta(HOJA if i % 2 == 0 else HOJA.darkened(0.16))
			m.tela(filas, Transform3D(Basis(Vector3.UP, TAU * i / 8.0 + 0.2), copa + Vector3.UP * 0.05), false, false, 0.03)
		m.pinta(PARDO, ComunMalla.PULIDO)
		for i in 3:
			var a := TAU * i / 3.0 + 0.5
			m.bola(0.19, Transform3D(Basis(), copa + Vector3(cos(a) * 0.24, -0.14, sin(a) * 0.24)), 10, 7)
		return m.malla())


## Ensaladera de loza boca abajo, de tres metros de boca
static func ensaladera() -> ArrayMesh:
	return ComunMalla.una("macedonia_ensaladera", func() -> ArrayMesh:
		var m := ComunMalla.new()
		m.pinta(LOZA, ComunMalla.PULIDO)
		m.torno(PackedVector2Array([Vector2(1.36, 0.0), Vector2(1.56, 0.0), Vector2(1.56, 0.10), Vector2(1.47, 0.16), Vector2(1.45, 0.42), Vector2(1.32, 0.80), Vector2(1.06, 1.12), Vector2(0.70, 1.32), Vector2(0.52, 1.36), Vector2(0.52, 1.50), Vector2(0.44, 1.52), Vector2(0.42, 1.42), Vector2(0.0, 1.42)]), Transform3D(), 28)
		# por dentro, en sombra: se le ve mientras cae
		m.pinta(LOZA.darkened(0.30))
		m.torno(PackedVector2Array([Vector2(0.0, 1.30), Vector2(0.62, 1.22), Vector2(0.96, 1.03), Vector2(1.22, 0.74), Vector2(1.34, 0.40), Vector2(1.36, 0.0)]), Transform3D(), 28)
		m.pinta(CORAL, ComunMalla.PULIDO)
		m.torno(PackedVector2Array([Vector2(1.44, 0.50), Vector2(1.465, 0.52), Vector2(1.40, 0.74), Vector2(1.36, 0.74)]), Transform3D(), 28)
		m.pinta(AMARILLO, ComunMalla.PULIDO)
		for i in 10:
			var a := TAU * i / 10.0
			m.bola(0.10, Transform3D(Basis(), Vector3(cos(a) * 1.23, 0.94, sin(a) * 1.23)), 7, 5)
		return m.malla())


## Cucharon de madera: el mango hacia +Y desde el origen y la pala abajo, de tres metros
static func cucharon() -> ArrayMesh:
	return ComunMalla.una("macedonia_cucharon", func() -> ArrayMesh:
		var m := ComunMalla.new()
		m.pinta(MADERA, ComunMalla.TABLA)
		m.placa(PackedVector2Array([Vector2(-0.09, 0.62), Vector2(0.09, 0.62), Vector2(0.075, 1.6), Vector2(0.11, 2.75), Vector2(0.0, 2.90), Vector2(-0.11, 2.75), Vector2(-0.075, 1.6)]), 0.15, Transform3D(), 0.03)
		m.hinchado(SiestaMalla.curva([Vector2(0.0, 0.0), Vector2(0.36, 0.24), Vector2(0.30, 0.62), Vector2(0.0, 0.80), Vector2(-0.30, 0.62), Vector2(-0.36, 0.24)], 3), 0.16, Transform3D(), 0.0, 3)
		return m.malla())


## Todas, para que se construyan en la carga y no al lanzar
static func muestra(padre: Node3D) -> void:
	var l: Array[ArrayMesh] = [uva(), cascara(), casco(0), casco(1), casco(2), cocotero(), ensaladera(), cucharon()]
	for i in 5:
		l.append(fruta(i))
	for m in l:
		padre.add_child(ComunMalla.pieza(m))
	for q: String in ["cascara", "gota", "astilla"]:
		ComunTrozos.malla(q)


# ---------------------------------------------------------------- iconos

static func dibuja(l: CanvasItem, cual: int, c: Vector2, r: float, col: Color, calado: Color) -> void:
	match cual:
		SANDIA:
			l.draw_circle(c, r * 0.86, col)
			for x: float in [-0.52, 0.0, 0.52]:
				var p := PackedVector2Array()
				for i in 9:
					var y := lerpf(-0.78, 0.78, i / 8.0)
					p.append(c + r * Vector2(x * sqrt(maxf(0.0, 1.0 - y * y * 1.25)) + 0.06 * sin(y * 11.0), y))
				l.draw_polyline(p, calado, r * 0.15, true)
		PLATANO:
			var fuera := PackedVector2Array()
			for i in 13:
				var a := lerpf(0.10, PI - 0.25, i / 12.0)
				fuera.append(c + r * (Vector2(0.0, -0.42) + Vector2(cos(a) * 1.02, sin(a) * 1.18)))
			for i in 13:
				var a := lerpf(PI - 0.25, 0.10, i / 12.0)
				fuera.append(c + r * (Vector2(0.02, -0.52) + Vector2(cos(a) * 0.92, sin(a) * 0.62)))
			l.draw_colored_polygon(fuera, col)
		COCO:
			l.draw_circle(c, r * 0.80, col)
			l.draw_arc(c, r * 0.52, PI * 0.9, PI * 1.6, 14, calado, r * 0.12, true)
			for i in 3:
				l.draw_line(c + r * Vector2(-0.10 + 0.10 * i, -0.74), c + r * Vector2(-0.30 + 0.30 * i, -1.08), col, r * 0.13, true)
		UVAS:
			for q: Array in [[0.0, 0.72], [-0.28, 0.24], [0.28, 0.24], [-0.54, -0.24], [0.0, -0.24], [0.54, -0.24]]:
				l.draw_circle(c + r * Vector2(q[0], q[1]), r * 0.30, calado)
				l.draw_circle(c + r * Vector2(q[0], q[1]), r * 0.255, col)
			l.draw_line(c + r * Vector2(0.0, -0.50), c + r * Vector2(0.10, -0.98), col, r * 0.13, true)
			l.draw_line(c + r * Vector2(0.10, -0.76), c + r * Vector2(0.52, -0.92), col, r * 0.22, true)
		PINA:
			var o := PackedVector2Array()
			for i in 22:
				var a := TAU * i / 22.0
				o.append(c + r * Vector2(cos(a) * 0.56, 0.32 + sin(a) * 0.70))
			l.draw_colored_polygon(o, col)
			for i in 3:
				var x := -0.36 + 0.36 * i
				l.draw_line(c + r * Vector2(x - 0.18, 0.74 - 0.1 * absf(x)), c + r * Vector2(x + 0.22, -0.14), calado, r * 0.08, true)
				l.draw_line(c + r * Vector2(x + 0.18, 0.74 - 0.1 * absf(x)), c + r * Vector2(x - 0.22, -0.14), calado, r * 0.08, true)
			for x: float in [-0.42, 0.0, 0.42]:
				l.draw_colored_polygon(PackedVector2Array([c + r * Vector2(x * 0.4 - 0.14, -0.30), c + r * Vector2(x * 0.4 + 0.14, -0.30), c + r * Vector2(x, -1.04 + absf(x) * 0.4)]), col)


## Color de lo que va calado en los iconos: el del fondo del boton
static func calado(activa: bool) -> Color:
	return FrutaMacedonia.FICHA[2] if activa else FrutaMacedonia.FICHA[1]
