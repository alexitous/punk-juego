class_name PoneForro
extends Node3D
## Le forran el casco de cobre, en el dique seco de Yunque: las planchas saltan a su sitio de proa a popa, una detras de otra, con sus chispas y sus martillazos. Como PoneQuilla, solo se
## ve durante el Plano: el barco de verdad sigue en el muelle, y al acabar sale forrado. Son las de la pieza `forro` de mar/barco.glb: el alfa de sus colores dice de cual es cada cara.

const DURA := 6.4
const EMPIEZA := 0.8           ## la primera ya esta en su sitio
const ACABA := 5.1             ## y la ultima
const VUELA := 0.36            ## segundos que tarda en llegar cada una
const DESDE_DONDE := Vector3(1.5, 0.75, 0.35)      ## hacia fuera, hacia arriba y hacia popa
const CALA := 0.06             ## la quilla apoyada en los calzos, con el agua del barco a ras del suelo de la isla
const GOLPE_CADA := 3          ## planchas por martillazo que se oye

var _t := 0.0
var _barco: Node3D
var _lado := 1.0               ## la banda que se ve
var _planchas: Array[MeshInstance3D] = []
var _donde := PackedVector3Array()      ## el centro de cada una
var _hechas := 0


## Centrado ahi, con la proa hacia `proa` (como la del bote amarrado) y visto por la banda que mire a `ojo`
static func pon(juego: Node3D, donde: Vector3, proa: float, ojo: Vector3) -> PoneForro:
	var p := PoneForro.new()
	p.position = donde + Vector3.UP * CALA
	p.rotation.y = proa
	p._lado = 1.0 if Basis(Vector3.UP, proa).x.dot(ojo - donde) >= 0.0 else -1.0
	juego.add_child(p)
	return p


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_barco = Mar.bote()
	add_child(_barco)
	var forro: MeshInstance3D = _barco.find_child("forro", true, false)
	for trozo in planchas(forro.mesh, _lado):
		var n := MeshInstance3D.new()
		n.mesh = trozo
		n.material_override = forro.material_override
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		_barco.add_child(n)
		_planchas.append(n)
		_donde.append(trozo.get_aabb().get_center())


## El forro, partido en sus planchas: las de esa banda y lo de popa, que es una sola. De proa a popa
static func planchas(entero: Mesh, lado: float) -> Array[ArrayMesh]:
	var a := entero.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var i: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	var de := {}
	for k in range(0, i.size(), 3):
		var cual := roundi(c[i[k]].a * 255.0)
		if cual < 255 and (v[i[k]].x + v[i[k + 1]].x + v[i[k + 2]].x) * lado > -0.4:
			if not de.has(cual):
				de[cual] = PackedInt32Array()
			var t: PackedInt32Array = de[cual]
			t.append_array([i[k], i[k + 1], i[k + 2]])
			de[cual] = t
	var orden := de.keys()
	orden.sort()
	var salen: Array[ArrayMesh] = []
	for cual: int in orden:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q: int in de[cual]:
			st.set_normal((a[Mesh.ARRAY_NORMAL] as PackedVector3Array)[q])
			st.set_color(Color(c[q], 1.0))
			st.set_uv((a[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[q])
			st.set_uv2((a[Mesh.ARRAY_TEX_UV2] as PackedVector2Array)[q])
			st.add_vertex(v[q])
		salen.append(st.commit())
	return salen


## Cuando queda clavada la plancha n: cada vez mas seguidas
func cuando(n: int) -> float:
	return lerpf(EMPIEZA, ACABA, pow(float(n) / maxi(1, _planchas.size() - 1), 0.86))


func _process(dt: float) -> void:
	_t += dt
	for n in range(_hechas, _planchas.size()):
		var u := 1.0 - (cuando(n) - _t) / VUELA
		if u <= 0.0:
			break
		var p := _planchas[n]
		p.visible = true
		var falta := 1.0 - minf(1.0, u * u)
		var gira := Basis(Vector3.RIGHT, -1.1 * falta) * Basis(Vector3.UP, 0.7 * falta * _lado)
		p.transform = Transform3D(gira, _donde[n] - gira * _donde[n] + DESDE_DONDE * Vector3(_lado, 1.0, 1.0) * falta)
		if u >= 1.0:
			_hechas = n + 1
			_clava(n)
	_barco.rotation.z = lerpf(_barco.rotation.z, 0.0, 1.0 - exp(-14.0 * dt))
	if _t >= DURA:
		queue_free()


func _clava(n: int) -> void:
	var ahi := _barco.global_transform * _donde[n]
	var fuera := global_basis.x * _lado
	var ultima := n == _planchas.size() - 1
	Efectos.chispas(get_parent(), ahi + fuera * 0.12, fuera, Color(1.0, 0.80, 0.42), 14 if ultima else 5)
	_barco.rotation.z += 0.006 * _lado * (3.0 if ultima else 1.0)
	if ultima or n % GOLPE_CADA == 0:
		Sonido.toca("golpe_bronce", ahi, 1.0 if ultima else 0.6, 0.86 if ultima else 1.15 + 0.03 * (n % 4))
	if ultima:
		Efectos.humo(get_parent(), global_position + Vector3.DOWN * 0.7 + fuera * 0.9, Color(0.98, 0.93, 0.86), 10, 0.18, 1.8, 0.4, 0.9)
