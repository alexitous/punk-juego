class_name CartaDibujo
extends RefCounted
## El dibujo de la carta de navegar en una sola malla con color en los vertices: un dibujo por cuadro por mucho que se mueva o se acerque. Sale de CartaDatos: los mares con sus
## tonos, las rutas, las islas aumentadas como en el mapa y sus emblemas. Medidas en decenas de metros, con el norte arriba.

const ESCALA := 0.1            ## de metros a unidades de la hoja
const TINTA := Color(0.30, 0.27, 0.42)

const APAGA := 0.58            ## lo que se funden con el agua las islas en las que aun no se puede desembarcar

static var _malla: ArrayMesh
static var _para := ""         ## con que islas hechas se dibujo

var _agua := Color.TRANSPARENT ## el color con el que se funde lo que se pinte; transparente, nada
var _v := PackedVector2Array()
var _c := PackedColorArray()


static func malla() -> ArrayMesh:
	var hechas := ",".join(CartaDatos.ISLAS.keys().filter(Mar.hecha))
	if _malla == null or _para != hechas:
		_para = hechas
		var d := CartaDibujo.new()
		d._todo()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = d._v
		a[Mesh.ARRAY_COLOR] = d._c
		_malla = ArrayMesh.new()
		_malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return _malla


static func triangulos() -> int:
	return malla().surface_get_array_len(0) / 3


## Fundido con el agua si toca, sin cambiar lo transparente que fuera
func _tinta(col: Color) -> Color:
	return Color(col.lerp(_agua, APAGA), col.a) if _agua.a > 0.0 else col


func _poli(p: PackedVector2Array, col: Color) -> void:
	col = _tinta(col)
	var t := Geometry2D.triangulate_polygon(p)
	for i in t:
		_v.append(p[i])
		_c.append(col)


## Una linea de ese medio grueso; cerrada, vuelve al principio
func _linea(p: PackedVector2Array, g: float, col: Color, cerrada := false) -> void:
	col = _tinta(col)
	var n := p.size()
	for i in (n if cerrada else n - 1):
		var a := p[i]
		var b := p[(i + 1) % n]
		if a.distance_squared_to(b) < 1e-8:
			continue
		var t := (b - a).normalized() * g
		var w := Vector2(-t.y, t.x)
		a -= t * 0.5
		b += t * 0.5
		_v.append_array([a - w, a + w, b + w, a - w, b + w, b - w])
		_c.append_array([col, col, col, col, col, col])


func _disco(c: Vector2, r: Vector2, col: Color, lados := 12) -> void:
	col = _tinta(col)
	for i in lados:
		_v.append_array([c, c + Vector2.from_angle(TAU * i / lados) * r, c + Vector2.from_angle(TAU * (i + 1) / lados) * r])
		_c.append_array([col, col, col])


func _trazos(a: Vector2, b: Vector2, comba: float, largo: float, hueco: float, g: float, col: Color) -> void:
	var m := (a + b) * 0.5 + (b - a).orthogonal() * comba
	var d := a.distance_to(b)
	var n := maxi(1, int(d / (largo + hueco)))
	var f := func(t: float) -> Vector2: return a.lerp(m, t).lerp(m.lerp(b, t), t)
	for i in n:
		_linea(PackedVector2Array([f.call((i + 0.2) / n), f.call((i + 0.2 + largo / (largo + hueco)) / n)]), g, col)


