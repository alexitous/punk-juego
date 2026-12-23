class_name PliegoFiguras
extends RefCounted
## Las figuras de papel de la fruta Pliego. Cada malla se construye una vez y se comparte. Miran hacia +Z y sus medidas van en metros.

static var _hechas := {}


static func _una(nombre: String, como: Callable) -> ArrayMesh:
	if not _hechas.has(nombre):
		_hechas[nombre] = como.call()
	return _hechas[nombre]


# ---------------------------------------------------------------- avion

## Flecha de papel de un metro de largo. Va en blanco: el color lo pone cada copia
static func avion() -> ArrayMesh:
	return _una("avion", func() -> ArrayMesh:
		var f := PliegoPapel.new()
		f.color = Color.WHITE
		f.espejo = true
		f.hoja = func(p: Vector3) -> Vector3: return Vector3(signf(p.x) * (absf(p.x) + maxf(0.0, 0.12 - p.y) * 0.9), 0.0, p.z)
		f.turno = func(p: Vector3) -> float: return absf(p.x) * 2.0
		var pico := Vector3(0.0, 0.02, 0.56)
		var raiz := Vector3(0.035, 0.03, -0.44)
		var pliegue := Vector3(0.19, -0.015, -0.44)
		var punta := Vector3(0.43, 0.13, -0.44)
		f.cara([pico, raiz, pliegue], Color.WHITE, Vector3.UP)
		f.cara([pico, pliegue, punta], Color.WHITE, Vector3.UP)
		f.cara([pico, Vector3(0.0, -0.20, -0.40), raiz], Color.WHITE, Vector3.RIGHT)
		return f.malla(1.2))


## Raya de la linea de puntos que deja el avion: a lo largo de Z, un metro
static func raya() -> ArrayMesh:
	return _una("raya", func() -> ArrayMesh:
		var f := PliegoPapel.new()
		f.color = Color.WHITE
		for i in 3:
			var a := Vector3.UP.rotated(Vector3.BACK, TAU * i / 3.0) * 0.5
			var b := Vector3.UP.rotated(Vector3.BACK, TAU * (i + 1) / 3.0) * 0.5
			f._pon([a, b, b + Vector3.BACK, a + Vector3.BACK], Color.WHITE, a + b, [], 0, 0.0, false, false)
		return f.malla(1.2))


# ---------------------------------------------------------------- bola y hoja arrugada

## Bola de papel arrugado de radio 1
static func bola() -> ArrayMesh:
	return _una("bola", func() -> ArrayMesh:
		var azar := RandomNumberGenerator.new()
		azar.seed = 5
		var f := PliegoPapel.new()
		f.color = Color.WHITE
		var filas := []
		for i in 5:
			var fila := []
			var a := PI * i / 4.0
			for k in 6:
				var b := TAU * (k + 0.5 * (i % 2)) / 6.0
				var v := Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b))
				if i == 0 or i == 4:
					fila.append(v * 0.9)
				else:
					fila.append((v + Vector3(azar.randf_range(-0.28, 0.28), azar.randf_range(-0.28, 0.28), azar.randf_range(-0.28, 0.28))) * azar.randf_range(0.82, 1.1))
			filas.append(fila)
		for i in 4:
			for k in 6:
				var j := (k + 1) % 6
				var a: Vector3 = filas[i][k]
				var b: Vector3 = filas[i][j]
				var c: Vector3 = filas[i + 1][k]
				var d: Vector3 = filas[i + 1][j]
				if i % 2 == 0:
					if i > 0:
						f.cara([a, b, c])
					f.cara([b, d, c])
				else:
					f.cara([a, b, d])
					if i < 3:
						f.cara([a, d, c])
		return f.malla(1.6))


## Hoja cuadrada de un metro con las marcas de haber estado doblada. Sin plegar es lisa; plegada, una hoja arrugada tirada en el suelo
static func pliego() -> ArrayMesh:
	return _una("pliego", func() -> ArrayMesh:
		var azar := RandomNumberGenerator.new()
		azar.seed = 21
		var f := PliegoPapel.new()
		f.color = Color.WHITE
		var n := 4
		var alto := []
		for i in n + 1:
			var fila := []
			for k in n + 1:
				var p := Vector3((float(i) / n - 0.5), 0.0, (float(k) / n - 0.5))
				var orilla := i == 0 or k == 0 or i == n or k == n
				fila.append([p, Vector3(p.x * 0.80 + azar.randf_range(-0.06, 0.06), (azar.randf_range(0.0, 0.10) if orilla else azar.randf_range(0.05, 0.20)) if (i + k) % 2 == 0 else azar.randf_range(0.0, 0.05), p.z * 0.80 + azar.randf_range(-0.06, 0.06))])
			alto.append(fila)
		for i in n:
			for k in n:
				var a: Array = alto[i][k]
				var b: Array = alto[i + 1][k]
				var c: Array = alto[i + 1][k + 1]
				var d: Array = alto[i][k + 1]
				if (i + k) % 2 == 0:
					f.cara([a[1], b[1], c[1]], Color.WHITE, Vector3.UP, [a[0], b[0], c[0]])
					f.cara([a[1], c[1], d[1]], Color.WHITE, Vector3.UP, [a[0], c[0], d[0]])
				else:
					f.cara([a[1], b[1], d[1]], Color.WHITE, Vector3.UP, [a[0], b[0], d[0]])
					f.cara([b[1], c[1], d[1]], Color.WHITE, Vector3.UP, [b[0], c[0], d[0]])
		return f.malla(1.4))


