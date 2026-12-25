class_name PoneQuilla
extends Node3D
## Le ponen la quilla al barco, en el hueco del agua junto al taller: sube colgado de sus dos cinchas, la pieza entra por debajo, dos martillazos y al agua otra vez.
## Solo se ve durante el Plano; el barco de verdad sigue amarrado en el muelle.

const DURA := 6.0
const SUBE := 1.5              ## segundos que tarda en salir del agua
const ENTRA := 2.9             ## cuando la quilla llega a su sitio
const GOLPES := [3.1, 3.55]
const BAJA := 4.1              ## y cuando empieza a bajar
const ALTO := 1.75             ## metros que sube
const HIERRO := Color(0.30, 0.27, 0.30)

var _t := 0.0
var _barco: Node3D
var _quilla: MeshInstance3D
var _dados := 0


## Con el casco a lo largo de la orilla, para que se vea de lado
static func pon(juego: Node3D, donde: Vector3) -> PoneQuilla:
	var p := PoneQuilla.new()
	var agua: float = juego.escenario.datos.nivel_del_mar if is_finite(juego.escenario.datos.nivel_del_mar) else 0.0
	p.position = Vector3(donde.x, agua, donde.z)
	var al_mar := Islas.al_mar(juego.viaje.donde)
	p.rotation.y = atan2(al_mar.x, al_mar.z) - 0.5 + PI * 0.5
	juego.add_child(p)
	return p


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_barco = Mar.bote()
	add_child(_barco)
	_quilla = MeshInstance3D.new()
	_quilla.mesh = _malla()
	_quilla.material_override = Aspecto.liso(HIERRO, 0.02)
	add_child(_quilla)
	for z: float in [-1.5, 1.5]:      # las cinchas
		var c := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = Vector3(0.05, 7.0, 0.16)
		c.mesh = m
		c.material_override = _quilla.material_override
		c.position = Vector3(0.0, 4.2, z)
		_barco.add_child(c)
	_coloca()


## Una aleta: mas larga arriba que abajo
static func _malla() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g := 0.09
	var p := [Vector3(0, 0, -1.7), Vector3(0, 0, 1.5), Vector3(0, -0.85, 1.1), Vector3(0, -0.85, -0.6)]
	for lado: float in [-1.0, 1.0]:
		var q := p.map(func(v: Vector3) -> Vector3: return v + Vector3(g * lado, 0, 0))
		for t: Array in ([[0, 1, 2], [0, 2, 3]] if lado < 0.0 else [[2, 1, 0], [3, 2, 0]]):
			for i: int in t:
				st.set_normal(Vector3(lado, 0, 0))
				st.add_vertex(q[i])
	for i in 4:
		var a: Vector3 = p[i]
		var b: Vector3 = p[(i + 1) % 4]
		var n := (b - a).cross(Vector3.RIGHT).normalized()
		var h := Vector3(g, 0, 0)
		for v: Vector3 in [a - h, b + h, b - h, a - h, a + h, b + h]:
			st.set_normal(n)
			st.add_vertex(v)
	return st.commit()


func _coloca() -> void:
	var arriba := smoothstep(0.2, SUBE, _t) * (1.0 - smoothstep(BAJA, BAJA + 1.3, _t))
	_barco.position.y = ALTO * arriba + (0.06 * sin(_t * 2.1) if arriba > 0.99 else 0.0)
	_barco.rotation.z = 0.035 * sin(_t * 1.7) * arriba
	var entra := smoothstep(SUBE, ENTRA, _t)
	_quilla.visible = _t > SUBE * 0.6
	_quilla.position = Vector3((1.0 - entra) * 3.2, _barco.position.y - 0.42 - 0.5 * sin(entra * PI), 0.0)


func _process(dt: float) -> void:
	_t += dt
	_coloca()
	if _dados < GOLPES.size() and _t >= GOLPES[_dados]:
		var z: float = [-0.9, 0.8][_dados]
		_dados += 1
		var p := _quilla.global_position + global_basis * Vector3(0.25, 0.0, z)
		Efectos.chispas(get_parent(), p, Vector3.UP, Color(1.0, 0.86, 0.45), 12)
		_barco.position.y += 0.05
	if _t >= BAJA + 1.1 and _t - dt < BAJA + 1.1:
		Efectos.humo(get_parent(), global_position + Vector3.UP * 0.2, Color(0.92, 0.97, 0.99), 14, 0.22, 2.6, 0.5, 1.2)
	if _t >= DURA:
		queue_free()
