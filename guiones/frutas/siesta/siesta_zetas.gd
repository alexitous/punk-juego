class_name SiestaZetas
extends Node3D
## Zetas gordas que le salen de la cabeza a quien duerme: suben haciendo eses, crecen y se deshacen. Siempre de cara a la camara.
## Quien las crea las mueve (`donde`) y las apaga (`sale = false`); se borran solas cuando sube la ultima.

const CADA := 0.52
const VIVE := 1.35
const CABEN := 4

var donde := Vector3.ZERO
var sale := true
var talla := 1.0
var _grupo: MultiMeshInstance3D
var _edad := PackedFloat32Array()
var _de := PackedVector3Array()
var _falta := 0.0
var _turno := 0


static func crea(mundo: Node, donde_: Vector3, talla_ := 1.0) -> SiestaZetas:
	var z := SiestaZetas.new()
	z.donde = donde_
	z.talla = talla_
	z.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	z._grupo = SiestaMalla.grupo(SiestaPiezas.zeta(), CABEN, 0.0055)
	z.add_child(z._grupo)
	for i in CABEN:
		z._edad.append(-1.0)
		z._de.append(Vector3.ZERO)
	mundo.add_child(z)
	return z


func _process(dt: float) -> void:
	_falta -= dt
	if sale and _falta <= 0.0:
		_falta = CADA
		_edad[_turno] = 0.0
		_de[_turno] = donde
		_turno = (_turno + 1) % CABEN
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	# lo que cabe por encima hasta el borde de la pantalla: con quien duerme pegado a la camara suben menos y se van mas de lado
	var o := c.global_transform.affine_inverse() * donde
	var ancho := get_viewport().get_visible_rect().size
	var medio := tan(deg_to_rad(c.fov) * 0.5) * (1.0 if c.keep_aspect == Camera3D.KEEP_HEIGHT else ancho.y / ancho.x)
	var grande := lerpf(1.0, talla, 0.8)
	var sube := clampf(-o.z * medio - o.y - 0.36 * talla, 0.45, 1.10 * grande)
	var vivas := false
	for i in CABEN:
		if _edad[i] < 0.0:
			continue
		_edad[i] += dt / VIVE
		var u := _edad[i]
		if u >= 1.0:
			_edad[i] = -1.0
			_grupo.multimesh.set_instance_transform(i, SiestaMalla.NADA)
			continue
		vivas = true
		var ladea := sin(u * 7.0 + i * 1.7)
		var k := talla * lerpf(0.17, 0.44, smoothstep(0.0, 0.75, u)) * (1.0 - smoothstep(0.80, 1.0, u)) * (1.0 + 0.35 * sin(minf(1.0, u * 7.0) * PI))
		var p := _de[i] + Vector3.UP * (0.08 + (sube - 0.08) * u) + c.global_basis.x * ((0.14 + 0.78 * u + 0.08 * ladea) * grande + 0.45 * u * (1.10 * grande - sube))
		_grupo.multimesh.set_instance_transform(i, Transform3D(c.global_basis * Basis(Vector3.BACK, 0.26 * ladea) * Basis.from_scale(Vector3.ONE * maxf(k, 0.0001)), p))
	if not vivas and not sale:
		queue_free()
