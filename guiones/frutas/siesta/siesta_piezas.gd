class_name SiestaPiezas
extends RefCounted
## Las mallas de la fruta Siesta, una sola vez cada una: almohadon, pluma, oveja, valla, despertador, gorro de dormir, zeta, aro de bostezo y manta.
## Las que tienen perfil (oveja, reloj) miran hacia +X; el suelo esta en y = 0

const OSCURA := Color(0.21, 0.19, 0.36)      ## cara y patas de la oveja

static var _hechas := {}


static func _una(que: String, haz: Callable) -> ArrayMesh:
	if not _hechas.has(que):
		_hechas[que] = haz.call()
	return _hechas[que]


static func _gira(grados: Vector3, donde := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(grados * PI / 180.0), donde)


## Almohadon de 1,6 m. Se agarra por el origen y crece hacia +Y; las caras anchas miran a +Z y -Z
static func almohada() -> ArrayMesh:
	return _una("almohada", func() -> ArrayMesh:
		return SiestaMalla.new().pinta(SiestaMalla.CREMA, SiestaMalla.RAYAS) \
			.hinchado(SiestaMalla.cojin(0.80, 0.55, 0.13), 0.27, _gira(Vector3(0, 0, 90), Vector3(0, 0.72, 0)), 0.30, 5, 0.0, SiestaMalla.NOCHE, 0.8).malla())


## Pluma de 0,46 m, tumbada en XY y con el canon hacia -X
static func pluma() -> ArrayMesh:
	return _una("pluma", func() -> ArrayMesh:
		var p := SiestaMalla.curva([Vector2(-0.16, 0.01), Vector2(-0.08, 0.075), Vector2(0.06, 0.10), Vector2(0.17, 0.075), Vector2(0.25, 0.0), Vector2(0.15, -0.055), Vector2(0.05, -0.085), Vector2(0.02, -0.045), Vector2(-0.03, -0.08), Vector2(-0.11, -0.05)], 2)
		var nervio := PackedVector2Array([Vector2(-0.15, 0.011), Vector2(-0.15, -0.011), Vector2(0.18, -0.003), Vector2(0.18, 0.003)])
		return SiestaMalla.new().pinta(SiestaMalla.CREMA).placa(p, 0.05, Transform3D(), 0.02, 0.001) \
			.pinta(SiestaMalla.LAVANDA).placa(PackedVector2Array([Vector2(-0.26, 0.014), Vector2(-0.26, -0.014), Vector2(-0.13, -0.012), Vector2(-0.13, 0.012)]), 0.03, Transform3D(), 0.004, 0.001) \
			.calca(nervio, Transform3D(Basis(), Vector3(0, 0, 0.027))).calca(nervio, Transform3D(Basis(Vector3.UP, PI).scaled_local(Vector3(-1, 1, 1)), Vector3(0, 0, -0.027))).malla())


