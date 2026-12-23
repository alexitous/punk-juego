class_name CintaOrbita
extends MeshInstance3D
## Cuatro cintas curvas como mucho en una sola llamada de dibujo: rastros de lunas y lineas de gravedad. Los puntos van en el mundo.

const TIRAS := 4
const PUNTOS := 16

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


func apaga(tira: int) -> void:
	for i in PUNTOS:
		_p[tira * PUNTOS + i] = Vector4.ZERO


## Manda los puntos a la tarjeta: una vez por cuadro, cuando ya estan todos
func sube() -> void:
	_q.set_shader_parameter("puntos", _p)
