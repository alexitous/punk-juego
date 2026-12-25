class_name DerriboPiezas
extends RefCounted
## Las mallas de la fruta Derribo: el cazo, la bola con su cadena y su pluma, el martillo, la valla de obra y la fachada, entera y rota. Una vez cada una.

const AMARILLO := Color(0.98, 0.74, 0.13)
const NEGRO := Color(0.13, 0.12, 0.13)
const ACERO := Color(0.60, 0.63, 0.68)
const ACERO_OSCURO := Color(0.36, 0.38, 0.43)
const YESO := Color(0.93, 0.83, 0.67)
const LADRILLO := Color(0.74, 0.37, 0.27)
const TEJA := Color(0.80, 0.38, 0.25)
const PIEDRA := Color(0.66, 0.62, 0.57)
const MADERA := Color(0.62, 0.43, 0.28)
const POSTIGO := Color(0.22, 0.50, 0.53)
const HONDO := Color(0.13, 0.11, 0.14)
const NARANJA := Color(0.96, 0.47, 0.13)

## Color del cascote segun de que era lo roto (Destrozos.De). Una casa los da de tres clases
const DE := [Color(0.76, 0.45, 0.30), Color(0.68, 0.47, 0.30), Color(0.82, 0.37, 0.35), Color(0.47, 0.50, 0.56), Color(0.68, 0.64, 0.59), Color(0.43, 0.60, 0.32), Color(0.84, 0.72, 0.49), Color(0.68, 0.64, 0.59)]
const DE_CASA := [YESO, LADRILLO, PIEDRA, TEJA]

const ANCHO := 5.2             ## de la fachada
const ALTO := 6.0


static func _rueda(m: ComunMalla, r: float, largo: float, donde: Transform3D, lados := 14) -> void:
	m.torno(PackedVector2Array([Vector2(0.0, -largo * 0.5), Vector2(r, -largo * 0.5), Vector2(r, largo * 0.5), Vector2(0.0, largo * 0.5)]), donde, lados)


## El codo en -Y y la boca del cazo hacia +X. El origen, en la muneca
static func cazo() -> ArrayMesh:
	return ComunMalla.una("derribo_cazo", func() -> ArrayMesh:
		var m := ComunMalla.new()
		m.pinta(AMARILLO, ComunMalla.PULIDO)
		m.caja(Vector3(0.22, 0.44, 0.24), ComunMalla.en(Vector3(0, -0.17, 0)), 0.04)
		m.pinta(ACERO, ComunMalla.METAL)
		_rueda(m, 0.050, 0.56, ComunMalla.en(Vector3(-0.17, -0.06, 0)), 10)
		m.pinta(NEGRO)
		_rueda(m, 0.15, 0.46, ComunMalla.en(Vector3(0, 0.10, 0), Vector3(90, 0, 0)), 16)
		_rueda(m, 0.075, 0.24, ComunMalla.en(Vector3(-0.17, -0.30, 0)), 10)
		m.pinta(AMARILLO, ComunMalla.PELIGRO)
		m.placa(PackedVector2Array([Vector2(-0.26, 0.08), Vector2(0.20, 0.04), Vector2(0.50, 0.70), Vector2(0.20, 0.92), Vector2(-0.16, 0.82), Vector2(-0.42, 0.46)]), 1.04, Transform3D(), 0.05)
		m.pinta(HONDO)
		m.caja(Vector3(0.05, 0.62, 0.86), ComunMalla.en(Vector3(0.352, 0.375, 0), Vector3(0, 0, -24.4)), 0.01)
		m.pinta(ACERO, ComunMalla.METAL)
		for i in 4:
			m.placa(PackedVector2Array([Vector2(-0.10, -0.02), Vector2(0.10, -0.06), Vector2(0.13, 0.26)]), 0.16, ComunMalla.en(Vector3(0.47, 0.70, -0.39 + 0.26 * i)), 0.02)
		return m.malla())


## De radio 1, con el aro de la cadena arriba
static func bola() -> ArrayMesh:
	return ComunMalla.una("derribo_bola", func() -> ArrayMesh:
		var m := ComunMalla.new()
		m.pinta(ACERO_OSCURO, ComunMalla.METAL)
		m.bola(1.0, Transform3D(), 26, 15)
		m.pinta(AMARILLO, ComunMalla.PELIGRO)
		m.torno(PackedVector2Array([Vector2(1.0, -0.15), Vector2(1.035, -0.13), Vector2(1.035, 0.13), Vector2(1.0, 0.15)]), Transform3D(), 30)
		m.pinta(NEGRO)
		_rueda(m, 0.26, 0.24, ComunMalla.en(Vector3(0, 1.04, 0)), 14)
		return m.malla())