# ---------------------------------------------------------------- abanico

const VARILLAS := 18
const ABANICO := 2.4            ## metros de radio
const EMPIEZA := 0.34

## Medio circulo plisado alrededor de quien lo abre. El sombreador coloca cada varilla en su angulo: `abre` son los de la primera y la ultima
static func abanico() -> ArrayMesh:
	return _una("abanico", func() -> ArrayMesh:
		var f := PliegoPapel.new()
		var punto := func(i: int, r: float) -> Vector3:
			var a := -PI * 0.5 + PI * i / VARILLAS
			var pliegue := (0.035 + 0.075 * r / ABANICO) * (1.0 if i % 2 == 0 else -1.0)
			return Vector3(sin(a) * r, (r - EMPIEZA) * 0.34 + pliegue, cos(a) * r)
		var varilla := []
		for i in VARILLAS:
			# las cañas asoman por dentro; luego el papel, y una cenefa en el borde
			var sol := absf(i + 0.5 - VARILLAS * 0.5) < 3.0
			for tramo: Array in [[EMPIEZA, 0.92, PliegoPapel.ESTRAZA], [0.92, 1.42, PliegoPapel.BERMELLON], [1.42, 2.02, PliegoPapel.CREMA if sol else PliegoPapel.BERMELLON], [2.02, ABANICO, PliegoPapel.AZUL]]:
				var antes := f._v.size()
				if tramo[2] == PliegoPapel.ESTRAZA:
					# dos cañas finas por pliegue, con hueco entre ellas
					var a: Vector3 = punto.call(i, tramo[0])
					var b: Vector3 = punto.call(i + 1, tramo[0])
					var c: Vector3 = punto.call(i + 1, tramo[1])
					var d: Vector3 = punto.call(i, tramo[1])
					f.cara([a, a.lerp(b, 0.5), d.lerp(c, 0.42), d], tramo[2], Vector3.UP)
				else:
					f.cara([punto.call(i, tramo[0]), punto.call(i + 1, tramo[0]), punto.call(i + 1, tramo[1]), punto.call(i, tramo[1])], tramo[2], Vector3.UP)
				for k in range(antes, f._v.size()):
					varilla.append(k)
		# cada esquina, en los ejes de su varilla
		for k: int in varilla:
			var p := f._v[k]
			var a := atan2(p.x, p.z)
			f._v[k] = p.rotated(Vector3.UP, -a)
			var d := Vector3(f._k1[k * 4], f._k1[k * 4 + 1], f._k1[k * 4 + 2]).rotated(Vector3.UP, -a)
			f._k1[k * 4] = d.x
			f._k1[k * 4 + 1] = d.y
			f._k1[k * 4 + 2] = d.z
			f._k1[k * 4 + 3] = (a + PI * 0.5) / PI
		return f.malla(3.2))


# ---------------------------------------------------------------- caja

const CAJA := Vector3(1.16, 1.12, 1.16)

