class_name CumuloNimbo
extends RefCounted
## Mallas de nube: bolas de dibujo con la panza plana en y = 0. Cada bola lleva detras una copia del reves que hace de contorno.


## bolas: centro (x, y, z) y radio (w), en metros
static func malla(bolas: Array[Vector4], lados := 14, anillos := 7) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var cu := PackedFloat32Array()
	var c := PackedInt32Array()
	for k in bolas.size():
		var b := bolas[k]
		var azar := fmod(k * 0.618 + 0.1, 1.0)
		for tinta in 2:
			var i0 := v.size()
			for a in anillos + 1:
				var f := PI * a / anillos
				for l in lados + 1:
					var g := TAU * l / lados
					var d := Vector3(sin(f) * cos(g), cos(f), sin(f) * sin(g))
					v.append(Vector3(b.x, b.y, b.z) + d * b.w)
					n.append(d)
					uv.append(Vector2(azar, tinta))
					cu.append_array([b.x, b.y, b.z, b.w])
			for a in anillos:
				for l in lados:
					var p := i0 + a * (lados + 1) + l
					var q := p + lados + 1
					# Godot ve por delante las caras en el sentido de las agujas
					var cara := [p, p + 1, q, p + 1, q + 1, q]
					if tinta == 0:
						cara.reverse()
					c.append_array(cara)
	var r := []
	r.resize(Mesh.ARRAY_MAX)
	r[Mesh.ARRAY_VERTEX] = v
	r[Mesh.ARRAY_NORMAL] = n
	r[Mesh.ARRAY_TEX_UV] = uv
	r[Mesh.ARRAY_CUSTOM0] = cu
	r[Mesh.ARRAY_INDEX] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m


static func pintura() -> ShaderMaterial:
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/nimbo_nube.gdshader")
	return q


## Lista para colgar, con su pintura propia
static func pieza(m: ArrayMesh) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	p.mesh = m
	p.material_override = pintura()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.extra_cull_margin = 0.5
	return p