## Un eslabon de 0,5 m, a lo largo de Y
static func eslabon() -> ArrayMesh:
	return ComunMalla.una("derribo_eslabon", func() -> ArrayMesh:
		var m := ComunMalla.new()
		m.pinta(ACERO, ComunMalla.METAL)
		m.toro(0.13, 0.24, 0.055, Transform3D(), 10, 4)      # van quince
		return m.malla())


## La punta de la pluma de la grua: la polea en el origen y el brazo hacia arriba y hacia -Z
static func pluma() -> ArrayMesh:
	return ComunMalla.una("derribo_pluma", func() -> ArrayMesh:
		var m := ComunMalla.new()
		m.pinta(NEGRO)
		_rueda(m, 0.36, 0.22, ComunMalla.en(Vector3.ZERO, Vector3(0, 0, 90)), 18)
		var g := ComunMalla.en(Vector3.ZERO, Vector3(-38, 0, 0))
		m.pinta(AMARILLO, ComunMalla.PULIDO)
		for x: float in [-0.26, 0.26]:
			for z: float in [-0.20, 0.20]:
				m.caja(Vector3(0.12, 7.0, 0.12), g * Transform3D(Basis(), Vector3(x, 3.4, z)), 0.02)
		for i in 7:
			m.caja(Vector3(0.09, 1.12, 0.09), g * ComunMalla.en(Vector3(0, 0.5 + i, 0.20), Vector3(0, 0, 28 if i % 2 == 0 else -28)), 0.015)
		return m.malla())


## La punta en el origen y el mando arriba, a 1,15 m
static func martillo() -> ArrayMesh:
	return ComunMalla.una("derribo_martillo", func() -> ArrayMesh:
		# gordo a proposito: por detras lo tapa quien lo lleva, y tiene que asomar por los dos lados
		var m := ComunMalla.new()
		m.pinta(ACERO, ComunMalla.METAL)
		m.torno(PackedVector2Array([Vector2(0.0, -0.10), Vector2(0.05, 0.02), Vector2(0.09, 0.40), Vector2(0.0, 0.40)]), Transform3D(), 10)
		m.pinta(NEGRO)
		_rueda(m, 0.21, 0.12, ComunMalla.en(Vector3(0, 0.41, 0)), 18)
		_rueda(m, 0.27, 0.10, ComunMalla.en(Vector3(0, 1.00, 0)), 18)
		m.pinta(AMARILLO, ComunMalla.PELIGRO)
		_rueda(m, 0.30, 0.50, ComunMalla.en(Vector3(0, 0.71, 0)), 20)
		# los dos cilindros de los lados
		m.pinta(ACERO, ComunMalla.METAL)
		for s: float in [-1.0, 1.0]:
			_rueda(m, 0.10, 0.44, ComunMalla.en(Vector3(s * 0.38, 0.70, 0)), 12)
		m.pinta(AMARILLO, ComunMalla.PULIDO)
		_rueda(m, 0.065, 1.02, ComunMalla.en(Vector3(0, 1.13, 0), Vector3(0, 0, 90)), 12)
		m.pinta(NEGRO)
		for s: float in [-1.0, 1.0]:
			_rueda(m, 0.085, 0.24, ComunMalla.en(Vector3(s * 0.42, 1.13, 0), Vector3(0, 0, 90)), 12)
		return m.malla())


static func _pedruscos(m: ComunMalla, sitios: Array) -> void:
	for i in sitios.size():
		var q: Array = sitios[i]
		m.pinta(DE_CASA[i % 4] if i % 3 != 2 else PIEDRA)
		m.icosfera_tosca(q[3], 11 + i, ComunMalla.en(Vector3(q[0], q[1], q[2]), Vector3(20.0 * i, 57.0 * i, 13.0 * i)))