func _todo() -> void:
	var s: Array = CartaDatos.SOMERA
	var mundo := Vector2(CartaDatos.MUNDO[0], CartaDatos.MUNDO[1]) * ESCALA
	_poli(PackedVector2Array([Vector2(-4000, -4000), Vector2(mundo.x + 4000, -4000), mundo + Vector2(4000, 4000), Vector2(-4000, mundo.y + 4000)]), TallerMar.color(s[2]))
	for z: Dictionary in CartaDatos.ZONAS:
		_mar(z)
	for f: Dictionary in CartaDatos.FRONTERAS:
		var p := Transform2D().scaled(Vector2.ONE * ESCALA) * IslasMar.poligono(f["linea"])
		if p.size() > 1:
			_linea(p, 3.4, TallerMar.color(0xe2b088 if f["id"] == "borde_nacar_cobre" else 0x4a3c66))
			_linea(p, 1.9, TallerMar.color(0xf6d6ae if f["id"] == "borde_nacar_cobre" else 0x7a689c))
	for r: Array in CartaDatos.RUTAS:
		var a := IslasMar.sitio(r[0]) * ESCALA
		var b := IslasMar.sitio(r[1]) * ESCALA
		var col := Color(0.93, 0.40, 0.36) if r[2] == 1 else (Color(0.95, 0.72, 0.32) if r[2] == 2 else Color(1.0, 1.0, 1.0, 0.55))
		_trazos(a, b, 0.08, 7.0 if r[2] else 2.0, 5.0, 0.85 if r[2] else 0.6, col)
	for p: Dictionary in CartaDatos.PASOS:
		var c := Vector2(p["punto"][0], p["punto"][1]) * ESCALA
		_disco(c, Vector2.ONE * 7.5, TINTA, 20)
		_disco(c, Vector2.ONE * 6.3, Color(0.98, 0.86, 0.52), 20)
		for x: float in [-1.0, 1.0]:
			_poli(PackedVector2Array([c + Vector2(4.6 * x, 0.0), c + Vector2(1.6 * x, -3.0), c + Vector2(1.6 * x, 3.0)]), TINTA)
	var o := CartaDatos.ISLOTES
	for i in range(0, o.size(), 4):
		var c := Vector2(o[i], o[i + 1]) * ESCALA
		var r: float = o[i + 2] * ESCALA * CartaDatos.AUMENTO * 0.32
		var t: Array = IslasMar.ISLOTE[int(o[i + 3])]
		_disco(c, Vector2(r + 1.6, r * 0.7 + 1.6), Color(1.0, 1.0, 1.0, 0.35), 10)
		_disco(c + Vector2(0.0, 0.8), Vector2(r, r * 0.66), TallerMar.color(t[1]), 9)
		_disco(c, Vector2(r, r * 0.62), TallerMar.color(t[0]), 9)
	var orden := CartaDatos.ISLAS.keys()
	orden.sort_custom(func(a: String, b: String) -> bool: return CartaDatos.ISLAS[a]["pos"][1] < CartaDatos.ISLAS[b]["pos"][1])
	for hechas: bool in [false, true]:
		for id: String in orden:
			if Mar.hecha(id) == hechas:
				_isla(id)


## Del borde al centro, cada vez mas hondo; y la corriente, que da vueltas alrededor de su luna
func _mar(z: Dictionary) -> void:
	var p := Transform2D().scaled(Vector2.ONE * ESCALA) * IslasMar.poligono(z["poligono"])
	var agua: Array = z["agua"]
	for q in Geometry2D.offset_polygon(p, 9.0):
		_poli(q, TallerMar.color(z["clara"]))
	var dentro := [0.0, 12.0, 30.0, 56.0, 92.0, 150.0]
	for i in 6:
		for q in Geometry2D.offset_polygon(p, -dentro[i]):
			_poli(q, TallerMar.color(agua[i]))
	_linea(p, 0.9, TallerMar.color(z["borde"]), true)
	var c := Vector2(z["centro"][0], z["centro"][1]) * ESCALA
	var limite := IslasMar._mayor(Geometry2D.offset_polygon(p, -26.0))
	var r := RandomNumberGenerator.new()
	r.seed = 7 + int(c.x)
	for i in 90:
		var radio := r.randf_range(60.0, 470.0)
		var a := r.randf() * TAU
		var largo := r.randf_range(14.0, 60.0) / radio
		var linea := PackedVector2Array()
		var cabe := true
		for k in 9:
			var t := a + largo * k / 8.0
			var q := c + Vector2.from_angle(t) * (radio + 5.0 * sin(t * 9.0 + i)) * Vector2(1.0, 1.08)
			cabe = cabe and Geometry2D.is_point_in_polygon(q, limite)
			linea.append(q)
		if cabe:
			_linea(linea, 1.5 if i % 4 == 0 else 0.45, Color(TallerMar.color(z["veta"]), 0.50) if i % 4 == 0 else Color(TallerMar.color(z["clara"]), 0.55))