## Caja de carton boca abajo, con la ranura de las asas por delante y por detras. Sin plegar es la cruz del recortable, tendida en el suelo
static func caja() -> ArrayMesh:
	return _una("caja", func() -> ArrayMesh:
		var f := PliegoPapel.new()
		f.color = PliegoPapel.ESTRAZA
		var x := CAJA.x * 0.5
		var y := CAJA.y
		f.turno = func(p: Vector3) -> float: return 1.0 - p.y / y
		for lado in 4:
			var g := Basis(Vector3.UP, PI * 0.5 * lado)
			var tumba := func(p: Vector3) -> Vector3: return g * Vector3(p.x, 0.0, x + p.y)
			var pon := func(p: Array, c: Color, alto: float) -> void:
				f.cara(p.map(func(q: Vector3) -> Vector3: return g * (q + Vector3(0.0, 0.0, x + alto))), c, g * Vector3.BACK, p.map(func(q: Vector3) -> Vector3: return tumba.call(q) + Vector3.UP * (0.01 + alto)))
			# la pared, con un pliegue de esquina a esquina apenas marcado
			pon.call([Vector3(-x, 0.0, 0.0), Vector3(x, 0.0, 0.0), Vector3(x, y, 0.0), Vector3(-x, y, 0.0)], PliegoPapel.ESTRAZA, 0.0)
			# la cinta que sube por el medio de dos lados
			if lado % 2 == 1:
				pon.call([Vector3(-0.10, y * 0.62, 0.0), Vector3(0.10, y * 0.62, 0.0), Vector3(0.10, y, 0.0), Vector3(-0.10, y, 0.0)], PliegoPapel.BERMELLON, 0.008)
				# dos flechas de «este lado hacia arriba»
				for s: float in [-1.0, 1.0]:
					var c := Vector3(0.24 * s, 0.10, 0.0)
					pon.call([c + Vector3(-0.045, 0.0, 0.0), c + Vector3(0.045, 0.0, 0.0), c + Vector3(0.045, 0.22, 0.0), c + Vector3(-0.045, 0.22, 0.0)], PliegoPapel.NOCHE, 0.008)
					pon.call([c + Vector3(-0.13, 0.20, 0.0), c + Vector3(0.13, 0.20, 0.0), c + Vector3(0.0, 0.38, 0.0)], PliegoPapel.NOCHE, 0.008)
			else:
				pon.call([Vector3(-0.30, y * 0.56, 0.0), Vector3(-0.25, y * 0.50, 0.0), Vector3(0.25, y * 0.50, 0.0), Vector3(0.30, y * 0.56, 0.0), Vector3(0.30, y * 0.70, 0.0), Vector3(0.25, y * 0.76, 0.0), Vector3(-0.25, y * 0.76, 0.0), Vector3(-0.30, y * 0.70, 0.0)], PliegoPapel.NOCHE, 0.008)
		# las dos solapas de arriba, un poco abiertas, y la cinta por encima
		for s: float in [-1.0, 1.0]:
			f.cara([Vector3(s * x, y, -x), Vector3(s * x, y, x), Vector3(0.012 * s, y + 0.05, x), Vector3(0.012 * s, y + 0.05, -x)], PliegoPapel.ESTRAZA, Vector3.UP,
				[Vector3(s * (x + y), 0.01, -x), Vector3(s * (x + y), 0.01, x), Vector3(s * (x * 2.0 + y), 0.01, x), Vector3(s * (x * 2.0 + y), 0.01, -x)])
			f.cara([Vector3(s * 0.10, y + 0.052, -x), Vector3(s * 0.10, y + 0.052, x), Vector3(0.0, y + 0.062, x), Vector3(0.0, y + 0.062, -x)], PliegoPapel.BERMELLON, Vector3.UP,
				[Vector3(s * (x * 2.0 + y - 0.1), 0.02, -x), Vector3(s * (x * 2.0 + y - 0.1), 0.02, x), Vector3(s * (x * 2.0 + y), 0.02, x), Vector3(s * (x * 2.0 + y), 0.02, -x)])
		return f.malla(3.2))


## Los dos ojos que miran por la ranura: van aparte para que se muevan y parpadeen
static func ojos() -> ArrayMesh:
	return _una("ojos", func() -> ArrayMesh:
		var f := PliegoPapel.new()
		for s: float in [-1.0, 1.0]:
			var o := PackedVector2Array()
			var pupila := PackedVector2Array()
			for i in 8:
				var d := Vector2.from_angle(TAU * (i + 0.5) / 8.0)
				o.append(Vector2(0.115 * s, 0.0) + d * Vector2(0.078, 0.095))
				pupila.append(Vector2(0.115 * s - 0.018 * s, -0.012) + d * Vector2(0.036, 0.046))
			f.silueta(o, Transform3D(), PliegoPapel.CREMA, false)
			f.silueta(pupila, Transform3D(Basis(), Vector3(0.0, 0.0, 0.006)), PliegoPapel.NOCHE, false)
		return f.malla(0.6))


# ---------------------------------------------------------------- grulla

enum Ala { NADA, IZQ, DER, PUNTA_IZQ, PUNTA_DER, CUELLO }

## Articulaciones de la grulla: [x, y, z, de cual cuelga]
const EJES_GRULLA := [Vector4(0, 0, 0, 0), Vector4(0.10, 0.20, 0, 0), Vector4(-0.10, 0.20, 0, 0), Vector4(0.80, 0.36, 0, 1), Vector4(-0.80, 0.36, 0, 2), Vector4(0, 0.05, 0.45, 0)]

