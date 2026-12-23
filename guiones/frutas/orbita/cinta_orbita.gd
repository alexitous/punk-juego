class_name CintaOrbita
extends MeshInstance3D
## Cuatro cintas curvas como mucho en una sola llamada de dibujo: rastros de lunas y lineas de gravedad. Los puntos van en el mundo.

const TIRAS := 4
const PUNTOS := 20             ## como en el sombreador

var _p := PackedVector4Array()
var _q: ShaderMaterial
static var _malla: ArrayMesh


static func crea(colores: Array[Color], opaco := 0.92) -> CintaOrbita:
	if _malla == null:
		var v := PackedVector3Array()
		var u := PackedVector2Array()
		var w := PackedVector2Array()
		var k := PackedInt32Array()
		for t in TIRAS:
			for i in PUNTOS:
				for l in 2:
					v.append(Vector3.ZERO)
					u.append(Vector2(l, float(i) / (PUNTOS - 1)))
					w.append(Vector2(t, i))
				if i < PUNTOS - 1:
					var a := (t * PUNTOS + i) * 2
					k.append_array([a, a + 1, a + 2, a + 2, a + 1, a + 3])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_TEX_UV] = u
		a[Mesh.ARRAY_TEX_UV2] = w
		a[Mesh.ARRAY_INDEX] = k
		_malla = ArrayMesh.new()
		_malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var c := CintaOrbita.new()
	c.mesh = _malla
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	c.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)   # las coloca el sombreador
	c._q = ShaderMaterial.new()
	c._q.shader = load("res://sombreadores/orbita_cinta.gdshader")
	c._q.set_shader_parameter("colores", PackedColorArray([colores[0], colores[1 % colores.size()], colores[2 % colores.size()], colores[3 % colores.size()]]))
	c._q.set_shader_parameter("opaco", opaco)
	c.material_override = c._q
	c._p.resize(TIRAS * PUNTOS)
	return c


func pon(tira: int, i: int, donde: Vector3, medio: float) -> void:
	_p[tira * PUNTOS + i] = Vector4(donde.x, donde.y, donde.z, medio)


## Cinta por el camino que se acaba de recorrer: `camino`, un punto por paso de fisica, el ultimo el de ahora. f: parte del paso que se ve.
## salto: pasos entre punto y punto. empieza: pasos que se deja por detras de la cabeza. redondea: lima las esquinas de los giros bruscos.
## punta: parte de la cinta en que se abre desde la cabeza; con 0 empieza a todo lo ancho, que solo vale si la tapa algo
func rastro(tira: int, camino: PackedVector3Array, f: float, salto: float, medio: float, empieza := 0.0, redondea := false, punta := 0.0) -> void:
	var n := camino.size()
	var x := n - 2.0 + f - empieza
	for i in PUNTOS:
		var p := _en(camino, x, n)
		if redondea and i > 0:
			p = p * 0.5 + (_en(camino, minf(x + 1.7, n - 2.0 + f), n) + _en(camino, x - 1.7, n)) * 0.25
		var s := float(i) / (PUNTOS - 1)
		var abre := 1.0 if punta <= 0.0 else sin(PI * 0.5 * minf(1.0, s / punta))
		_p[tira * PUNTOS + i] = Vector4(p.x, p.y, p.z, medio * abre * (1.0 - s * s * (3.0 - 2.0 * s) * 0.55 - s * 0.45))
		x -= salto


## Cinta de forma fija: `forma`, sus puntos vistos desde `donde`; `anchos`, su medio ancho en cada uno. Es lo mas barato: vale para lo que solo gira
func sigue(tira: int, donde: Transform3D, forma: PackedVector3Array, anchos: PackedFloat32Array, k := 1.0) -> void:
	var j := tira * PUNTOS
	for i in PUNTOS:
		var p := donde * forma[i]
		_p[j + i] = Vector4(p.x, p.y, p.z, anchos[i] * k)


static func _en(camino: PackedVector3Array, x: float, n: int) -> Vector3:
	if x <= 0.0:
		return camino[0]
	var i := mini(int(x), n - 1)
	return camino[i].lerp(camino[mini(i + 1, n - 1)], x - i)


func apaga(tira: int) -> void:
	for i in PUNTOS:
		_p[tira * PUNTOS + i] = Vector4.ZERO


## Manda los puntos a la tarjeta: una vez por cuadro, cuando ya estan todos
func sube() -> void:
	_q.set_shader_parameter("puntos", _p)
