class_name IdoloMascara
extends MeshInstance3D
## La cara del dios: mascara colosal de basalto con corona de columnas, cejas de oro y lava detras de los ojos y de los dientes.
## Tiene dos caras iguales, una a cada lado: mira hacia delante y hacia atras a la vez, y asi tambien se ve desde la espalda de quien la usa.
## Una sola malla; los parpados y la mandibula los mueve el sombreador. Ejes: +Y arriba y +Z hacia donde mira.
## Con talla 1 mide 4 m de la barbilla a lo alto de la corona; el origen esta entre los ojos.

const ALTO := 4.0
const BARBILLA := -1.72        ## altura de la barbilla
const CORONA := 2.40           ## y de lo mas alto
const OJO := Vector3(0.62, 0.17, 0.66)      ## de donde sale el chorro del ojo de +X

var q: ShaderMaterial
var suelta := 0.0:             ## 0 entera, 1 deshecha en bloques
	set(v):
		suelta = v
		q.set_shader_parameter("suelta", v)
		visible = v < 0.999
var parpado := 0.0:            ## 0 ojos cerrados, 1 abiertos
	set(v):
		parpado = v
		q.set_shader_parameter("parpado", v)
var boca := 0.0:
	set(v):
		boca = v
		q.set_shader_parameter("boca", v)
var calor := 0.4:
	set(v):
		calor = v
		q.set_shader_parameter("calor", v)
var destello := 0.0:
	set(v):
		destello = v
		q.set_shader_parameter("destello", v)
static var _malla: ArrayMesh


static func crea(talla := 1.0) -> IdoloMascara:
	var m := IdoloMascara.new()
	m.mesh = malla()
	m.q = IdoloMano.pintura(0.0070)
	m.material_override = m.q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	m.extra_cull_margin = 3.0
	m.scale = Vector3.ONE * talla
	return m


static func malla() -> ArrayMesh:
	if _malla == null:
		_malla = _forma().malla()
	return _malla


static func _forma() -> IdoloTalla:
	var t := IdoloTalla.new(1.0, 23)
	# cabeza
	t.bloque([IdoloTalla.aro(1.06, 0.56, -1.52, 0.16), IdoloTalla.aro(1.66, 0.84, -1.16, 0.26), IdoloTalla.aro(2.08, 1.04, -0.50, 0.34), IdoloTalla.aro(2.24, 1.10, 0.30, 0.36), IdoloTalla.aro(2.16, 1.06, 0.92, 0.34), IdoloTalla.aro(1.90, 0.92, 1.24, 0.30)])
	# corona: diadema de oro y columnas de basalto, como los tubos de un organo
	t.bloque([IdoloTalla.aro(2.02, 1.02, 1.08, 0.32), IdoloTalla.aro(2.20, 1.18, 1.14, 0.36), IdoloTalla.aro(2.20, 1.18, 1.32, 0.36), IdoloTalla.aro(2.04, 1.04, 1.38, 0.32)], IdoloTalla.ORO, true, 0.0, 2)
	for i in 7:
		var u := (i - 3) / 3.0
		var alto: float = [0.42, 0.72, 0.62, 1.06, 0.70, 0.56, 0.46][i]
		var r: float = [0.17, 0.19, 0.20, 0.24, 0.20, 0.19, 0.17][i]
		var x := u * 0.90
		t.donde = Transform3D(Basis(Vector3.BACK, -u * 0.30), Vector3(x, 1.30, 0.0))
		t.bloque([IdoloTalla.seis(r, 0.0, 0.0, 0.0, 0.3), IdoloTalla.seis(r, alto - 0.10, 0.0, 0.0, 0.3), IdoloTalla.seis(r * 0.72, alto, 0.0, 0.0, 0.3)], IdoloTalla.PIEDRA, true, 0.0, 2)
		t.bloque([IdoloTalla.seis(r * 0.50, alto, 0.0, 0.0, 0.3), IdoloTalla.seis(r * 0.42, alto + 0.035, 0.0, 0.0, 0.3)], IdoloTalla.LAVA, false, 0.0, 2)
	# orejas: losas colgantes con su aro de oro
	for s: float in [-1.0, 1.0]:
		t.donde = Transform3D(Basis(Vector3.BACK, s * 0.10), Vector3(s * 1.26, 0.42, 0.0))
		t.bloque([IdoloTalla.aro(0.26, 0.40, -1.22, 0.08), IdoloTalla.aro(0.34, 0.56, -1.10, 0.10), IdoloTalla.aro(0.30, 0.62, 0.22, 0.10), IdoloTalla.aro(0.20, 0.44, 0.34, 0.08)])
		t.bloque([IdoloTalla.aro(0.42, 0.66, -0.94, 0.10), IdoloTalla.aro(0.42, 0.66, -0.76, 0.10)], IdoloTalla.ORO)
	for v in 2:
		_cara(t, Transform3D(Basis(Vector3.UP, PI * v), Vector3.ZERO))
	return t


static func _espejo(p: PackedVector2Array, s: float) -> PackedVector2Array:
	var r := PackedVector2Array()
	for q_ in p:
		r.append(Vector2(q_.x * s, q_.y))
	return r