## Grulla de papiroflexia: tres metros de punta a punta de las alas
static func grulla() -> ArrayMesh:
	return _una("grulla", func() -> ArrayMesh:
		var f := PliegoPapel.new()
		f.color = PliegoPapel.AZUL
		f.espejo = true
		f.hoja = func(p: Vector3) -> Vector3: return Vector3(p.x * 0.72 + signf(p.x) * maxf(0.0, 0.3 - p.y) * 0.6, 0.0, p.z * 0.95)
		f.turno = func(p: Vector3) -> float: return clampf(1.0 - Vector2(p.x, p.z).length() * 0.7, 0.0, 1.0)
		# el cuerpo, como un barquito
		var lomo := Vector3(0.0, 0.30, 0.0)
		var proa := Vector3(0.0, 0.10, 0.62)
		var popa := Vector3(0.0, 0.10, -0.62)
		var quilla := Vector3(0.0, -0.34, 0.0)
		var costado := Vector3(0.27, 0.08, 0.0)
		f.cara([lomo, proa, costado])
		f.cara([lomo, costado, popa])
		f.cara([quilla, costado, proa])
		f.cara([quilla, popa, costado])
		# cola: un pliegue largo que sube
		f.cara([Vector3(0.13, 0.06, -0.34), Vector3(0.0, 0.18, -0.30), Vector3(0.0, 0.92, -1.46)], PliegoPapel.AZUL, Vector3(1.0, 0.3, 0.0))
		f.cara([Vector3(0.13, 0.06, -0.34), Vector3(0.0, 0.92, -1.46), Vector3(0.0, -0.10, -0.46)], PliegoPapel.AZUL, Vector3(1.0, -0.3, 0.0))
		# cuello, cabeza y pico
		f.parte = Ala.CUELLO
		f.otra_parte = Ala.CUELLO
		var nuca := Vector3(0.0, 1.06, 1.20)
		f.cara([Vector3(0.13, 0.06, 0.34), nuca, Vector3(0.0, 0.20, 0.30)], PliegoPapel.AZUL, Vector3(1.0, 0.3, 0.0))
		f.cara([Vector3(0.13, 0.06, 0.34), Vector3(0.0, -0.08, 0.50), Vector3(0.0, 0.90, 1.26), nuca], PliegoPapel.AZUL, Vector3(1.0, -0.3, 0.0))
		f.cara([nuca, Vector3(0.075, 0.95, 1.26), Vector3(0.0, 0.74, 1.72)], PliegoPapel.BERMELLON, Vector3(1.0, 0.6, 0.0))
		f.cara([Vector3(0.0, 0.88, 1.24), Vector3(0.0, 0.74, 1.72), Vector3(0.075, 0.95, 1.26)], PliegoPapel.BERMELLON, Vector3(1.0, -0.6, 0.0))
		# alas: raiz, codo y punta, con un pliegue a lo largo
		f.parte = Ala.IZQ
		f.otra_parte = Ala.DER
		var r0 := Vector3(0.08, 0.18, 0.44)
		var r1 := Vector3(0.08, 0.30, 0.0)
		var r2 := Vector3(0.08, 0.18, -0.46)
		var c0 := Vector3(0.80, 0.34, 0.46)
		var c1 := Vector3(0.80, 0.46, 0.04)
		var c2 := Vector3(0.80, 0.34, -0.42)
		var punta := Vector3(1.56, 0.30, 0.20)
		f.cara([r0, c0, c1, r1], PliegoPapel.AZUL, Vector3.UP)
		f.cara([r1, c1, c2, r2], PliegoPapel.AZUL, Vector3.UP)
		f.parte = Ala.PUNTA_IZQ
		f.otra_parte = Ala.PUNTA_DER
		f.cara([c0, punta, c1], PliegoPapel.AZUL, Vector3.UP)
		f.cara([c1, punta, c2], PliegoPapel.AZUL, Vector3.UP)
		return f.malla(3.0))


# ---------------------------------------------------------------- tigre

enum Pata { NADA, CABEZA, QUIJADA, DEL_IZQ, DEL_DER, TRAS_IZQ, TRAS_DER, COLA, CANA_DEL_IZQ, CANA_DEL_DER, CANA_TRAS_IZQ, CANA_TRAS_DER, PUNTA_COLA }

const EJES_TIGRE := [Vector4(0, 0, 0, 0), Vector4(0, 1.95, 1.05, 0), Vector4(0, 2.08, 1.50, 1), Vector4(0.44, 1.46, 0.66, 0), Vector4(-0.44, 1.46, 0.66, 0), Vector4(0.42, 1.48, -1.02, 0), Vector4(-0.42, 1.48, -1.02, 0),
	Vector4(0, 1.38, -1.46, 0), Vector4(0.44, 0.86, 0.70, 3), Vector4(-0.44, 0.86, 0.70, 4), Vector4(0.44, 0.82, -0.94, 5), Vector4(-0.44, 0.82, -0.94, 6), Vector4(0, 1.62, -2.36, 7)]

