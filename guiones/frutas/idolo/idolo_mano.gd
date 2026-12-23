class_name IdoloMano
extends MeshInstance3D
## Mano suelta de basalto, con remates de oro y lava en las juntas. Una sola malla: los dedos los dobla el sombreador, asi que cierra
## el puno de verdad y se dibuja de una vez. La mueve quien la crea; ella solo guarda su postura y se deshace en bloques.
## Ejes: +Y hacia los dedos y +Z hacia donde mira la palma; el pulgar cae hacia +X en la derecha y hacia -X en la izquierda.
## Con talla 1 mide 2,4 m de la muneca a la punta de los dedos; el origen esta en la muneca y el centro de la palma, en y = 0,7.

const LARGO := 2.4
const PALMA := 0.70            ## altura del centro de la palma

## x del nudillo, su altura, largo de las tres falanges y ancho: del indice al menique
const DEDOS := [[0.415, 1.09, 0.43, 0.33, 0.29, 0.262], [0.138, 1.16, 0.47, 0.36, 0.31, 0.272], [-0.140, 1.12, 0.44, 0.34, 0.30, 0.262], [-0.405, 1.00, 0.35, 0.27, 0.25, 0.232]]

## posturas: [cuanto se cierra cada dedo, pulgar, garra, abanico]
const ABIERTA := [Vector4(-0.03, -0.05, -0.03, 0.0), 0.0, 0.06, 0.75]
const TENDIDA := [Vector4(0.0, 0.0, 0.0, 0.0), 0.28, 0.05, 0.12]
const SUELTA := [Vector4(0.10, 0.16, 0.24, 0.32), 0.15, 0.26, 0.45]
const CUENCO := [Vector4(0.10, 0.08, 0.08, 0.10), 0.05, 0.46, 0.12]
const ZARPA := [Vector4(0.06, 0.04, 0.05, 0.08), 0.10, 1.0, 0.95]
const PUNO := [Vector4(1.0, 1.0, 1.0, 1.0), 1.0, 0.0, 0.0]

var q: ShaderMaterial
var suelta := 0.0:             ## 0 entera, 1 deshecha en bloques
	set(v):
		suelta = v
		q.set_shader_parameter("suelta", v)
		visible = v < 0.999
var calor := 0.4:
	set(v):
		calor = v
		q.set_shader_parameter("calor", v)
var destello := 0.0:
	set(v):
		destello = v
		q.set_shader_parameter("destello", v)
var _dedos := Vector4.ZERO
var _pulgar := 0.0
var _garra := 0.0
var _abre := 0.5
static var _mallas := {}


static func crea(derecha: bool, talla := 1.0) -> IdoloMano:
	var m := IdoloMano.new()
	m.mesh = malla(derecha)
	m.q = pintura()
	m.material_override = m.q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	m.extra_cull_margin = 2.0
	m.scale = Vector3.ONE * talla
	m.pon(SUELTA)
	return m


static func pintura(grosor := 0.0062) -> ShaderMaterial:
	var p := ShaderMaterial.new()
	p.shader = load("res://sombreadores/idolo_piedra.gdshader")
	p.set_shader_parameter("grosor", grosor)
	return p


## Colocacion de una mano: donde queda el centro de la palma, hacia donde apuntan los dedos y hacia donde mira la palma
static func en(centro: Vector3, dedos: Vector3, palma: Vector3, talla := 1.0) -> Transform3D:
	var y := dedos.normalized()
	var x := y.cross(palma)
	x = x.normalized() if x.length() > 0.01 else y.cross(Vector3.RIGHT).normalized()
	var b := Basis(x, y, x.cross(y)).scaled(Vector3.ONE * talla)
	return Transform3D(b, centro - y * PALMA * talla)


## Se pone en esa postura, del todo o en parte (cuanto: 0..1)
func pon(postura: Array, cuanto := 1.0) -> void:
	_dedos = _dedos.lerp(postura[0], cuanto)
	_pulgar = lerpf(_pulgar, postura[1], cuanto)
	_garra = lerpf(_garra, postura[2], cuanto)
	_abre = lerpf(_abre, postura[3], cuanto)
	q.set_shader_parameter("dedos", _dedos)
	q.set_shader_parameter("pulgar", _pulgar)
	q.set_shader_parameter("garra", _garra)
	q.set_shader_parameter("abre", _abre)


static func malla(derecha: bool) -> ArrayMesh:
	if not _mallas.has(derecha):
		_mallas[derecha] = _forma(1.0 if derecha else -1.0).malla()
	return _mallas[derecha]


static func _forma(l: float) -> IdoloTalla:
	var t := IdoloTalla.new(l, 11)
	_palma(t)
	for i in 4:
		_dedo(t, i)
	_pulgar_(t)
	_muneca(t)
	return t