## Oveja de perfil, 1,2 m de largo: lana de una pieza, cabeza y patas recortadas. Va dormida. Patas de delante con bisagra 1 y de atras con -1
static func oveja() -> ArrayMesh:
	return _una("oveja", func() -> ArrayMesh:
		var m := SiestaMalla.new()
		# patas: las del lado de la camara y las del otro, un poco adelantadas
		var pata := PackedVector2Array([Vector2(-0.062, 0.10), Vector2(0.062, 0.10), Vector2(0.040, -0.15), Vector2(0.074, -0.27), Vector2(-0.056, -0.27), Vector2(-0.038, -0.15)])
		for z: float in [0.14, -0.14]:
			for x: float in [0.24, -0.26]:
				var donde := Vector3(x + z * 0.35, 0.27, z)
				m.bisagra(donde, signf(x)).pinta(OSCURA).placa(pata, 0.10, Transform3D(Basis(), donde), 0.018, 0.001)
		m.bisagra()
		m.pinta(SiestaMalla.LANA, SiestaMalla.RIZOS).hinchado(SiestaMalla.nube(0.345, 0.205, 9, 0.150, 0.30, 54), 0.32, Transform3D(Basis(), Vector3(0.0, 0.56, 0.0)), 0.16, 2, 0.55, Color(0, 0, 0, 0), 0.8)
		m.pinta(SiestaMalla.LANA).hinchado(SiestaMalla.nube(0.035, 0.030, 4, 0.052, 0.2, 12), 0.08, Transform3D(Basis(), Vector3(-0.525, 0.68, 0.0)), 0.0, 1)
		# cabeza: hocico largo hacia delante y abajo
		var cara := SiestaMalla.curva([Vector2(-0.09, 0.03), Vector2(-0.03, 0.145), Vector2(0.08, 0.16), Vector2(0.17, 0.09), Vector2(0.29, -0.09), Vector2(0.285, -0.165), Vector2(0.19, -0.19), Vector2(0.02, -0.12)], 2)
		var cuello := Vector3(0.47, 0.74, 0.0)
		m.pinta(OSCURA).hinchado(cara, 0.125, Transform3D(Basis(), cuello), 0.06, 2, 0.0, Color(0, 0, 0, 0), 0.7)
		m.pinta(SiestaMalla.LANA).hinchado(SiestaMalla.nube(0.080, 0.052, 5, 0.070, 0.1, 20), 0.13, Transform3D(Basis(), cuello + Vector3(-0.01, 0.17, 0.0)), 0.03, 2, 0.5)
		# ojo cerrado: una sonrisa clara
		var ojo := PackedVector2Array()
		for i in 6:
			var a := PI * (1.06 + 0.88 * i / 5.0)
			ojo.append(Vector2(cos(a), sin(a)) * 0.062)
		for i in 6:
			var a := PI * (1.94 - 0.88 * i / 5.0)
			ojo.append(Vector2(cos(a) * 0.062, sin(a) * 0.036 + 0.006))
		var oreja := PackedVector2Array([Vector2(0.03, 0.02), Vector2(-0.07, 0.06), Vector2(-0.19, 0.01), Vector2(-0.23, -0.075), Vector2(-0.11, -0.065), Vector2(-0.01, -0.045)])
		for s: float in [1.0, -1.0]:
			m.pinta(SiestaMalla.CREMA).calca(ojo, Transform3D(Basis() if s > 0.0 else Basis.from_scale(Vector3(1, 1, -1)), cuello + Vector3(0.085, 0.055, 0.128 * s)))
			m.pinta(OSCURA.lightened(0.14)).placa(oreja, 0.06, Transform3D(Basis(Vector3.UP, 0.45 * s), cuello + Vector3(-0.02, 0.06, 0.135 * s)), 0.02, 0.001)
		return m.malla())


## Tramo de valla de 2,1 m a lo largo de Z, de cara a +X
static func valla() -> ArrayMesh:
	return _una("valla", func() -> ArrayMesh:
		var m := SiestaMalla.new()
		var tabla := func(largo: float, alto: float, tuerce: float) -> PackedVector2Array:
			return PackedVector2Array([Vector2(-largo * 0.5, -alto * 0.5 + tuerce), Vector2(-largo * 0.17, -alto * 0.5), Vector2(largo * 0.21, -alto * 0.5 - tuerce), Vector2(largo * 0.5, -alto * 0.44), Vector2(largo * 0.5 + tuerce, alto * 0.42), Vector2(largo * 0.12, alto * 0.5), Vector2(-largo * 0.2, alto * 0.5 + tuerce), Vector2(-largo * 0.5 - tuerce, alto * 0.46)])
		var cara := Basis(Vector3.UP, PI * 0.5)
		m.pinta(SiestaMalla.MADERA, SiestaMalla.VETA)
		m.placa(tabla.call(2.1, 0.135, 0.012), 0.06, Transform3D(cara * Basis(Vector3.BACK, 0.035), Vector3(0.0, 0.62, 0.0)))
		m.placa(tabla.call(2.05, 0.135, -0.014), 0.06, Transform3D(cara * Basis(Vector3.BACK, -0.05), Vector3(0.0, 0.33, 0.0)))
		var poste := PackedVector2Array([Vector2(-0.075, -0.05), Vector2(0.075, -0.05), Vector2(0.082, 0.80), Vector2(0.0, 0.93), Vector2(-0.082, 0.79)])
		m.pinta(SiestaMalla.MADERA.darkened(0.16), SiestaMalla.VETA)
		for z: float in [-0.78, 0.0, 0.78]:
			m.placa(poste, 0.09, Transform3D(cara * Basis(Vector3.BACK, z * 0.06), Vector3(0.055, 0.0, z)))
		return m.malla())