## Tigre de papel: cuatro metros del hocico a la grupa. Se pliega como una tienda: el lomo sube y los lados caen hasta ser patas
static func tigre() -> ArrayMesh:
	return _una("tigre", func() -> ArrayMesh:
		var f := PliegoPapel.new()
		f.espejo = true
		f.hoja = func(p: Vector3) -> Vector3: return Vector3(signf(p.x) * (absf(p.x) + maxf(0.0, 2.1 - p.y)) * 0.92, 0.01, clampf(p.z, -2.3, 2.3))
		f.turno = func(p: Vector3) -> float: return clampf((p.z + 1.6) / 3.8, 0.0, 1.0)
		_tigre_cuerpo(f)
		_tigre_patas(f)
		_tigre_cabeza(f)
		_tigre_cola(f)
		return f.malla(5.0))


static func _tigre_cuerpo(f: PliegoPapel) -> void:
	var lomo := [Vector3(0, 1.44, -1.52), Vector3(0, 2.00, -1.05), Vector3(0, 1.80, -0.28), Vector3(0, 2.22, 0.60), Vector3(0, 2.16, 1.16)]
	var flanco := [Vector3(0.20, 1.24, -1.54), Vector3(0.52, 1.54, -1.05), Vector3(0.42, 1.42, -0.24), Vector3(0.60, 1.68, 0.62), Vector3(0.40, 1.68, 1.18)]
	var panza := [Vector3(0.12, 0.98, -1.38), Vector3(0.34, 0.92, -0.92), Vector3(0.26, 0.98, -0.18), Vector3(0.36, 0.86, 0.62), Vector3(0.18, 1.12, 1.16)]
	for i in 4:
		f.dentro = Vector3(0.0, 1.4, (lomo[i].z + lomo[i + 1].z) * 0.5)
		f.cara([lomo[i], flanco[i], flanco[i + 1]])
		f.cara([lomo[i], flanco[i + 1], lomo[i + 1]])
		f.cara([flanco[i], panza[i], panza[i + 1]])
		f.cara([flanco[i], panza[i + 1], flanco[i + 1]])
		f.cara([panza[i], panza[i + 1], PliegoPapel._al_otro_lado(panza[i + 1]), PliegoPapel._al_otro_lado(panza[i])], PliegoPapel.CREMA, Vector3.DOWN)
		# rayas: cuñas que bajan del lomo y otras que suben de la panza
		f.marca(lomo[i], flanco[i + 1], lomo[i + 1], [Vector3(0.86, 0.0, 0.14), Vector3(0.52, 0.0, 0.48), Vector3(0.30, 0.62, 0.08)], PliegoPapel.NOCHE)
		f.marca(lomo[i], flanco[i + 1], lomo[i + 1], [Vector3(0.36, 0.0, 0.64), Vector3(0.10, 0.0, 0.90), Vector3(0.02, 0.86, 0.12)], PliegoPapel.NOCHE)
		f.marca(lomo[i], flanco[i], flanco[i + 1], [Vector3(0.0, 0.64, 0.36), Vector3(0.0, 0.40, 0.60), Vector3(0.62, 0.24, 0.14)], PliegoPapel.NOCHE)
		f.marca(flanco[i], panza[i + 1], flanco[i + 1], [Vector3(0.62, 0.0, 0.38), Vector3(0.36, 0.0, 0.64), Vector3(0.24, 0.62, 0.14)], PliegoPapel.NOCHE)
	f.dentro = Vector3(0.0, 1.5, 0.0)
	f.cara([lomo[0], flanco[0], panza[0]], PliegoPapel.BERMELLON, Vector3(0.3, 0.0, -1.0))
	f.cara([lomo[4], flanco[4], panza[4]], PliegoPapel.CREMA, Vector3(0.3, 0.0, 1.0))
	f.espejo = false
	f.cara([lomo[0], panza[0], PliegoPapel._al_otro_lado(panza[0])], PliegoPapel.CREMA, Vector3.FORWARD)
	f.cara([lomo[4], panza[4], PliegoPapel._al_otro_lado(panza[4])], PliegoPapel.CREMA, Vector3.BACK)
	f.espejo = true


