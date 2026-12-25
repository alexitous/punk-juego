extends Node3D
## Lo que se mueve en Cascabel: la noria, que no para. La rueda gira y las doce cabinas cuelgan derechas, meciendose un poco. No choca: los pies, el anden y la taquilla
## son de la isla.
## Es un solo dibujo: una malla (noria.glb) con un hueso para la rueda y uno por cabina. La hace islas/cascabel/noria.py del generador con los mismos vertices que los de
## la isla, y se pinta con el mismo sombreador. Por eso son huesos y no un MultiMesh: pediria otra version del programa, y en la web compilarla al llegar se nota.

const EJE := Vector3(-25.0, 15.2, -29.0)      ## NORIA en plano.py y ALTO_EJE en cascabel.py
const CARA := 0.40                            ## hacia donde da, en radianes como Jugador.rumbo: GIRO_NORIA
const CUELGAN := 11.5                         ## metros del eje a donde cuelga cada cabina: RC en noria.py
const CABINAS := 12
const VUELTA := 52.0                          ## segundos en dar una vuelta
const MECE := 0.05                            ## radianes que se mecen las cabinas

var giro := 0.0
var _reloj := 0.0
var _huesos: Skeleton3D
var _rueda := -1
var _cabinas := PackedInt32Array()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	position = EJE
	rotation.y = CARA
	var noria: Node = load("res://islas/cascabel/noria.glb").instantiate()
	add_child(noria)
	var malla: MeshInstance3D = noria.find_children("*", "MeshInstance3D", true, false)[0]
	malla.material_override = _pintura()
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	malla.custom_aabb = AABB(Vector3(-13.0, -14.6, -1.8), Vector3(26.0, 26.6, 3.6))      # gire como gire, no sale de aqui
	_huesos = noria.find_children("*", "Skeleton3D", true, false)[0]
	_rueda = _huesos.find_bone("rueda")
	for i in CABINAS:
		_cabinas.append(_huesos.find_bone("cabina%d" % i))
	_coloca()


## La de la isla. En UV2 no va un mapa, sino cuanto sol y cuanto cielo le toca a cada vertice: una rampa
func _pintura() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://sombreadores/villa.gdshader")
	mat.set_shader_parameter("capas", load(IslaDatos.COMUN + "capas.png"))
	if Escenario.actual:
		Escenario.actual._de_isla(mat)
	var im := Image.create(36, 36, false, Image.FORMAT_RG8)
	for y in 36:
		for x in 36:
			im.set_pixel(x, y, Color(x / 35.0, y / 35.0, 0.0))
	mat.set_shader_parameter("luz", ImageTexture.create_from_image(im))
	return mat


func _process(dt: float) -> void:
	_reloj += dt
	giro = fmod(giro + TAU * dt / VUELTA, TAU)
	_coloca()


func _coloca() -> void:
	_huesos.set_bone_pose_rotation(_rueda, Quaternion(Vector3.BACK, giro))
	for i in CABINAS:
		var a := giro + TAU * i / CABINAS
		_huesos.set_bone_pose_position(_cabinas[i], Vector3(cos(a), sin(a), 0.0) * CUELGAN)
		_huesos.set_bone_pose_rotation(_cabinas[i], Quaternion(Vector3.BACK, MECE * sin(_reloj * 1.3 + i * 1.7)))
