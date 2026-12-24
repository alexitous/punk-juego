class_name IconosTalentos
extends RefCounted
## Los dibujos de los talentos y de las habilidades que dan. Todo son lineas y poligonos en un cuadro de -1 a 1, asi que valen a cualquier talla.
## `pinta(lienzo, ["sable", "mas"], centro, radio, color)`: el primero es el dibujo y el segundo, si lo hay, va pequeno en una esquina.

static var _l: CanvasItem
static var _c := Vector2.ZERO
static var _r := 1.0
static var _col := Color.WHITE


static func pinta(lienzo: CanvasItem, que: Array, c: Vector2, r: float, col: Color) -> bool:
	_l = lienzo
	_col = col
	if que.size() > 1:
		_c = c + Vector2(-0.16, -0.14) * r
		_r = r * 0.84
		_dibuja(que[0])
		_c = c + Vector2(0.66, 0.62) * r
		_r = r * 0.42
		_dibuja(que[1])
	else:
		_c = c
		_r = r
		_dibuja(que[0])
	return true


static func _p(x: float, y: float) -> Vector2:
	return _c + Vector2(x, y) * _r


static func _poli(v: Array) -> void:
	var q := PackedVector2Array()
	for i in range(0, v.size(), 2):
		q.append(_p(v[i], v[i + 1]))
	_l.draw_colored_polygon(q, _col)


static func _linea(v: Array, g := 0.16) -> void:
	var q := PackedVector2Array()
	for i in range(0, v.size(), 2):
		q.append(_p(v[i], v[i + 1]))
	_l.draw_polyline(q, _col, maxf(1.5, g * _r), true)
	for p in q:      # las esquinas y las puntas, redondas
		_l.draw_circle(p, maxf(0.75, g * _r * 0.5), _col)


static func _bola(x: float, y: float, r: float) -> void:
	_l.draw_circle(_p(x, y), r * _r, _col)


static func _aro(x: float, y: float, r: float, g := 0.14, de := 0.0, a := TAU) -> void:
	_l.draw_arc(_p(x, y), r * _r, de, a, 28, _col, maxf(1.5, g * _r), true)


static func _caja(x: float, y: float, w: float, h: float) -> void:
	_l.draw_rect(Rect2(_p(x, y), Vector2(w, h) * _r), _col)


## Punta de flecha en ese sitio, hacia ese angulo
static func _punta(x: float, y: float, g: float, t := 0.34) -> void:
	var d := Vector2.from_angle(g)
	var n := d.orthogonal()
	var p := _p(x, y)
	_l.draw_colored_polygon(PackedVector2Array([p + d * t * _r, p + n * t * 0.8 * _r, p - n * t * 0.8 * _r]), _col)


static func _fruta(x: float, y: float, r: float) -> void:
	_bola(x - r * 0.30, y + r * 0.12, r * 0.74)
	_bola(x + r * 0.30, y + r * 0.12, r * 0.74)
	_linea([x, y - r * 0.45, x + r * 0.12, y - r * 0.95], 0.11 * maxf(0.7, r))
	_poli([x + r * 0.14, y - r * 0.72, x + r * 0.50, y - r * 1.08, x + r * 0.86, y - r * 0.92, x + r * 0.52, y - r * 0.62])


static func _hoja_sable(de: Vector2, a: Vector2) -> void:
	var d := (a - de).normalized()
	var n := Vector2(-d.y, d.x)
	var q := PackedVector2Array()
	for v: Vector2 in [de + n * 0.09, de.lerp(a, 0.6) + n * 0.16, a, de.lerp(a, 0.6) - n * 0.03, de - n * 0.09]:
		q.append(_c + v * _r)
	_l.draw_colored_polygon(q, _col)
	var g := de + d * 0.02
	_linea([g.x + n.x * 0.24, g.y + n.y * 0.24, g.x - n.x * 0.22, g.y - n.y * 0.22], 0.12)
	_linea([g.x, g.y, g.x - d.x * 0.30, g.y - d.y * 0.30], 0.13)


static func _bala(x: float, y: float, t: float, g := 0.0) -> void:
	var b := Transform2D(g, _p(x, y))
	var q := PackedVector2Array()
	for v: Vector2 in [Vector2(-0.6, -0.30), Vector2(0.20, -0.30), Vector2(0.46, -0.20), Vector2(0.66, 0.0), Vector2(0.46, 0.20), Vector2(0.20, 0.30), Vector2(-0.6, 0.30)]:
		q.append(b * (v * t * _r))
	_l.draw_colored_polygon(q, _col)


