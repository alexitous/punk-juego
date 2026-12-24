class_name Bala
extends Proyectil
## Bala de fusil: recta y rapida. La paran las paredes, las barreras y cualquier ataque con algo de poder.

const RAPIDEZ := 32.0
const GRUESA := 0.07
const ALCANCE := 28.0
const LARGO := 0.80            ## lo que mide el trazo

static var _traza: ArrayMesh
static var _tinte: ShaderMaterial

var _lleva := 0.0


static func malla() -> ArrayMesh:
	if _traza == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 6:
			var a := Vector3(cos(TAU * k / 6.0), sin(TAU * k / 6.0), 0.0)
			var b := Vector3(cos(TAU * (k + 1) / 6.0), sin(TAU * (k + 1) / 6.0), 0.0)
			for t: Array in [[Vector3(0, 0, 0.10), Vector3.BACK, b, a], [Vector3(0, 0, -LARGO), Vector3.FORWARD, a, b]]:
				for q: Array in [[t[0], t[1]], [(t[2] as Vector3) * 0.030, t[2]], [(t[3] as Vector3) * 0.030, t[3]]]:
					st.set_normal(q[1])
					st.set_uv(Vector2.ZERO)
					st.add_vertex(q[0])
		_traza = st.commit()
		_tinte = Aspecto.liso(Color(1.0, 0.76, 0.24), 0.010)
	return _traza


## desde: el pecho de quien dispara, para que nadie quede a salvo por estar mas cerca que la boca del fusil
static func dispara(quien: Luchador, desde: Vector3, boca: Vector3, hacia: Vector3, dano_: float) -> Bala:
	var b := Bala.new()
	b.de = quien
	b.dano = dano_
	b.velocidad = (hacia - boca).normalized() * RAPIDEZ
	b.position = boca
	quien.get_parent().add_child(b)
	b.reset_physics_interpolation()
	b._vuela(desde, boca)
	return b


func _ready() -> void:
	var m := MeshInstance3D.new()
	m.mesh = malla()
	m.material_override = _tinte
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	_endereza()


func _endereza() -> void:
	if velocidad.length_squared() > 0.01:
		var d := velocidad.normalized()
		basis = Basis.looking_at(-d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT)


func rompe() -> void:
	Efectos.chispas(get_parent(), global_position, Vector3.UP, Armeria.COLORES["laton"], 6)
	queue_free()


func devuelve(nuevo: Luchador, hacia: Vector3) -> void:
	super(nuevo, hacia)
	_lleva = 0.0
	_endereza()


func _hace_ficha() -> Choque.Ataque:
	return Choque.suelto(de, "bala", Choque.SUELTO, _anula)


func _physics_process(dt: float) -> void:
	if not is_instance_valid(de):
		queue_free()
		return
	dt *= tempo
	var a := global_position
	var b := a + velocidad * dt
	_lleva += a.distance_to(b)
	if _vuela(a, b):
		global_position = b
		if _lleva > ALCANCE:
			queue_free()


## Mira que hay de `a` a `b`: paredes, barreras, luchadores y el suelo. false: se ha quedado ahi
func _vuela(a: Vector3, b: Vector3) -> bool:
	if ficha == null:
		ficha = _hace_ficha()
	var u := 1.0
	var quien: Luchador = null
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == de or e.bando == de.bando or not e.en_pie():
			continue
		var k := _toca(a, b - a, e)
		if k < u:
			u = k
			quien = e
	if b.y < 0.0 and a.y > 0.0 and a.y / (a.y - b.y) < u:
		u = a.y / (a.y - b.y)
		quien = null
	var fin := a.lerp(b, u)
	if Barrera.detiene(get_tree(), a, fin, GRUESA, de, 1.0, ficha) != null:
		_muere(fin, a - b)
		return false
	ficha.tramo(a, fin, GRUESA)
	if quien != null:
		if not ficha.ahora():      # otro ataque se la ha llevado: `_anula` ya la ha deshecho
			return false
		ficha.vivo = false
		quien.recibe(dano, velocidad, 3.0)
		_muere(fin, a - b)
		return false
	if u < 1.0:
		_muere(fin, Vector3.UP)
		return false
	return true


func _muere(donde: Vector3, hacia: Vector3) -> void:
	Efectos.chispas(get_parent(), donde, hacia.normalized(), Color(1.0, 0.72, 0.30), 8)
	set_physics_process(false)
	queue_free()


## Parte del camino en que entra en el cilindro de un luchador; 2 si no lo toca
static func _toca(a: Vector3, ab: Vector3, e: Luchador) -> float:
	var r := e.radio + GRUESA
	var o := Vector2(a.x - e.global_position.x, a.z - e.global_position.z)
	var d := Vector2(ab.x, ab.z)
	var largo := d.length_squared()
	var c := o.length_squared() - r * r
	var u := 0.0
	if c > 0.0:
		var m := o.dot(d)
		var det := m * m - largo * c
		if largo < 1e-9 or det < 0.0:
			return 2.0
		u = (-m - sqrt(det)) / largo
	var y := a.y + ab.y * u - e.global_position.y
	return u if u >= 0.0 and u <= 1.0 and y > 0.0 and y < e.alto else 2.0


static func muestra(padre: Node3D) -> void:
	var m := MeshInstance3D.new()
	m.mesh = malla()
	m.material_override = _tinte
	padre.add_child(m)