static func _palma(t: IdoloTalla) -> void:
	t.hueso()
	t.bloque([IdoloTalla.aro(0.70, 0.42, 0.06, 0.10), IdoloTalla.aro(0.90, 0.52, 0.28, 0.12), IdoloTalla.aro(1.12, 0.52, 0.76, 0.12, 0.0, 0.0, 0.03), IdoloTalla.aro(1.16, 0.46, 1.00, 0.10, 0.0, 0.0, 0.08), IdoloTalla.aro(1.02, 0.30, 1.13, 0.08, 0.0, 0.0, 0.09)])
	# el dorso lleva un ojo: rombo de lava con marco de oro sobre una losa tallada
	var losa := PackedVector2Array([Vector2(-0.36, 0.24), Vector2(0.36, 0.24), Vector2(0.46, 0.62), Vector2(0.30, 0.98), Vector2(-0.30, 0.94), Vector2(-0.46, 0.60)])
	t.losa(losa, -0.24, -0.335, 0.84)
	var rombo := PackedVector2Array([Vector2(0.0, 0.28), Vector2(0.25, 0.60), Vector2(0.0, 0.92), Vector2(-0.25, 0.60)])
	t.losa(rombo, -0.33, -0.395, 0.80, IdoloTalla.ORO)
	var ojo := PackedVector2Array([Vector2(0.0, 0.42), Vector2(0.135, 0.60), Vector2(0.0, 0.78), Vector2(-0.135, 0.60)])
	t.losa(ojo, -0.39, -0.425, 0.75, IdoloTalla.LAVA, false, 0.0)
	# las rayas de la mano, encendidas
	var z := 0.262
	t.veta(PackedVector3Array([Vector3(0.44, 0.86, z), Vector3(0.20, 0.80, z), Vector3(-0.10, 0.86, z), Vector3(-0.42, 0.80, z)]), 0.050, Vector3.BACK)
	t.veta(PackedVector3Array([Vector3(0.42, 0.70, z), Vector3(0.12, 0.62, z), Vector3(-0.14, 0.52, z), Vector3(-0.38, 0.48, z)]), 0.050, Vector3.BACK)
	t.veta(PackedVector3Array([Vector3(0.36, 0.74, z), Vector3(0.10, 0.56, z), Vector3(0.05, 0.36, z), Vector3(0.12, 0.16, z)]), 0.058, Vector3.BACK)


static func _dedo(t: IdoloTalla, i: int) -> void:
	var d: Array = DEDOS[i]
	var x: float = d[0]
	var y0: float = d[1]
	var y1: float = y0 + d[2]
	var y2: float = y1 + d[3]
	var y3: float = y2 + d[4]
	var w: float = d[5]
	var j := Vector4(x, y0, y1, y2)
	# falange con el nudillo abultado
	t.hueso(i, 1, j)
	t.bloque([IdoloTalla.teja(w * 0.84, w * 0.90, y0 - 0.09, 0.05, x), IdoloTalla.teja(w * 1.06, w * 1.26, y0 + 0.04, 0.09, x, -0.015), IdoloTalla.teja(w * 0.94, w * 1.02, y1 - 0.11, 0.06, x), IdoloTalla.teja(w * 0.72, w * 0.76, y1 - 0.025, 0.04, x)])
	t.veta(PackedVector3Array([Vector3(x - 0.02, y0 + 0.10, -w * 0.575), Vector3(x + 0.03, y0 + 0.19, -w * 0.555), Vector3(x - 0.02, y0 + 0.30, -w * 0.525)]), 0.034, Vector3.FORWARD)
	t.bloque([IdoloTalla.cuadro(w * 0.62, w * 0.62, y1 - 0.09, x), IdoloTalla.cuadro(w * 0.62, w * 0.62, y1 + 0.05, x)], IdoloTalla.LAVA, false, 0.0, 0)
	t.hueso(i, 2, j)
	t.bloque([IdoloTalla.teja(w * 0.78, w * 0.82, y1 - 0.02, 0.05, x), IdoloTalla.teja(w * 1.00, w * 1.10, y1 + 0.07, 0.07, x, -0.008), IdoloTalla.teja(w * 0.90, w * 0.95, y2 - 0.09, 0.05, x), IdoloTalla.teja(w * 0.68, w * 0.70, y2 - 0.02, 0.04, x)])
	t.bloque([IdoloTalla.cuadro(w * 0.58, w * 0.58, y2 - 0.08, x), IdoloTalla.cuadro(w * 0.58, w * 0.58, y2 + 0.05, x)], IdoloTalla.LAVA, false, 0.0, 0)
	t.hueso(i, 3, j)
	t.bloque([IdoloTalla.teja(w * 0.76, w * 0.80, y2 - 0.015, 0.05, x), IdoloTalla.teja(w * 0.95, w * 1.00, y2 + 0.06, 0.06, x), IdoloTalla.teja(w * 0.84, w * 0.84, y3 - 0.12, 0.05, x, 0.005), IdoloTalla.teja(w * 0.50, w * 0.46, y3, 0.03, x, 0.03)], IdoloTalla.PIEDRA, true, 0.0, 2)
	# una de oro
	var h := w * 0.30
	t.losa(PackedVector2Array([Vector2(x - h, y2 + 0.11), Vector2(x + h, y2 + 0.11), Vector2(x + h * 0.95, y3 - 0.09), Vector2(x, y3 - 0.02), Vector2(x - h * 0.95, y3 - 0.09)]), -w * 0.36, -w * 0.56, 0.84, IdoloTalla.ORO, true, 0.0)