static func _dibuja(que: String) -> void:
	match que:
		"mas":
			_linea([-0.7, 0, 0.7, 0], 0.42)
			_linea([0, -0.7, 0, 0.7], 0.42)
		# temple
		"latido":
			_linea([-1.0, 0.08, -0.52, 0.08, -0.30, -0.36, -0.04, 0.72, 0.24, -0.82, 0.46, 0.08, 1.0, 0.08], 0.17)
		"puno":
			for i in 4:
				_caja(-0.72 + 0.36 * i, -0.56, 0.31, 0.62)
			_caja(-0.72, 0.14, 1.39, 0.48)
			_linea([-0.86, 0.02, 0.10, 0.12], 0.22)
		"corazon":
			_bola(-0.36, -0.26, 0.42)
			_bola(0.36, -0.26, 0.42)
			_poli([-0.76, -0.12, 0.76, -0.12, 0.0, 0.84])
			_poli([-0.40, -0.30, 0.40, -0.30, 0.0, 0.10])
		"bota":
			_poli([-0.42, -0.86, 0.20, -0.86, 0.20, 0.10, 0.84, 0.34, 0.90, 0.62, -0.46, 0.62])
			_caja(-0.50, 0.70, 1.42, 0.16)
		"llama":
			_poli([0.02, -0.98, 0.42, -0.42, 0.62, 0.10, 0.50, 0.58, 0.0, 0.88, -0.50, 0.58, -0.62, 0.12, -0.34, -0.22, -0.20, 0.06])
		"gota":
			_bola(0, 0.26, 0.56)
			_poli([-0.50, 0.04, 0.0, -0.94, 0.50, 0.04])
		"escudo":
			_poli([-0.70, -0.70, 0.0, -0.88, 0.70, -0.70, 0.66, 0.10, 0.36, 0.60, 0.0, 0.88, -0.36, 0.60, -0.66, 0.10])
		"gancho":
			_caja(-0.62, 0.02, 0.88, 0.62)
			_linea([-0.72, 0.26, 0.12, 0.26], 0.10)
			_linea([0.62, 0.70, 0.66, -0.30], 0.18)
			_punta(0.67, -0.34, -PI * 0.5, 0.42)
			_linea([-0.42, -0.24, -0.42, -0.62], 0.13)
			_linea([-0.02, -0.24, -0.02, -0.80], 0.13)
		"aspa":
			_bola(0, -0.66, 0.30)
			_linea([-0.82, 0.62, 0.52, -0.14], 0.28)
			_linea([0.82, 0.62, -0.52, -0.14], 0.28)
		"soplo":
			_linea([-0.90, -0.30, 0.30, -0.30], 0.15)
			_aro(0.34, -0.55, 0.25, 0.15, -PI, PI * 0.5)
			_linea([-0.70, 0.06, 0.62, 0.06], 0.15)
			_linea([-0.90, 0.42, 0.10, 0.42], 0.15)
			_aro(0.12, 0.66, 0.24, 0.15, -PI * 0.5, PI)
		"campana":
			_poli([-0.16, -0.78, 0.16, -0.78, 0.44, -0.40, 0.50, 0.20, 0.76, 0.50, -0.76, 0.50, -0.50, 0.20, -0.44, -0.40])
			_bola(0, 0.66, 0.18)
			_linea([-0.96, -0.30, -0.84, 0.06], 0.10)
			_linea([0.96, -0.30, 0.84, 0.06], 0.10)
		"onda":
			_poli([-0.20, -0.92, 0.22, -0.92, 0.22, -0.32, 0.56, -0.16, 0.56, 0.06, -0.20, 0.06])
			_aro(0.05, 0.16, 0.52, 0.13, 0.25, PI - 0.25)
			_aro(0.05, 0.16, 0.84, 0.13, 0.35, PI - 0.35)
		"yunque":
			_poli([-0.98, -0.44, -0.40, -0.58, 0.88, -0.58, 0.88, -0.20, 0.34, 0.0, 0.24, 0.34, 0.62, 0.76, -0.62, 0.76, -0.24, 0.34, -0.34, 0.0, -0.56, -0.18])
		"cincel":
			_poli([-0.24, -0.96, 0.24, -0.96, 0.24, 0.06, 0.0, 0.48, -0.24, 0.06])
			_linea([-0.94, 0.38, -0.44, 0.38, -0.14, 0.82], 0.17)
			_linea([0.94, 0.38, 0.44, 0.38, 0.14, 0.82], 0.17)
		"oido":
			_linea([-0.20, 0.06, -0.34, -0.36, -0.10, -0.80, 0.34, -0.86, 0.66, -0.50, 0.58, -0.02, 0.28, 0.28, 0.22, 0.68, -0.06, 0.90, -0.32, 0.72], 0.18)
			_linea([0.04, -0.14, 0.08, -0.44, 0.34, -0.42, 0.30, -0.12, 0.08, 0.10], 0.14)
			_aro(-0.40, -0.10, 0.52, 0.12, PI * 0.78, PI * 1.28)
		"ojo":
			_linea([-0.96, 0.02, -0.56, -0.38, 0.0, -0.56, 0.56, -0.38, 0.96, 0.02, 0.56, 0.42, 0.0, 0.58, -0.56, 0.42, -0.96, 0.02], 0.16)
			_bola(0, 0.02, 0.30)
		"quiebro":
			_linea([-0.76, 0.84, -0.80, 0.16, -0.46, -0.34, 0.04, -0.44, 0.40, -0.22], 0.20)
			_punta(0.46, -0.16, 0.70, 0.46)
			_linea([0.10, 0.88, 0.10, 0.34], 0.13)
			_linea([-0.24, 0.88, -0.24, 0.50], 0.13)
			_bola(-0.62, -0.72, 0.21)
		"contra":
			_linea([0.92, -0.44, -0.28, -0.44], 0.15)
			_punta(-0.38, -0.44, PI, 0.42)
			_linea([-0.92, 0.42, 0.20, 0.42], 0.28)
			_punta(0.32, 0.42, 0.0, 0.62)
		"estela":
			_linea([-0.90, -0.46, -0.52, 0.0, -0.90, 0.46], 0.11)
			_linea([-0.42, -0.62, 0.08, 0.0, -0.42, 0.62], 0.17)
			_linea([0.12, -0.80, 0.76, 0.0, 0.12, 0.80], 0.25)
		"presencia":
			_bola(0, -0.26, 0.22)
			_poli([-0.30, 0.52, -0.24, 0.06, 0.24, 0.06, 0.30, 0.52])
			for i in 2:
				_aro(0, 0.04, 0.70 + 0.26 * i, 0.12, -0.75, 0.75)
				_aro(0, 0.04, 0.70 + 0.26 * i, 0.12, PI - 0.75, PI + 0.75)
		"sello":
			var q := []
			for i in 18:
				var a := Vector2.from_angle(TAU * i / 18.0) * (0.94 if i % 3 != 1 else 0.82)
				q.append_array([a.x, a.y])
			_poli(q)
			var antes := _col
			_col = Color(0.06, 0.05, 0.06, _col.a)
			_aro(0, 0, 0.66, 0.08)
			_linea([-0.46, 0.04, -0.22, 0.04, -0.12, 0.20, 0.0, -0.36, 0.14, 0.32, 0.24, 0.04, 0.46, 0.04], 0.11)
			_col = antes
		"rodillas":
			_bola(-0.12, -0.66, 0.24)
			_linea([-0.06, -0.38, 0.04, 0.14], 0.26)
			_linea([0.04, 0.14, 0.54, 0.20, 0.50, 0.74], 0.19)
			_linea([0.04, 0.14, -0.14, 0.70, -0.64, 0.72], 0.19)
			_linea([-0.88, 0.92, 0.88, 0.92], 0.10)
		"mazo_aire":
			_poli([-0.48, -0.96, 0.48, -0.96, 0.74, -0.18, -0.74, -0.18])
			for x: float in [-0.52, 0.0, 0.52]:
				_linea([x, 0.06, x, 0.42], 0.14)
				_punta(x, 0.50, PI * 0.5, 0.32)
		# espadas
		"sable":
			_hoja_sable(Vector2(-0.44, 0.50), Vector2(0.70, -0.84))
		"embestida":
			_hoja_sable(Vector2(-0.10, 0.10), Vector2(0.98, -0.10))
			for y: float in [-0.48, 0.02, 0.50]:
				_linea([-0.96, y, -0.52 + absf(y) * 0.5, y], 0.12)
		"vueltas":
			for i in 2:
				_aro(0, 0, 0.64, 0.17, PI * i + 0.3, PI * i + 2.6)
				var p := Vector2.from_angle(PI * i + 2.66) * 0.64
				_punta(p.x, p.y, PI * i + 2.66 + PI * 0.5, 0.36)
		"cortes":
			for i in 3:
				var x := -0.52 + 0.46 * i
				_poli([x - 0.24, 0.80, x + 0.08, -0.10, x + 0.46, -0.84, x + 0.24, 0.06])
		"mazo":
			_hoja_sable(Vector2(-0.10, 0.54), Vector2(0.10, -0.94))
			_punta(-0.66, 0.36, PI * 0.5, 0.40)
			_linea([-0.66, -0.44, -0.66, 0.34], 0.18)
			_punta(0.72, 0.36, PI * 0.5, 0.40)
			_linea([0.72, -0.44, 0.72, 0.34], 0.18)
		"compas":
			_linea([-0.62, 0.84, -0.30, -0.70, 0.30, -0.70, 0.62, 0.84, -0.62, 0.84], 0.14)
			_linea([0.0, 0.62, 0.52, -0.66], 0.13)
			_bola(0.30, -0.12, 0.17)
		"quite":
			_hoja_sable(Vector2(-0.62, 0.56), Vector2(0.66, -0.72))
			_linea([0.76, 0.66, 0.22, 0.12], 0.18)
			_linea([-0.26, -0.36, -0.62, -0.72], 0.18)
			for g: float in [-2.6, -0.5, 1.0]:
				var a := Vector2.from_angle(g)
				_linea([a.x * 0.30 + 0.02, a.y * 0.30 - 0.12, a.x * 0.50 + 0.02, a.y * 0.50 - 0.12], 0.09)
		"diana":
			_aro(0, 0, 0.78, 0.13)
			_aro(0, 0, 0.42, 0.13)
			_bola(0, 0, 0.16)
		"luna":
			var f := []
			var h := []
			for i in 13:
				var g := lerpf(-1.75, 1.05, i / 12.0)
				f.append_array([cos(g) * 0.92 - 0.10, sin(g) * 0.92 + 0.10])
				h.push_front(sin(g) * 0.80 + 0.10)
				h.push_front(cos(g) * (0.90 - 0.62 * sin(i / 12.0 * PI)) - 0.10)
			_poli(f + h)
			_linea([-0.92, -0.20, -0.42, -0.20], 0.10)
			_linea([-0.92, 0.22, -0.36, 0.22], 0.10)
		"remolino":
			for i in 3:
				var g := TAU * i / 3.0
				var a := Vector2.from_angle(g) * 0.16
				_l.draw_arc(_p(0, 0), 0.78 * _r, g, g + 1.55, 16, _col, maxf(1.5, 0.15 * _r), true)
				var b := Vector2.from_angle(g + 1.6) * 0.78
				_linea([a.x, a.y, b.x, b.y], 0.17)
		"vaina":
			_hoja_sable(Vector2(0.0, -0.06), Vector2(0.86, -0.86))
			_poli([-0.94, 0.66, -0.12, -0.06, 0.12, 0.18, -0.72, 0.92])
		"choque":
			var q := []
			for i in 16:
				var a := Vector2.from_angle(TAU * i / 16.0) * (0.94 if i % 2 == 0 else 0.42)
				q.append_array([a.x, a.y])
			_poli(q)
		"cadena":
			_aro(-0.46, 0.30, 0.34, 0.17)
			_aro(0.02, -0.06, 0.34, 0.17)
			_aro(0.50, -0.42, 0.34, 0.17)
		"tajofinal":
			_hoja_sable(Vector2(-0.52, 0.62), Vector2(0.52, -0.58))
			_aro(-0.20, 0.24, 1.00, 0.13, -1.45, 0.20)
			_aro(-0.20, 0.24, 1.24, 0.09, -1.15, -0.10)
		# armas de fuego
		"fusil":
			_poli([-0.98, 0.42, -0.90, 0.14, -0.42, -0.02, -0.34, 0.14, -0.50, 0.24, -0.92, 0.62])
			_poli([-0.44, -0.06, 0.96, -0.52, 0.98, -0.40, -0.36, 0.14])
			_linea([-0.18, 0.12, -0.10, 0.34], 0.10)
		"culatazo":
			_poli([-0.20, -0.30, 0.42, -0.46, 0.56, 0.22, -0.02, 0.40])
			_linea([-0.10, 0.02, -0.92, 0.40], 0.20)
			for g: float in [-0.7, 0.0, 0.7]:
				var a := Vector2.from_angle(g)
				_linea([0.5 + a.x * 0.22, -0.08 + a.y * 0.44, 0.5 + a.x * 0.46, -0.08 + a.y * 0.80], 0.11)
		"cerrojo":
			_caja(-0.92, -0.26, 1.84, 0.34)
			_linea([0.20, 0.0, 0.42, 0.56], 0.17)
			_bola(0.44, 0.64, 0.20)
			_linea([-0.20, -0.62, -0.74, -0.62], 0.12)
			_punta(-0.70, -0.62, PI, 0.28)
		"bala":
			_bala(0.10, 0, 1.25)
			_linea([-0.96, -0.24, -0.80, -0.24], 0.10)
			_linea([-0.96, 0.24, -0.80, 0.24], 0.10)
		"rebote":
			_linea([-0.92, -0.62, 0.0, 0.52, 0.60, -0.28], 0.15)
			_punta(0.62, -0.32, -0.92, 0.42)
			_linea([-0.70, 0.80, 0.70, 0.80], 0.15)
		"tambor":
			_aro(0, 0, 0.80, 0.15)
			for i in 6:
				var a := Vector2.from_angle(TAU * i / 6.0 - PI * 0.5) * 0.46
				_bola(a.x, a.y, 0.21 if i == 0 else 0.13)
		"perdigones":
			for i in 5:
				var g := lerpf(-0.62, 0.62, i / 4.0)
				var a := Vector2.from_angle(g)
				_linea([-0.80 + a.x * 0.50, a.y * 0.50, -0.80 + a.x * 1.05, a.y * 1.05], 0.09)
				_bola(-0.80 + a.x * 1.52, a.y * 1.52, 0.14)
			_bola(-0.80, 0, 0.18)
		"esquiva":
			_bola(0.30, -0.62, 0.22)
			_linea([0.24, -0.36, -0.04, 0.20, 0.34, 0.46, 0.22, 0.86], 0.18)
			_linea([-0.04, 0.20, -0.42, 0.56], 0.16)
			_linea([-0.96, -0.30, -0.36, -0.30], 0.11)
			_linea([-0.96, 0.06, -0.52, 0.06], 0.11)
		"salva":
			for y: float in [-0.56, 0.0, 0.56]:
				_bala(0.28 - absf(y) * 0.5, y, 0.72)
				_linea([-0.92, y, -0.52 - absf(y) * 0.3, y], 0.10)
		"metralla":
			_bola(0, 0, 0.26)
			for i in 8:
				var a := Vector2.from_angle(TAU * i / 8.0 + 0.2)
				_punta(a.x * 0.56, a.y * 0.56, TAU * i / 8.0 + 0.2, 0.32)
		"petardo":
			_l.draw_colored_polygon(PackedVector2Array([_p(-0.66, 0.36), _p(-0.30, 0.74), _p(0.38, 0.06), _p(0.02, -0.32)]), _col)
			_linea([0.22, -0.14, 0.44, -0.42, 0.40, -0.62], 0.10)
			for i in 5:
				var a := Vector2.from_angle(TAU * i / 5.0)
				_linea([0.44 + a.x * 0.14, -0.72 + a.y * 0.14, 0.44 + a.x * 0.30, -0.72 + a.y * 0.30], 0.08)
		"rayo":
			_poli([0.24, -0.96, -0.56, 0.16, -0.04, 0.16, -0.24, 0.96, 0.58, -0.22, 0.04, -0.22])
		"marca":
			for i in 4:
				_l.draw_set_transform(_c, PI * 0.5 * i)
				_l.draw_polyline(PackedVector2Array([Vector2(-0.80, -0.36) * _r, Vector2(-0.80, -0.80) * _r, Vector2(-0.36, -0.80) * _r]), _col, maxf(1.5, 0.17 * _r), true)
			_l.draw_set_transform(Vector2.ZERO)
			_bola(0, 0, 0.26)
		"lluvia_plomo":
			for p: Array in [[-0.44, -0.58], [0.40, -0.40], [-0.20, 0.04], [0.62, 0.30], [-0.56, 0.56], [0.14, 0.70]]:
				_bala(p[0], p[1], 0.50)
				_linea([p[0] - 0.62, p[1], p[0] - 0.42, p[1]], 0.07)
		# fruta
		"fruta":
			_fruta(0.0, 0.14, 0.86)
		"frutas":
			_fruta(-0.38, -0.12, 0.56)
			_fruta(0.40, 0.34, 0.56)
		"hoja":
			_poli([-0.76, 0.74, -0.66, -0.10, -0.10, -0.66, 0.80, -0.80, 0.68, 0.10, 0.12, 0.62])
			_linea([-0.92, 0.92, -0.60, 0.60], 0.13)
		"cascara":
			_aro(0, 0.06, 0.82, 0.15, 0.5, PI + 1.0)
			_aro(0, 0.06, 0.52, 0.15, -1.2, PI - 0.4)
			_bola(0.0, 0.06, 0.20)
		"reloj":
			_aro(0, 0, 0.78, 0.15)
			_linea([0, 0, 0, -0.48], 0.14)
			_linea([0, 0, 0.34, 0.16], 0.14)
		"raices":
			_linea([0, -0.90, 0, 0.0], 0.22)
			_linea([0, -0.10, -0.50, 0.24, -0.72, 0.84], 0.15)
			_linea([0, -0.10, 0.50, 0.24, 0.72, 0.84], 0.15)
			_linea([0, 0.0, -0.10, 0.50, 0.08, 0.92], 0.15)
			_linea([-0.90, -0.34, 0.90, -0.34], 0.10)
		"semilla":
			_poli([0.0, -0.10, 0.34, 0.22, 0.34, 0.62, 0.0, 0.92, -0.34, 0.62, -0.34, 0.22])
			_linea([0.0, 0.0, 0.0, -0.50], 0.12)
			_poli([0.0, -0.44, 0.26, -0.86, 0.74, -0.88, 0.50, -0.50])
			_poli([0.0, -0.38, -0.26, -0.74, -0.70, -0.74, -0.48, -0.42])
		"empacho":
			_aro(0, 0, 0.80, 0.13)
			_linea([-0.44, -0.34, -0.20, -0.14], 0.12)
			_linea([-0.20, -0.34, -0.44, -0.14], 0.12)
			_linea([0.44, -0.34, 0.20, -0.14], 0.12)
			_linea([0.20, -0.34, 0.44, -0.14], 0.12)
			_linea([-0.42, 0.42, -0.20, 0.26, 0.02, 0.42, 0.24, 0.26, 0.42, 0.42], 0.12)
		"racimo":
			for p: Array in [[-0.44, -0.26], [0.0, -0.26], [0.44, -0.26], [-0.22, 0.12], [0.22, 0.12], [0.0, 0.50]]:
				_bola(p[0], p[1], 0.23)
			_linea([0, -0.40, 0.08, -0.88], 0.12)
			_poli([0.10, -0.66, 0.40, -0.92, 0.70, -0.78, 0.42, -0.56])
		"mordisco":
			_bola(-0.10, 0.12, 0.72)
			var antes := _col
			_col = Color(0.06, 0.05, 0.06, _col.a)
			_bola(0.56, -0.18, 0.27)
			_bola(0.66, 0.24, 0.27)
			_col = antes
			_linea([-0.14, -0.50, -0.02, -0.94], 0.12)
		"arbol":
			_bola(0, -0.42, 0.50)
			_bola(-0.46, -0.10, 0.36)
			_bola(0.46, -0.10, 0.36)
			_linea([0, 0.0, 0, 0.82], 0.22)
			_linea([-0.50, 0.88, 0.50, 0.88], 0.13)
		"calice":
			_fruta(0.0, -0.24, 0.62)
			_linea([-0.62, 0.36, -0.30, 0.62, 0.30, 0.62, 0.62, 0.36], 0.14)
			_linea([0, 0.62, 0, 0.88], 0.14)
			_linea([-0.34, 0.92, 0.34, 0.92], 0.13)
		_:
			_aro(0, 0, 0.6)