static func _tigre_patas(f: PliegoPapel) -> void:
	# delanteras
	f.parte = Pata.DEL_IZQ
	f.otra_parte = Pata.DEL_DER
	f.tabla([Vector2(0.24, 1.62), Vector2(0.44, 0.84)], [Vector2(1.02, 1.60), Vector2(0.94, 0.86)], 0.32, 0.68)
	f.dentro = Vector3(0.3, 1.2, 0.68)
	f.marca(Vector3(0.68, 1.67, 0.63), Vector3(0.32, 1.60, 1.02), Vector3(0.68, 0.85, 0.69), [Vector3(0.10, 0.60, 0.30), Vector3(0.02, 0.42, 0.56), Vector3(0.62, 0.06, 0.32)], PliegoPapel.NOCHE)
	f.marca(Vector3(0.68, 1.67, 0.63), Vector3(0.32, 1.62, 0.24), Vector3(0.68, 0.85, 0.69), [Vector3(0.10, 0.60, 0.30), Vector3(0.02, 0.42, 0.56), Vector3(0.62, 0.06, 0.32)], PliegoPapel.NOCHE)
	f.parte = Pata.CANA_DEL_IZQ
	f.otra_parte = Pata.CANA_DEL_DER
	f.tabla([Vector2(0.46, 0.94), Vector2(0.58, 0.20)], [Vector2(0.92, 0.96), Vector2(0.90, 0.20)], 0.34, 0.62)
	_zarpa(f, 0.48, 1.24)
	# traseras
	f.parte = Pata.TRAS_IZQ
	f.otra_parte = Pata.TRAS_DER
	f.tabla([Vector2(-1.60, 1.56), Vector2(-1.28, 0.74)], [Vector2(-0.50, 1.58), Vector2(-0.62, 0.84)], 0.32, 0.72)
	f.dentro = Vector3(0.3, 1.2, -1.0)
	for z: float in [-1.60, -0.50]:
		f.marca(Vector3(0.72, 1.63, -1.05), Vector3(0.32, 1.57, z), Vector3(0.72, 0.79, -0.95), [Vector3(0.10, 0.66, 0.24), Vector3(0.02, 0.50, 0.48), Vector3(0.64, 0.06, 0.30)], PliegoPapel.NOCHE)
		f.marca(Vector3(0.72, 1.63, -1.05), Vector3(0.32, 1.57, z), Vector3(0.72, 0.79, -0.95), [Vector3(0.02, 0.38, 0.60), Vector3(0.0, 0.24, 0.76), Vector3(0.34, 0.02, 0.64)], PliegoPapel.NOCHE)
	f.parte = Pata.CANA_TRAS_IZQ
	f.otra_parte = Pata.CANA_TRAS_DER
	f.tabla([Vector2(-1.26, 0.88), Vector2(-1.54, 0.46), Vector2(-1.38, 0.18)], [Vector2(-0.66, 0.92), Vector2(-1.12, 0.52), Vector2(-1.06, 0.18)], 0.34, 0.62)
	_zarpa(f, -1.46, -0.74)


## Zarpa: una cuña ancha con tres uñas
static func _zarpa(f: PliegoPapel, atras: float, delante: float) -> void:
	var x0 := 0.26
	var x1 := 0.74
	var alto := 0.27
	var a := [Vector3(x0, 0, atras), Vector3(x1, 0, atras), Vector3(x1, 0, delante), Vector3(x0, 0, delante)]
	var b := [Vector3(x0 + 0.10, alto, atras + 0.08), Vector3(x1 - 0.10, alto, atras + 0.08), Vector3(x1 - 0.11, alto * 0.86, delante - 0.26), Vector3(x0 + 0.11, alto * 0.86, delante - 0.26)]
	f.dentro = Vector3(0.5, 0.1, (atras + delante) * 0.5)
	f.cara([b[0], b[1], b[2], b[3]])
	for i in 4:
		f.cara([a[i], a[(i + 1) % 4], b[(i + 1) % 4], b[i]])
	for k in 3:
		var x := lerpf(x0 + 0.09, x1 - 0.09, k / 2.0)
		f.cara([Vector3(x - 0.055, 0.10, delante - 0.09), Vector3(x + 0.055, 0.10, delante - 0.09), Vector3(x, 0.0, delante + 0.13)], PliegoPapel.CREMA, Vector3(0.0, 1.0, 0.6))