static func _cara(t: IdoloTalla, donde: Transform3D) -> void:
	t.donde = donde
	t.hueso()
	# frente: el mismo rombo que llevan las manos en el dorso
	t.losa(PackedVector2Array([Vector2(0.0, 0.60), Vector2(0.24, 0.86), Vector2(0.0, 1.16), Vector2(-0.24, 0.86)]), 0.46, 0.66, 0.80, IdoloTalla.ORO)
	t.losa(PackedVector2Array([Vector2(0.0, 0.71), Vector2(0.135, 0.86), Vector2(0.0, 1.03), Vector2(-0.135, 0.86)]), 0.64, 0.69, 0.75, IdoloTalla.LAVA, false, 0.0)
	# nariz en cuna
	t.bloque([IdoloTalla.aro(0.26, 0.30, 0.52, 0.06, 0.0, 0.62), IdoloTalla.aro(0.36, 0.46, -0.16, 0.10, 0.0, 0.72), IdoloTalla.aro(0.52, 0.52, -0.34, 0.13, 0.0, 0.72), IdoloTalla.aro(0.36, 0.30, -0.46, 0.09, 0.0, 0.64)])
	# boca de sillar: dos labios macizos con la lava entre medias. Nada de dientes, que harian de ella una calavera
	t.losa(PackedVector2Array([Vector2(-0.78, -0.56), Vector2(0.78, -0.56), Vector2(0.70, -1.16), Vector2(-0.70, -1.16)]), 0.30, 0.52, 0.97, IdoloTalla.HONDO, true, 0.0)
	t.losa(PackedVector2Array([Vector2(-0.68, -0.64), Vector2(0.68, -0.64), Vector2(0.60, -1.12), Vector2(-0.60, -1.12)]), 0.50, 0.54, 0.97, IdoloTalla.LAVA, false, 0.0)
	t.losa(PackedVector2Array([Vector2(-0.62, -0.54), Vector2(0.62, -0.54), Vector2(0.86, -0.90), Vector2(0.42, -0.80), Vector2(-0.42, -0.80), Vector2(-0.86, -0.90)]), 0.40, 0.76, 0.88)
	t.hueso(6, 0, Vector4(0.0, -0.36, 0.06, 0.0))
	t.losa(PackedVector2Array([Vector2(-0.80, -0.96), Vector2(-0.42, -0.86), Vector2(0.42, -0.86), Vector2(0.80, -0.96), Vector2(0.70, -1.50), Vector2(0.40, -1.72), Vector2(-0.40, -1.72), Vector2(-0.70, -1.50)]), 0.12, 0.74, 0.86)
	t.losa(PackedVector2Array([Vector2(-0.30, -1.08), Vector2(0.30, -1.08), Vector2(0.20, -1.58), Vector2(0.0, -1.68), Vector2(-0.20, -1.58)]), 0.72, 0.82, 0.82, IdoloTalla.ORO, true, 0.0)
	t.losa(PackedVector2Array([Vector2(-0.12, -1.18), Vector2(0.12, -1.18), Vector2(0.0, -1.50)]), 0.81, 0.85, 0.80, IdoloTalla.LAVA, false, 0.0)
	for s: float in [-1.0, 1.0]:
		t.hueso()
		# cuenca y ojo
		t.losa(_espejo(PackedVector2Array([Vector2(0.20, 0.10), Vector2(0.34, 0.34), Vector2(1.04, 0.52), Vector2(1.06, 0.06), Vector2(0.80, -0.14), Vector2(0.34, -0.10)]), s), 0.42, 0.555, 0.98, IdoloTalla.HONDO, false, 0.0)
		t.losa(_espejo(PackedVector2Array([Vector2(0.28, 0.12), Vector2(0.94, 0.40), Vector2(0.96, 0.14), Vector2(0.76, -0.04), Vector2(0.40, -0.02)]), s), 0.55, 0.59, 0.92, IdoloTalla.LAVA, false, 0.0)
		# parpados: se apartan hacia la ceja y hacia el pomulo
		t.hueso(5, 0, Vector4(0.0, 0.27, -0.10, 0.0))
		t.losa(_espejo(PackedVector2Array([Vector2(0.20, 0.16), Vector2(0.30, 0.40), Vector2(1.04, 0.56), Vector2(1.06, 0.22)]), s), 0.52, 0.68, 0.90)
		t.hueso(5, 0, Vector4(0.0, -0.24, -0.10, 0.0))
		t.losa(_espejo(PackedVector2Array([Vector2(0.20, 0.13), Vector2(1.06, 0.19), Vector2(1.02, -0.06), Vector2(0.78, -0.18), Vector2(0.34, -0.14)]), s), 0.52, 0.66, 0.90)
		t.hueso()
		# ceja pesada, en uve, con filo de oro
		t.losa(_espejo(PackedVector2Array([Vector2(0.03, 0.26), Vector2(0.20, 0.22), Vector2(1.20, 0.48), Vector2(1.26, 0.84), Vector2(0.60, 0.80), Vector2(0.03, 0.56)]), s), 0.44, 0.88, 0.86)
		t.losa(_espejo(PackedVector2Array([Vector2(0.24, 0.40), Vector2(1.08, 0.60), Vector2(1.10, 0.70), Vector2(0.60, 0.68), Vector2(0.24, 0.52)]), s), 0.86, 0.94, 0.88, IdoloTalla.ORO, true, 0.0)
		# pomulo tallado, con la lagrima de lava
		t.losa(_espejo(PackedVector2Array([Vector2(0.30, -0.12), Vector2(0.80, -0.16), Vector2(1.16, 0.10), Vector2(1.12, -0.46), Vector2(0.80, -0.96), Vector2(0.52, -0.56)]), s), 0.36, 0.76, 0.84)
		t.veta(PackedVector3Array([Vector3(0.78 * s, -0.20, 0.755), Vector3(0.84 * s, -0.36, 0.755), Vector3(0.76 * s, -0.52, 0.755), Vector3(0.79 * s, -0.72, 0.755)]), 0.085, Vector3.BACK)
	t.hueso()
