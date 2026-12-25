class_name Bandera
extends MeshInstance3D
## La bandera de un barco en lo alto de su asta: ondea y, si lo toman, baja. La mueve el sombreador de todo lo del mar (mar_pieza: UV2.y, lo que sube y baja cada vertice, a destiempo segun el
## alfa), asi que la tela se hace tumbada y se pone de pie girandola. Un dibujo, y nada que compilar

const LARGO := 2.7
const ANCHO := 1.5
const TRAMOS := 9
const ONDEA := 0.26            ## metros, en la punta
const ALTO := 7.55             ## de su centro
const ABAJO := 4.0
## de cada barco (Islas.CUBIERTAS), de arriba abajo: las mismas franjas que lleva en el tope
const COLORES := {"patrullera": [Color(0.34, 0.50, 0.84), Color(0.99, 0.985, 0.96), Color(0.34, 0.50, 0.84)], "pirata": [Color(0.42, 0.24, 0.32), Color(0.95, 0.77, 0.42), Color(0.42, 0.24, 0.32)]}

var _dura := 0.0
var _u := 0.0


func _init(cual: String, zona: int) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = _tela(COLORES[cual], IslasMar.material(zona))
	rotation.x = PI * 0.5
	extra_cull_margin = 1.0


static func _tela(franjas: Array, mat: Material) -> ArrayMesh:
	var t := TallerMar.new()
	for i in TRAMOS:
		for k in franjas.size():
			var x0 := LARGO * i / TRAMOS
			var x1 := LARGO * (i + 1) / TRAMOS
			var z0 := ANCHO * (float(k) / franjas.size() - 0.5)
			var z1 := ANCHO * (float(k + 1) / franjas.size() - 0.5)
			var lados := int(k == franjas.size() - 1) + 2 * int(i == TRAMOS - 1) + 4 * int(k == 0)
			t.cara(Vector3(x0, 0.0, z1), Vector3(x1, 0.0, z1), Vector3(x1, 0.0, z0), Vector3(x0, 0.0, z0), franjas[k], 0.5, lados)
			t.cara(Vector3(x1, 0.0, z1), Vector3(x0, 0.0, z1), Vector3(x0, 0.0, z0), Vector3(x1, 0.0, z0), franjas[k], 0.5, lados & 5 | (8 if lados & 2 else 0))
	for q in t._v.size():
		var u := t._v[q].x / LARGO
		t._l[q].y = ONDEA * u
		t._c[q].a = fposmod(1.6 * (1.0 - u), 1.0)
	return t.malla(mat)


func baja(segundos: float) -> void:
	_dura = segundos


func _process(dt: float) -> void:
	if _dura > 0.0 and _u < 1.0:
		_u = minf(1.0, _u + dt / _dura)
	position.y = lerpf(ALTO, ABAJO, _u * _u * (3.0 - 2.0 * _u))
	scale.x = lerpf(1.0, 0.45, smoothstep(0.75, 1.0, _u))