## Despertador de 1,45 m con la esfera por las dos caras (+Z y -Z), dos campanas y zapatillas. Anda hacia +X: pierna de delante con bisagra 1 y la otra -1
static func reloj() -> ArrayMesh:
	return _una("reloj", func() -> ArrayMesh:
		var m := SiestaMalla.new()
		var centro := Vector3(0.0, 0.90, 0.0)
		# piernas con zapatilla de andar por casa
		var zapato := SiestaMalla.curva([Vector2(-0.12, -0.26), Vector2(-0.13, -0.17), Vector2(-0.03, -0.12), Vector2(0.10, -0.15), Vector2(0.21, -0.18), Vector2(0.24, -0.25), Vector2(0.10, -0.275)], 3)
		for i in 2:
			var s := 1.0 if i == 0 else -1.0
			var cadera := Vector3(0.0, 0.47, 0.12 * s)
			m.bisagra(cadera, s)
			m.pinta(SiestaMalla.NOCHE).placa(PackedVector2Array([Vector2(-0.05, 0.12), Vector2(0.05, 0.12), Vector2(0.044, -0.28), Vector2(-0.044, -0.28)]), 0.10, Transform3D(Basis(), cadera), 0.012)
			m.pinta(SiestaMalla.CORAL).hinchado(zapato, 0.085, Transform3D(Basis(), cadera + Vector3(0.0, -0.19, 0.0)), 0.07, 3)
			m.pinta(SiestaMalla.CREMA).hinchado(SiestaMalla.nube(0.018, 0.018, 5, 0.036, 0.0, 15), 0.05, Transform3D(Basis(), cadera + Vector3(0.10, -0.315, 0.0)), 0.0, 2)
		m.bisagra()
		# caja
		var tumba := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), centro)
		m.pinta(SiestaMalla.LAVANDA).torno(PackedVector2Array([Vector2(0.0, -0.155), Vector2(0.385, -0.155), Vector2(0.40, -0.19), Vector2(0.455, -0.19), Vector2(0.485, -0.12), Vector2(0.485, 0.12), Vector2(0.455, 0.19), Vector2(0.40, 0.19), Vector2(0.385, 0.155), Vector2(0.0, 0.155)]), tumba, 28)
		for s: float in [1.0, -1.0]:
			_esfera(m, centro + Vector3(0, 0, 0.162 * s), 0.385, s)
		# campanas, macillo y asa
		for s: float in [1.0, -1.0]:
			var eje := Basis(Vector3.BACK, -0.62 * s)
			m.pinta(SiestaMalla.ORO).torno(PackedVector2Array([Vector2(0.0, 0.02), Vector2(0.19, 0.0), Vector2(0.215, 0.025), Vector2(0.20, 0.09), Vector2(0.145, 0.17), Vector2(0.06, 0.215), Vector2(0.045, 0.25), Vector2(0.0, 0.27)]), Transform3D(eje, centro + eje * Vector3(0, 0.50, 0)), 16)
			m.pinta(SiestaMalla.NOCHE).torno(PackedVector2Array([Vector2(0.035, -0.07), Vector2(0.035, 0.03)]), Transform3D(eje, centro + eje * Vector3(0, 0.50, 0)), 8)
		var asa := PackedVector3Array()
		var gordo := PackedFloat32Array()
		for i in 9:
			var a := PI * (0.80 - 0.60 * i / 8.0)
			asa.append(centro + Vector3(cos(a) * 0.34, 0.34 + sin(a) * 0.48, 0.0))
			gordo.append(0.030)
		m.pinta(SiestaMalla.NOCHE).tubo(asa, gordo, 7)
		m.placa(PackedVector2Array([Vector2(-0.022, 0.0), Vector2(0.022, 0.0), Vector2(0.022, 0.15), Vector2(0.06, 0.17), Vector2(0.06, 0.24), Vector2(-0.06, 0.24), Vector2(-0.06, 0.17), Vector2(-0.022, 0.15)]), 0.07, Transform3D(Basis(), centro + Vector3(0, 0.46, 0)), 0.008)
		return m.malla())