static func _tigre_cabeza(f: PliegoPapel) -> void:
	f.parte = Pata.CABEZA
	f.otra_parte = Pata.CABEZA
	f.dentro = Vector3(0.0, 2.28, 1.5)
	var corona := Vector3(0, 2.84, 1.26)
	var cogote := Vector3(0, 2.56, 0.92)
	var ceja := Vector3(0, 2.74, 1.70)
	var puente := Vector3(0, 2.48, 2.14)
	var nariz := Vector3(0, 2.36, 2.40)
	var labio := Vector3(0, 2.10, 2.30)
	var sien := Vector3(0.44, 2.68, 1.34)
	var ojo := Vector3(0.42, 2.52, 1.74)
	var carrillo := Vector3(0.62, 2.24, 1.40)
	var hocico := Vector3(0.20, 2.40, 2.18)
	var belfo := Vector3(0.28, 2.06, 2.14)
	var comisura := Vector3(0.40, 2.08, 1.66)
	var papada := Vector3(0.42, 1.90, 1.28)
	var nuca := Vector3(0.24, 1.90, 0.98)
	# frente, ceño y hocico
	f.cara([corona, sien, ceja])
	f.cara([ceja, sien, ojo])
	f.cara([ceja, ojo, hocico])
	f.cara([ceja, hocico, puente])
	f.cara([puente, hocico, nariz])
	f.cara([nariz, hocico, belfo], PliegoPapel.CREMA)
	f.cara([nariz, belfo, labio], PliegoPapel.CREMA)
	# carrillos
	f.cara([sien, carrillo, ojo])
	f.cara([ojo, carrillo, comisura])
	f.cara([ojo, comisura, belfo], PliegoPapel.CREMA)
	f.cara([ojo, belfo, hocico])
	f.cara([carrillo, papada, comisura], PliegoPapel.CREMA)
	# por detras
	f.cara([corona, cogote, sien])
	f.cara([cogote, carrillo, sien])
	f.cara([cogote, nuca, carrillo])
	f.cara([carrillo, nuca, papada])
	f.espejo = false   # el centro de la nuca y el cuello por debajo: sin ellos se ve el fondo cuando ruge
	f.cara([cogote, nuca, PliegoPapel._al_otro_lado(nuca)], PliegoPapel.BERMELLON, Vector3.FORWARD)
	f.cara([nuca, papada, PliegoPapel._al_otro_lado(papada), PliegoPapel._al_otro_lado(nuca)], PliegoPapel.CREMA, Vector3.DOWN)
	f.espejo = true
	# el cielo de la boca
	f.cara([labio, belfo, comisura, Vector3(0.0, 2.12, 1.60)], PliegoPapel.BOCA, Vector3.DOWN)
	# la melena de los carrillos: tres picos por lado
	f.cara([sien, Vector3(0.90, 2.62, 1.06), carrillo], PliegoPapel.BERMELLON, Vector3(0.4, 0.0, 1.0))
	f.cara([carrillo.lerp(sien, 0.25), Vector3(0.98, 2.12, 1.10), carrillo.lerp(papada, 0.55)], PliegoPapel.CREMA, Vector3(0.4, 0.0, 1.0))
	f.cara([carrillo.lerp(papada, 0.45), Vector3(0.74, 1.66, 1.12), papada], PliegoPapel.BERMELLON, Vector3(0.4, 0.0, 1.0))
	# orejas: cortas y anchas, con el hueco oscuro delante
	var o0 := Vector3(0.13, 2.80, 1.30)
	var o1 := Vector3(0.60, 2.50, 1.26)
	var o2 := Vector3(0.36, 2.76, 1.42)
	var oreja := Vector3(0.50, 3.10, 1.12)
	f.cara([o0, oreja, o2], PliegoPapel.BERMELLON, Vector3(-0.3, 0.0, 1.0))
	f.cara([o2, oreja, o1], PliegoPapel.CREMA, Vector3(0.5, 0.0, 1.0))
	f.cara([o0, o1, oreja], PliegoPapel.NOCHE, Vector3(0.0, 0.2, -1.0))
	# ojos rasgados bajo el ceño, nariz y rayas de la cara
	f.marca(ceja, ojo, hocico, [Vector3(0.50, 0.12, 0.38), Vector3(0.10, 0.90, 0.0), Vector3(0.04, 0.48, 0.48)], PliegoPapel.AMBAR, 0.014, true)
	f.marca(ceja, ojo, hocico, [Vector3(0.33, 0.38, 0.29), Vector3(0.22, 0.60, 0.18), Vector3(0.08, 0.52, 0.40)], PliegoPapel.NOCHE, 0.030)
	f.marca(ceja, ojo, hocico, [Vector3(0.78, 0.04, 0.18), Vector3(0.52, 0.10, 0.38), Vector3(0.10, 0.92, -0.02)], PliegoPapel.NOCHE, 0.034)
	f.marca(puente, hocico, nariz, [Vector3(0.40, 0.0, 0.60), Vector3(0.0, 0.62, 0.38), Vector3(0.0, 0.0, 1.0)], PliegoPapel.NOCHE, 0.014)
	f.marca(nariz, hocico, belfo, [Vector3(1.0, 0.0, 0.0), Vector3(0.40, 0.60, 0.0), Vector3(0.60, 0.0, 0.40)], PliegoPapel.NOCHE, 0.014)
	f.marca(corona, sien, ceja, [Vector3(0.80, 0.0, 0.20), Vector3(0.50, 0.0, 0.50), Vector3(0.42, 0.50, 0.08)], PliegoPapel.NOCHE)
	f.marca(corona, sien, ceja, [Vector3(0.34, 0.0, 0.66), Vector3(0.10, 0.0, 0.90), Vector3(0.12, 0.48, 0.40)], PliegoPapel.NOCHE)
	f.marca(sien, carrillo, ojo, [Vector3(0.62, 0.38, 0.0), Vector3(0.40, 0.60, 0.0), Vector3(0.20, 0.24, 0.56)], PliegoPapel.NOCHE)
	f.marca(corona, cogote, sien, [Vector3(0.96, 0.0, 0.04), Vector3(0.70, 0.0, 0.30), Vector3(0.10, 0.84, 0.06)], PliegoPapel.NOCHE)
	# colmillos de arriba
	f.cara([Vector3(0.13, 2.10, 2.24), Vector3(0.27, 2.08, 2.14), Vector3(0.20, 1.74, 2.20)], PliegoPapel.CREMA, Vector3(0.5, 0.0, 1.0))
	f.cara([Vector3(0.27, 2.08, 2.14), Vector3(0.20, 2.09, 2.04), Vector3(0.20, 1.74, 2.20)], PliegoPapel.CREMA, Vector3(1.0, 0.0, -0.2))
	# quijada
	f.parte = Pata.QUIJADA
	f.otra_parte = Pata.QUIJADA
	f.dentro = Vector3(0.0, 1.92, 1.7)
	var bisagra := Vector3(0.34, 2.04, 1.50)
	var labio_bajo := Vector3(0.20, 2.02, 2.10)
	var menton := Vector3(0.13, 1.78, 2.02)
	var garganta := Vector3(0.24, 1.78, 1.40)
	f.cara([bisagra, labio_bajo, PliegoPapel._al_otro_lado(labio_bajo), PliegoPapel._al_otro_lado(bisagra)], PliegoPapel.BOCA, Vector3.UP)
	f.cara([Vector3(0.0, 2.06, 1.58), Vector3(0.13, 2.05, 1.62), Vector3(0.11, 2.07, 1.96), Vector3(0.0, 2.10, 2.04)], PliegoPapel.BERMELLON, Vector3.UP)
	f.cara([bisagra, garganta, menton, labio_bajo], PliegoPapel.CREMA)
	f.cara([labio_bajo, menton, PliegoPapel._al_otro_lado(menton), PliegoPapel._al_otro_lado(labio_bajo)], PliegoPapel.CREMA, Vector3.BACK)
	f.cara([garganta, menton, PliegoPapel._al_otro_lado(menton), PliegoPapel._al_otro_lado(garganta)], PliegoPapel.CREMA, Vector3.DOWN)
	f.cara([Vector3(0.09, 2.02, 2.11), Vector3(0.21, 2.02, 2.06), Vector3(0.15, 2.28, 2.10)], PliegoPapel.CREMA, Vector3(0.4, 0.0, 1.0))