## Valla de obra con el cascote al pie. El frente, hacia +Z
static func valla() -> ArrayMesh:
	return ComunMalla.una("derribo_valla", func() -> ArrayMesh:
		var m := ComunMalla.new()
		m.pinta(AMARILLO, ComunMalla.PELIGRO)
		m.caja(Vector3(2.50, 0.32, 0.09), ComunMalla.en(Vector3(0, 1.30, 0)), 0.02)
		m.caja(Vector3(2.50, 0.32, 0.09), ComunMalla.en(Vector3(0, 0.84, 0)), 0.02)
		m.pinta(ACERO, ComunMalla.METAL)
		for s: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				m.caja(Vector3(0.09, 1.56, 0.07), ComunMalla.en(Vector3(s * 0.98, 0.74, z * 0.16), Vector3(z * -13.0, 0, 0)), 0.015)
		m.pinta(NARANJA, ComunMalla.PULIDO)
		for s: float in [-1.0, 1.0]:
			m.bola(0.13, ComunMalla.en(Vector3(s * 0.98, 1.64, 0)), 12, 8)
		_pedruscos(m, [[-1.05, 0.22, 0.22, 0.34], [-0.42, 0.26, 0.30, 0.40], [0.24, 0.20, 0.36, 0.33], [0.86, 0.26, 0.24, 0.40], [-0.76, 0.52, 0.12, 0.27], [0.52, 0.56, 0.12, 0.30], [-0.08, 0.54, 0.14, 0.26], [1.20, 0.14, 0.42, 0.22], [-1.26, 0.12, 0.44, 0.21]])
		return m.malla())


static func _ventana(m: ComunMalla, x: float, y: float) -> void:
	m.pinta(PIEDRA)
	m.caja(Vector3(1.02, 1.36, 0.12), ComunMalla.en(Vector3(x, y, 0.22)), 0.02)
	m.pinta(HONDO)
	m.caja(Vector3(0.78, 1.10, 0.12), ComunMalla.en(Vector3(x, y, 0.255)), 0.01)
	m.pinta(MADERA)
	m.caja(Vector3(0.06, 1.10, 0.05), ComunMalla.en(Vector3(x, y, 0.32)), 0.008)
	m.pinta(POSTIGO, ComunMalla.TABLA)
	for s: float in [-1.0, 1.0]:
		m.caja(Vector3(0.40, 1.16, 0.07), ComunMalla.en(Vector3(x + s * 0.72, y, 0.29), Vector3(0, s * -12.0, 0)), 0.015)


## Los pies en el origen y la cara hacia +Z
static func fachada() -> ArrayMesh:
	return ComunMalla.una("derribo_fachada", func() -> ArrayMesh:
		var m := ComunMalla.new()
		m.pinta(YESO)
		m.caja(Vector3(ANCHO, ALTO - 0.6, 0.44), ComunMalla.en(Vector3(0, (ALTO - 0.6) * 0.5, 0)), 0.04)
		m.pinta(PIEDRA)
		m.caja(Vector3(ANCHO + 0.12, 0.62, 0.56), ComunMalla.en(Vector3(0, 0.31, 0)), 0.05)
		m.caja(Vector3(ANCHO + 0.20, 0.22, 0.60), ComunMalla.en(Vector3(0, 3.02, 0)), 0.04)
		m.caja(Vector3(1.44, 2.36, 0.14), ComunMalla.en(Vector3(0, 1.18, 0.23)), 0.03)
		m.pinta(MADERA, ComunMalla.TABLA)
		m.caja(Vector3(1.12, 2.10, 0.12), ComunMalla.en(Vector3(0, 1.06, 0.28)), 0.02)
		for x: float in [-1.68, 1.68]:
			_ventana(m, x, 1.72)
		for x: float in [-1.68, 0.0, 1.68]:
			_ventana(m, x, 4.24)
		m.pinta(TEJA)
		m.caja(Vector3(ANCHO + 0.50, 0.24, 1.02), ComunMalla.en(Vector3(0, ALTO - 0.42, 0.06), Vector3(10, 0, 0)), 0.04)
		for i in 9:
			_rueda(m, 0.17, 1.06, ComunMalla.en(Vector3((i - 4) * 0.66, ALTO - 0.30, 0.06), Vector3(100, 0, 0)), 8)
		# desconchones, por los que asoma el ladrillo
		m.pinta(LADRILLO)
		m.placa(PackedVector2Array([Vector2(-0.52, -0.20), Vector2(-0.10, -0.38), Vector2(0.44, -0.16), Vector2(0.56, 0.22), Vector2(0.06, 0.40), Vector2(-0.38, 0.24)]), 0.10, ComunMalla.en(Vector3(-0.86, 2.72, 0.19)), 0.02)
		m.placa(PackedVector2Array([Vector2(-0.40, -0.44), Vector2(0.26, -0.34), Vector2(0.42, 0.16), Vector2(0.02, 0.50), Vector2(-0.34, 0.20)]), 0.10, ComunMalla.en(Vector3(2.18, 3.62, 0.19)), 0.02)
		# por detras se le ven las vigas: es lo que queda a la vista al caer
		m.pinta(MADERA, ComunMalla.TABLA)
		for y: float in [1.1, 3.0, 4.9]:
			m.caja(Vector3(ANCHO - 0.3, 0.26, 0.18), ComunMalla.en(Vector3(0, y, -0.26)), 0.03)
		return m.malla())