func _isla(id: String) -> void:
	var f: Dictionary = CartaDatos.ISLAS[id]
	var b: Array = CartaDatos.BIOMAS[f["bioma"]]
	var k := ESCALA * CartaDatos.AUMENTO
	var c := IslasMar.sitio(id) * ESCALA
	var sube := Vector2(0.0, -minf(5.0, float(f["alto"]) * 0.20))
	var hecha := Mar.hecha(id)
	_agua = Color.TRANSPARENT if hecha else TallerMar.color(CartaDatos.ZONAS[f["zona"]]["agua"][3])
	for a: PackedVector2Array in IslasMar.contornos(id):
		var p := Transform2D(0.0, Vector2.ONE * k, 0.0, c) * a
		if hecha:      # con su resplandor, que se vean de un vistazo
			for q in Geometry2D.offset_polygon(p, 10.0, Geometry2D.JOIN_ROUND):
				_poli(q, Color(1.0, 0.98, 0.78, 0.55))
		for q in Geometry2D.offset_polygon(p, 5.5, Geometry2D.JOIN_ROUND):
			_poli(q, Color(1.0, 1.0, 1.0, 0.75 if hecha else 0.30))
		for q in Geometry2D.offset_polygon(p, 2.6, Geometry2D.JOIN_ROUND):
			_poli(q, Color(1.0, 1.0, 1.0, 0.40))
	for a: PackedVector2Array in IslasMar.contornos(id):
		var p := Transform2D(0.0, Vector2.ONE * k, 0.0, c) * a
		_poli(Transform2D(0.0, Vector2(0.0, 1.6)) * p, TallerMar.oscuro(TallerMar.color(b[2])))
		_linea(Transform2D(0.0, Vector2(0.0, 1.6)) * p, 0.55, TallerMar.color(b[3]).darkened(0.35), true)
		_poli(p, TallerMar.color(b[2]))
		for q: PackedVector2Array in ([p] if f["playa"] <= 0 else Geometry2D.offset_polygon(p, -float(f["playa"]) * k * 0.75)):
			if q.size() < 3:
				continue
			for i in 3:
				_poli(Transform2D(0.0, sube * i / 3.0) * q, TallerMar.color(b[3]))
			var alta := Transform2D(0.0, sube) * q
			_poli(alta, TallerMar.color(b[0]))
			for w in Geometry2D.offset_polygon(q, -4.5):
				_poli(Transform2D(0.0, sube) * w, TallerMar.color(b[1]))
			_linea(alta, 0.4, TallerMar.color(b[3]).darkened(0.30), true)
	var m: float = f["mide"] * k * 0.01
	var en: Array = f["en"]
	_emblema(CartaDatos.EMBLEMAS[f["emblema"]], c + Vector2(en[0], en[1]) * k + sube, m)
	_agua = Color.TRANSPARENT


## La miniatura, tal como esta en el mapa: cada forma con su linea
func _emblema(formas: Array, c: Vector2, m: float) -> void:
	for f: Array in formas:
		var col := TallerMar.color(f[1])
		var linea := TallerMar.oscuro(col, 0.40).darkened(0.32)
		var p := PackedVector2Array()
		match int(f[0]):
			0, 2:
				for i in range(3, f.size(), 2):
					p.append(c + Vector2(f[i], -f[i + 1]) * m)
			1:
				for i in range(3, f.size(), 3):
					p.append(c + Vector2(f[i + 1] + f[i + 2], -f[i]) * m)
				for i in range(f.size() - 3, 2, -3):
					p.append(c + Vector2(f[i + 1] - f[i + 2], -f[i]) * m)
			3:
				for i in 16:
					p.append(c + Vector2(f[3] + f[5] * cos(TAU * i / 16.0), -f[4] + f[6] * sin(TAU * i / 16.0)) * m)
			4:
				for i in range(3, f.size(), 3):
					_disco(c + Vector2(f[i], -f[i + 1]) * m, Vector2.ONE * (f[i + 2] * m + 0.30), linea, 14)
				for i in range(3, f.size(), 3):
					_disco(c + Vector2(f[i], -f[i + 1]) * m, Vector2.ONE * f[i + 2] * m, col, 14)
			5:
				for i in range(3, f.size(), 2):
					p.append(c + Vector2(f[i], -f[i + 1]) * m)
				_linea(p, f[2] * m + 0.25, linea)
				_linea(p, f[2] * m, col)
				p.clear()
		if p.size() > 2:
			_poli(p, col)
			_linea(p, 0.26, linea, true)