## Disco con la esfera dibujada: UV de -1 a 1
static func _esfera(m: SiestaMalla, donde: Vector3, r: float, s: float) -> void:
	m.pinta(SiestaMalla.CREMA, SiestaMalla.ESFERA)
	var n := 28
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var p := [Vector2.ZERO, Vector2(cos(a), sin(a)), Vector2(cos(b), sin(b))]
		for k: int in ([0, 2, 1] if s > 0.0 else [0, 1, 2]):
			m._punto(donde + Vector3(p[k].x * r, p[k].y * r, 0.0), Vector3(0, 0.25, s), SiestaMalla.CREMA, Vector2(p[k].x * s, p[k].y))


## Campana suelta y muelle, para cuando revienta
static func campana() -> ArrayMesh:
	return _una("campana", func() -> ArrayMesh:
		return SiestaMalla.new().pinta(SiestaMalla.ORO).torno(PackedVector2Array([Vector2(0.0, 0.02), Vector2(0.19, 0.0), Vector2(0.215, 0.025), Vector2(0.20, 0.09), Vector2(0.145, 0.17), Vector2(0.06, 0.215), Vector2(0.045, 0.25), Vector2(0.0, 0.27)]), Transform3D(Basis(), Vector3(0, -0.12, 0)), 14).malla())


## Rayo de ruido: garabato gordo de un metro que apunta a +X
static func rayo() -> ArrayMesh:
	return _una("rayo", func() -> ArrayMesh:
		var eje := [Vector2(-0.50, 0.02), Vector2(-0.26, 0.15), Vector2(-0.08, -0.11), Vector2(0.17, 0.12), Vector2(0.50, -0.03)]
		var p := PackedVector2Array()
		for i in 5:
			p.append(eje[i] + Vector2(0.03, [0.03, 0.095, 0.095, 0.075, 0.0][i]))
		for i in range(4, -1, -1):
			p.append(eje[i] - Vector2(0.03, [0.03, 0.095, 0.095, 0.075, 0.012][i]))
		return SiestaMalla.new().pinta(SiestaMalla.ORO).placa(p, 0.10, Transform3D(), 0.016).malla())


## Gorro de dormir: se cala en el origen, sube y cae hacia +X, con borla
static func gorro() -> ArrayMesh:
	return _una("gorro", func() -> ArrayMesh:
		var c := ZarzaMalla.curva([Vector3(0.0, 0.02, 0.0), Vector3(0.01, 0.16, 0.0), Vector3(0.09, 0.31, 0.0), Vector3(0.24, 0.34, 0.0), Vector3(0.36, 0.23, 0.0), Vector3(0.40, 0.08, 0.0)], 12)
		var r := PackedFloat32Array()
		for i in c.size():
			r.append(lerpf(0.165, 0.030, pow(float(i) / (c.size() - 1), 0.85)))
		var m := SiestaMalla.new()
		m.pinta(SiestaMalla.NOCHE).tubo(c, r, 12)
		m.pinta(SiestaMalla.CREMA).torno(PackedVector2Array([Vector2(0.150, -0.05), Vector2(0.200, -0.045), Vector2(0.215, 0.0), Vector2(0.195, 0.045), Vector2(0.150, 0.05)]), Transform3D(), 14)
		m.pinta(SiestaMalla.LAVANDA).hinchado(SiestaMalla.nube(0.050, 0.050, 6, 0.056, 0.0, 24), 0.10, Transform3D(Basis(), Vector3(0.405, 0.03, 0.0)), 0.0, 2, 0.5)
		return m.malla())


## Una zeta gorda de un metro de alto
static func zeta() -> ArrayMesh:
	return _una("zeta", func() -> ArrayMesh:
		var p := PackedVector2Array([Vector2(-0.40, 0.50), Vector2(0.43, 0.50), Vector2(0.43, 0.24), Vector2(-0.02, -0.22), Vector2(0.45, -0.22), Vector2(0.45, -0.50), Vector2(-0.45, -0.50), Vector2(-0.45, -0.26), Vector2(0.02, 0.22), Vector2(-0.40, 0.22)])
		return SiestaMalla.new().pinta(SiestaMalla.LAVANDA).placa(p, 0.24, Transform3D(), 0.05).malla())