## Las grietas, que se le abren antes de caer
static func grietas() -> ArrayMesh:
	return ComunMalla.una("derribo_grietas", func() -> ArrayMesh:
		var m := ComunMalla.new()
		m.pinta(Comun.TINTA)
		for r: Array in [[Vector2(-2.3, 0.7), Vector2(-1.1, 1.0), Vector2(-0.9, 2.5), Vector2(0.4, 2.9), Vector2(0.8, 3.4)], [Vector2(2.4, 0.9), Vector2(1.0, 1.2), Vector2(0.9, 2.6), Vector2(0.4, 2.9)], [Vector2(0.8, 3.4), Vector2(0.85, 4.9), Vector2(1.5, 5.3)], [Vector2(-0.9, 2.5), Vector2(-0.85, 4.6), Vector2(-1.9, 5.2)]]:
			for i in r.size() - 1:
				var a: Vector2 = r[i]
				var b: Vector2 = r[i + 1]
				var d := b - a
				m.caja(Vector3(0.10, d.length() + 0.06, 0.05), Transform3D(Basis(Vector3.BACK, d.angle() - PI * 0.5), Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, 0.245)), 0.01)
		return m.malla())


## Lo que queda en el suelo: losas partidas en el sitio de la fachada, de los pies (z = 0) hacia +Z
static func losas() -> ArrayMesh:
	return ComunMalla.una("derribo_losas", func() -> ArrayMesh:
		var m := ComunMalla.new()
		var echa := Basis(Vector3.RIGHT, PI * 0.5)
		var i := 0
		for q: Array in [
			[[-2.5, 0.2], [-0.5, 0.1], [-0.8, 1.7], [-1.6, 2.1], [-2.6, 1.6]], [[-0.3, 0.1], [2.5, 0.2], [2.5, 1.5], [1.0, 2.0], [-0.5, 1.6]],
			[[-2.6, 1.9], [-1.5, 2.4], [-0.9, 4.0], [-2.5, 4.1]], [[-1.2, 2.2], [0.9, 2.3], [1.2, 3.8], [-0.5, 4.2]],
			[[1.2, 2.2], [2.6, 1.8], [2.5, 4.0], [1.5, 3.9]], [[-2.5, 4.4], [-0.4, 4.4], [-0.6, 5.7], [-2.4, 5.6]], [[-0.1, 4.4], [2.5, 4.3], [2.3, 5.7], [-0.2, 5.8]]]:
			var s := PackedVector2Array()
			var c := Vector2.ZERO
			for p: Array in q:
				c += Vector2(p[0], p[1]) / q.size()
			for p: Array in q:
				s.append(Vector2(p[0], p[1]) - c)
			m.pinta([YESO, YESO, LADRILLO, YESO, PIEDRA, YESO, TEJA][i])
			var ladea := Basis.from_euler(Vector3(0.10 * sin(i * 2.4), 0.05 * cos(i * 1.7), 0.11 * cos(i * 3.1)))
			m.placa(s, 0.30, Transform3D(ladea * echa, Vector3(c.x, 0.20 + 0.05 * (i % 3), c.y)), 0.05)
			i += 1
		m.pinta(MADERA, ComunMalla.TABLA)
		m.caja(Vector3(3.4, 0.22, 0.24), ComunMalla.en(Vector3(-0.5, 0.52, 2.1), Vector3(4, 14, 5)), 0.03)
		m.caja(Vector3(2.8, 0.22, 0.24), ComunMalla.en(Vector3(0.9, 0.50, 4.2), Vector3(-3, -21, -6)), 0.03)
		_pedruscos(m, [[-2.0, 0.42, 2.9, 0.30], [1.8, 0.44, 3.0, 0.34], [0.2, 0.46, 1.2, 0.26], [-0.3, 0.44, 5.2, 0.28], [2.1, 0.42, 5.0, 0.24]])
		return m.malla())


static func muestra(padre: Node3D) -> void:
	for m: ArrayMesh in [cazo(), bola(), eslabon(), pluma(), martillo(), valla(), fachada(), grietas(), losas()]:
		padre.add_child(ComunMalla.pieza(m))


static func calado(activa: bool) -> Color:
	return FrutaDerribo.FICHA[2] if activa else FrutaDerribo.FICHA[1]
