class_name HilvanPuntadas
extends MultiMeshInstance3D
## Puntadas sueltas de hilo gordo: las que la aguja deja en el aire y las que se quedan cosidas a un rival. Todas las del mundo van en
## una llamada de dibujo; el nodo se borra solo cuando lleva un rato sin ninguna.

const CABEN := 72
const SALE := 0.07
const ACABA := 0.24
const DESCANSA := 0.6

static var _vivo: HilvanPuntadas

var _lista: Array[Dictionary] = []
var _quieto := 0.0


static func de(mundo: Node) -> HilvanPuntadas:
	if not is_instance_valid(_vivo) or _vivo.is_queued_for_deletion() or _vivo.get_parent() != mundo:
		_vivo = _nuevo()
		mundo.add_child(_vivo)
	_vivo._quieto = 0.0
	return _vivo


static func _nuevo() -> HilvanPuntadas:
	var n := HilvanPuntadas.new()
	var m := HilvanPiezas.copias(HilvanPiezas.puntada(), CABEN, 0.0036)
	n.multimesh = m.multimesh
	n.material_override = m.material_override
	n.cast_shadow = m.cast_shadow
	n.custom_aabb = m.custom_aabb
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	m.free()
	return n


## Una puntada de `a` a `b`. sigue: si es de alguien, va con el (los puntos, en ese momento, en el mundo)
func pon(a: Vector3, b: Vector3, espera := 0.0, dura := 0.5, talla := 1.0, sigue: Luchador = null) -> void:
	if _lista.size() >= CABEN:
		_lista.pop_front()
	var y := (b - a).normalized()
	var z := Vector3.UP - y * y.y
	z = z.normalized() if z.length() > 0.05 else Vector3.BACK
	var t := Transform3D(Basis(y.cross(z), y, z), (a + b) * 0.5)
	if sigue != null:
		t = sigue.global_transform.affine_inverse() * t
	_lista.append({"t": t, "edad": -espera, "dura": dura, "talla": talla, "largo": a.distance_to(b) / HilvanPiezas.PUNTADA, "sigue": sigue})


## Hilera de puntadas con sus huecos, dadas una tras otra
func hilera(a: Vector3, b: Vector3, cuantas: int, cada := 0.02, dura := 0.5) -> void:
	for i in cuantas:
		var u := (i + 0.19) / cuantas
		var v := (i + 0.81) / cuantas
		pon(a.lerp(b, u), a.lerp(b, v), cada * i, dura)


func _process(dt: float) -> void:
	var n := 0
	var camara := get_viewport().get_camera_3d()
	for i in range(_lista.size() - 1, -1, -1):
		var p := _lista[i]
		p["edad"] += dt
		if p["edad"] > p["dura"] + ACABA or (p["sigue"] != null and not is_instance_valid(p["sigue"])):
			_lista.remove_at(i)
	for p in _lista:
		var edad: float = p["edad"]
		if edad <= 0.0:
			continue
		var t: Transform3D = p["t"]
		if p["sigue"] != null:
			t = (p["sigue"] as Luchador).get_global_transform_interpolated() * t
		var k := clampf(edad / SALE, 0.0, 1.0)
		var fin := clampf((edad - float(p["dura"])) / ACABA, 0.0, 1.0)
		var talla: float = float(p["talla"]) * (k + 0.35 * sin(k * PI)) * (1.0 - fin * fin)
		# la barriga de la puntada, hacia quien mira
		if camara != null:
			var y := t.basis.y.normalized()
			var z := camara.global_position - t.origin
			z -= y * z.dot(y)
			if z.length() > 0.05:
				z = z.normalized()
				t.basis = Basis(y.cross(z), y, z)
		t.origin.y -= 0.25 * fin * fin
		t.basis = t.basis.orthonormalized().scaled_local(Vector3(talla, float(p["largo"]) * minf(1.0, k + 0.2) * (1.0 - 0.5 * fin), talla).max(Vector3.ONE * 0.01))
		multimesh.set_instance_transform(n, global_transform.affine_inverse() * t)
		n += 1
	multimesh.visible_instance_count = n
	_quieto = 0.0 if n > 0 or not _lista.is_empty() else _quieto + dt
	if _quieto > DESCANSA:
		queue_free()


static func muestra(padre: Node3D) -> void:
	var n := _nuevo()
	padre.add_child(n)
	n.set_process(false)
	n.multimesh.visible_instance_count = 1
	n.multimesh.set_instance_transform(0, Transform3D())