static func _tigre_cola(f: PliegoPapel) -> void:
	f.espejo = false
	var camino := [Vector3(0, 1.36, -1.42), Vector3(0, 1.22, -1.92), Vector3(0, 1.44, -2.34), Vector3(0, 1.92, -2.52), Vector3(0, 2.42, -2.44), Vector3(0, 2.78, -2.14)]
	var grueso := [0.12, 0.10, 0.10, 0.10, 0.11, 0.02]
	var aros := []
	for i in camino.size():
		var va: Vector3 = (camino[mini(i + 1, 5)] - camino[maxi(i - 1, 0)] as Vector3).normalized()
		var alto := va.cross(Vector3.RIGHT)
		var g: float = grueso[i]
		aros.append([camino[i] + alto * g, camino[i] + Vector3.RIGHT * g, camino[i] - alto * g, camino[i] + Vector3.LEFT * g])
	for i in 5:
		f.parte = Pata.COLA if i < 2 else Pata.PUNTA_COLA
		f.dentro = (camino[i] + camino[i + 1]) * 0.5
		for k in 4:
			var c := (k + 1) % 4
			f.cara([aros[i][k], aros[i][c], aros[i + 1][c], aros[i + 1][k]], PliegoPapel.NOCHE if i % 2 == 1 or i == 4 else PliegoPapel.BERMELLON)
	f.parte = 0


# ---------------------------------------------------------------- onda del rugido

const PLISADOS := 30

## Tira de papel plisado puesta de pie en redondo, de radio 1: la onda que sale del rugido
static func onda() -> ArrayMesh:
	return _una("onda", func() -> ArrayMesh:
		var f := PliegoPapel.new()
		for i in PLISADOS * 2:
			var sale := 1.0 if i % 2 == 0 else 0.90      # un doblez hacia fuera y otro hacia dentro
			var sigue := 0.90 if i % 2 == 0 else 1.0
			var a := TAU * i / (PLISADOS * 2)
			var b := TAU * (i + 1) / (PLISADOS * 2)
			var p := Vector3(sin(a), 0.0, cos(a)) * sale
			var q := Vector3(sin(b), 0.0, cos(b)) * sigue
			f.cara([p, q, q * 1.05 + Vector3.UP, p * 1.05 + Vector3.UP], PliegoPapel.CREMA if i % 4 < 2 else PliegoPapel.BERMELLON, p + q)
		return f.malla(1.6))