## La «O» de un bostezo, de un metro de radio, en el plano XY
static func aro() -> ArrayMesh:
	return _una("aro", func() -> ArrayMesh:
		return SiestaMalla.new().pinta(SiestaMalla.LAVANDA).toro(0.62, 0.78, 0.22, Transform3D(), 24, 7).malla())


## La manta de cuadros. estado: 0 hasta la cabeza, con la cara asomando; 1 por el cuello, 2 por la cintura, 3 en el suelo. La cara mira hacia +Z
static func manta(estado: int) -> ArrayMesh:
	return _una("manta%d" % estado, func() -> ArrayMesh:
		# de abajo arriba: altura, radio, cuanto se arruga, media abertura por delante cuanto se echa hacia
		# delante (quien duerme va encorvado) y cuanto baja por ese lado, para que asome la cara
		var perfil: Array = [
			[[0.0, 0.80, 0.13, 0.0, 0.04], [0.09, 0.74, 0.12, 0.0, 0.05], [0.32, 0.66, 0.09, 0.0, 0.08], [0.56, 0.59, 0.06, 0.02, 0.13], [0.74, 0.52, 0.045, 0.26, 0.17], [0.90, 0.46, 0.03, 0.52, 0.20], [1.06, 0.40, 0.02, 0.62, 0.21], [1.19, 0.32, 0.015, 0.56, 0.20], [1.29, 0.20, 0.0, 0.40, 0.17], [1.345, 0.09, 0.0, 0.2, 0.13], [1.36, 0.01, 0.0, 0.0, 0.10]],
			[[0.0, 0.84, 0.14, 0.0, 0.04], [0.09, 0.78, 0.13, 0.0, 0.05], [0.30, 0.69, 0.10, 0.0, 0.08], [0.52, 0.61, 0.08, 0.0, 0.12], [0.70, 0.54, 0.07, 0.0, 0.16], [0.80, 0.47, 0.07, 0.0, 0.19, 0.05], [0.87, 0.40, 0.08, 0.0, 0.20, 0.10], [0.91, 0.34, 0.09, 0.0, 0.20, 0.13], [0.88, 0.27, 0.05, 0.0, 0.20, 0.12]],
			[[0.0, 0.90, 0.15, 0.0, 0.04], [0.08, 0.84, 0.14, 0.0, 0.05], [0.24, 0.73, 0.12, 0.0, 0.07], [0.38, 0.64, 0.11, 0.0, 0.09], [0.48, 0.57, 0.12, 0.0, 0.10], [0.54, 0.50, 0.13, 0.0, 0.10], [0.52, 0.41, 0.08, 0.0, 0.10]],
			[[0.0, 1.05, 0.16, 0.0, 0.0], [0.07, 0.96, 0.15, 0.0, 0.0], [0.15, 0.80, 0.18, 0.0, 0.0], [0.19, 0.62, 0.22, 0.0, 0.0], [0.13, 0.46, 0.20, 0.0, 0.0], [0.10, 0.25, 0.10, 0.0, 0.0], [0.12, 0.01, 0.0, 0.0, 0.0]],
		][estado]
		var n := 41
		var filas: Array[PackedVector3Array] = []
		for q: Array in perfil:
			var fila := PackedVector3Array()
			for k in n:
				var a := lerpf(float(q[3]) + 0.0001, TAU - float(q[3]) - 0.0001, float(k) / (n - 1))
				var r := float(q[1]) * (1.0 + float(q[2]) * (0.62 * cos(a * 8.0 + 0.6) + 0.38 * cos(a * 5.0 + 2.1 + float(q[0]) * 2.0)))
				# el angulo cero mira a +Z y avanza hacia +X: contra las agujas del reloj visto desde arriba
				fila.append(Vector3(sin(a) * r, float(q[0]) - (float(q[5]) * cos(a) if q.size() > 5 else 0.0), cos(a) * r + float(q[4])))
			filas.append(fila)
		var m := SiestaMalla.new().pinta(SiestaMalla.LAVANDA, SiestaMalla.CUADROS).tela(filas, Transform3D(), false, false, 0.02, 3.3)
		# los cuadros, del mismo ancho en toda la vuelta
		for i in m._uv.size():
			m._uv[i].x *= 11.0
		return m.malla())
