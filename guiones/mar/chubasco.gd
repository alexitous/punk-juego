class_name Chubasco
extends MeshInstance3D
## Un chubasco corto: se nubla, caen goterones, escampa y queda un rato el arco iris. Aqui van el reloj y las gotas, una malla que no para de bajar alrededor de la camara;
## el cielo y el agua los oscurece Mar._pon_el_aire con lo que digan `gris` y `arco`.

const DURA := 54.0             ## segundos desde que empieza a nublarse hasta que ha escampado
const ENTRA := 9.0             ## de ellos, los que tarda en cerrarse, y en abrirse
const ARCO := 26.0             ## lo que queda despues el arco iris
const PRIMERO := Vector2(45.0, 420.0)      ## a los cuantos segundos de zarpar puede caer el primero...
const OTRO := Vector2(240.0, 520.0)        ## ...y los demas, desde que acabo el anterior
const CAE := 22.0              ## metros por segundo
const ALTO := 15.0             ## lo que mide el dibujo de las gotas, que se repite
const LEJOS := 15.0            ## lo que se alejan de la camara
const ABRE := 0.95             ## y lo que se abren a cada lado de donde mira, en radianes: detras no hacen falta
const GOTAS := 190

var gris := 0.0                ## lo nublado que esta, de 0 a 1
var arco := 0.0                ## lo que se ve el arco iris
var _t := INF                  ## segundos que lleva; INF, no hay
var _falta := randf_range(PRIMERO.x, PRIMERO.y)
var _reloj := 0.0


func _init(mat: Material) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = _gotas(mat)
	custom_aabb = AABB(Vector3.ONE * -40.0, Vector3.ONE * 80.0)
	visible = false


func empieza() -> void:
	_t = 0.0


## Se esta nublando, llueve o escampa
func cae() -> bool:
	return _t < DURA


## Cada cuadro. ojo: la camara. deja: si ahora puede empezar uno. va: a donde va el barco, que la lluvia viene de cara
func sigue(ojo: Transform3D, va: Vector2, dt: float, deja: bool) -> void:
	_reloj += dt
	if _t == INF:
		_falta -= dt
		if _falta > 0.0 or not deja:
			return
		empieza()
	_t += dt
	gris = smoothstep(0.0, ENTRA, _t) * (1.0 - smoothstep(DURA - ENTRA, DURA, _t))
	arco = smoothstep(DURA - 7.0, DURA + 1.0, _t) * (1.0 - smoothstep(DURA + ARCO - 7.0, DURA + ARCO, _t))
	if _t > DURA + ARCO:
		_t = INF
		_falta = randf_range(OTRO.x, OTRO.y)
		gris = 0.0
		arco = 0.0
	visible = gris > 0.45
	if visible:
		var y := Vector3(va.x * 0.55 + 1.6, CAE, va.y * 0.55 + 0.7).normalized()
		var z := Vector3(ojo.basis.z.x, 0.0, ojo.basis.z.z)
		z = (z - y * z.dot(y)).normalized()
		basis = Basis(y.cross(z), y, z)
		position = ojo.origin + y * (ALTO * 0.5 - fmod(_reloj * CAE, ALTO))


## Dos veces el mismo dibujo, uno encima de otro: al bajar uno entero se vuelve arriba y no se nota
static func _gotas(mat: Material) -> ArrayMesh:
	var t := TallerMar.new()
	var r := RandomNumberGenerator.new()
	r.seed = 6
	for i in GOTAS:
		var lejos := lerpf(2.8, LEJOS, sqrt(r.randf()))
		var p := Vector2.from_angle(-PI * 0.5 + r.randf_range(-ABRE, ABRE)) * lejos
		var y := r.randf() * ALTO
		var largo := r.randf_range(0.5, 1.1)
		for k in 2:
			var a := Vector3(p.x, y + (k - 1) * ALTO, p.y)
			t.palo(a, a + Vector3.UP * largo, 0.006 + 0.0009 * lejos, Color(0.92, 0.98, 1.0))
	return t.malla(mat)