## Tallado a lo largo de +Y, con la yema hacia +Z; el sombreador lo lleva a su sitio
static func _pulgar_(t: IdoloTalla) -> void:
	var y1 := 0.42
	var y2 := 0.80
	var y3 := 1.14
	var w := 0.30
	var j := Vector4(1.0, 0.0, y1, y2)
	t.hueso(4, 0, j)
	t.bloque([IdoloTalla.aro(0.30, 0.34, -0.14, 0.07), IdoloTalla.aro(0.40, 0.44, 0.06, 0.09), IdoloTalla.aro(0.34, 0.36, y1 - 0.10, 0.07), IdoloTalla.aro(0.22, 0.24, y1 - 0.02, 0.05)])
	t.bloque([IdoloTalla.cuadro(w * 0.52, w * 0.52, y1 - 0.06), IdoloTalla.cuadro(w * 0.52, w * 0.52, y1 + 0.05)], IdoloTalla.LAVA, false, 0.0, 0)
	t.hueso(4, 2, Vector4(1.0, 0.0, y1, y2))
	t.bloque([IdoloTalla.teja(w * 0.78, w * 0.82, y1 - 0.02, 0.05), IdoloTalla.teja(w * 1.04, w * 1.12, y1 + 0.08, 0.08), IdoloTalla.teja(w * 0.90, w * 0.95, y2 - 0.09, 0.05), IdoloTalla.teja(w * 0.70, w * 0.72, y2 - 0.02, 0.04)], IdoloTalla.PIEDRA, true, 0.0, 2)
	t.bloque([IdoloTalla.cuadro(w * 0.58, w * 0.58, y2 - 0.08), IdoloTalla.cuadro(w * 0.58, w * 0.58, y2 + 0.05)], IdoloTalla.LAVA, false, 0.0, 0)
	t.hueso(4, 3, Vector4(1.0, 0.0, y1, y2))
	t.bloque([IdoloTalla.teja(w * 0.78, w * 0.80, y2 - 0.015, 0.05), IdoloTalla.teja(w * 1.02, w * 1.00, y2 + 0.07, 0.07), IdoloTalla.teja(w * 0.88, w * 0.82, y3 - 0.12, 0.05), IdoloTalla.teja(w * 0.52, w * 0.46, y3, 0.03, 0.0, 0.03)], IdoloTalla.PIEDRA, true, 0.0, 2)
	var h := w * 0.31
	t.losa(PackedVector2Array([Vector2(-h, y2 + 0.13), Vector2(h, y2 + 0.13), Vector2(h * 0.95, y3 - 0.09), Vector2(0.0, y3 - 0.02), Vector2(-h * 0.95, y3 - 0.09)]), -w * 0.34, -w * 0.56, 0.84, IdoloTalla.ORO, true, 0.0)


## Brazalete de oro, munon roto con la lava a la vista y unas piedras que lo siguen
static func _muneca(t: IdoloTalla) -> void:
	t.hueso()
	t.bloque([IdoloTalla.aro(0.84, 0.58, -0.17, 0.13), IdoloTalla.aro(0.98, 0.70, -0.10, 0.16), IdoloTalla.aro(0.98, 0.70, 0.06, 0.16), IdoloTalla.aro(0.84, 0.58, 0.13, 0.13)], IdoloTalla.ORO)
	t.bloque([IdoloTalla.aro(0.60, 0.40, -0.46, 0.09), IdoloTalla.aro(0.80, 0.54, -0.15, 0.12)], IdoloTalla.PIEDRA, true, 0.045)
	t.bloque([IdoloTalla.aro(0.36, 0.22, -0.56, 0.05), IdoloTalla.aro(0.50, 0.32, -0.40, 0.07)], IdoloTalla.LAVA, false, 0.03)
	for p: Array in [[Vector3(-0.16, -0.66, 0.05), 0.24], [Vector3(0.20, -0.74, -0.06), 0.18], [Vector3(0.0, -0.98, 0.02), 0.13]]:
		var c: Vector3 = p[0]
		var r: float = p[1]
		t.bloque([IdoloTalla.teja(r * 0.8, r * 0.7, c.y - r * 0.5, r * 0.2, c.x, c.z), IdoloTalla.teja(r * 1.3, r * 1.1, c.y, r * 0.3, c.x, c.z), IdoloTalla.teja(r * 0.7, r * 0.7, c.y + r * 0.6, r * 0.2, c.x, c.z)], IdoloTalla.PIEDRA, true, r * 0.16)
