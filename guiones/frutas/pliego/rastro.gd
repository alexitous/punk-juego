class_name PliegoRastro
extends Node3D
## Linea de puntos que deja en el aire lo que vuela: rayas de tinta que al rato encogen. La llevan los aviones y el tigre cuando se le escapa el aire.

const RAYAS := 90
const CADA := 0.36             ## metros entre raya y raya
const SECA := 0.75             ## segundos que dura cada una

static var _tinta: ShaderMaterial

var gruesa := 1.0
var _puestas: Array[Array] = []    ## [sitio, edad]
var _copias: MultiMeshInstance3D


func _init() -> void:
	if _tinta == null:
		_tinta = PliegoPapel.pintura()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true   # las rayas se quedan donde se ponen, vaya donde vaya quien las deja
	_copias = PliegoPapel.copias(PliegoFiguras.raya(), RAYAS, _tinta)
	add_child(_copias)


## Una raya mas, tendida hacia ese lado
func raya(donde: Vector3, hacia: Vector3) -> void:
	if _puestas.size() >= RAYAS or hacia.length() < 0.01:
		return
	var d := hacia.normalized()
	_puestas.append([Transform3D(Basis.looking_at(-d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).scaled_local(Vector3(0.052, 0.052, 0.22) * gruesa), donde), 0.0])


func vacio() -> bool:
	return _puestas.is_empty()


## Copia quieta para compilar el sombreador
func muestra() -> void:
	top_level = false
	set_process(false)
	_copias.multimesh.visible_instance_count = 1
	_copias.multimesh.set_instance_transform(0, Transform3D())
	_copias.multimesh.set_instance_color(0, Color.WHITE)
	_copias.multimesh.set_instance_custom_data(0, Color(0, 0, 0, 0))


func _process(dt: float) -> void:
	for i in range(_puestas.size() - 1, -1, -1):
		_puestas[i][1] += dt
		if _puestas[i][1] > SECA:
			_puestas.remove_at(i)
	var mm := _copias.multimesh
	mm.visible_instance_count = _puestas.size()
	for i in _puestas.size():
		var q: Transform3D = _puestas[i][0]
		var k := 1.0 - smoothstep(0.55, 1.0, _puestas[i][1] / SECA)
		mm.set_instance_transform(i, Transform3D(q.basis.scaled_local(Vector3.ONE * maxf(k, 0.001)), q.origin))
		mm.set_instance_color(i, PliegoPapel.NOCHE)
		mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
