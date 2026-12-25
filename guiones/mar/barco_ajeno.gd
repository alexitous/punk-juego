class_name BarcoAjeno
extends Node3D
## Uno de los barcos que andan por el mar (Trafico): su figura (mar/<cual>.glb, que escribe mar/haz_barcos.py), por donde va y como se mueve de aspecto. Lo que hace lo decide Trafico.
## Proa hacia -Z y origen en la linea de flotacion, como Barco. Dos dibujos: el casco y las velas, que son las de navegar o, vencido, las caidas. Y entonces, un tercero: el bote en que se van los suyos.

enum Fase { VA, CHOCA, SE_HUNDE }

const ESLORA := 30.0           ## entre los dos puntos en que se apoya en el agua
const MEDIO := 19.6            ## del centro a cada punta, sin contar el baupres...
const ANCHO := 5.6             ## ...y del centro a cada banda: con esto se mide lo cerca que esta su costado
const HONDO := 27.0            ## metros que baja al hundirse: hasta el tope de los palos...
const CLAVA := 0.30            ## ...y lo que mete la proa, en radianes
const REMAN := 1.7             ## metros por segundo a los que se va su bote

var cual := ""                 ## Islas.CUBIERTAS
var fase := Fase.VA
var lleva := 0.0               ## segundos que lleva en ella
var sitio := Vector2.ZERO      ## en metros de la escena, como Mar.sitio
var rumbo := 0.0
var rapidez := 0.0
var giro := 0.0
var viene_de := Vector2.ZERO   ## las puntas de su tramo, en metros del mundo...
var va_a := Vector2.ZERO
var hacia := ""                ## ...y la isla que tiene delante: de ahi es su gente
var hueco := 0                 ## cual de los de su mar es
var bajas: Array[int] = []     ## de su tripulacion, el puesto de los que ya han caido: esos no vuelven
var semilla := randi()         ## y de aqui salen los que son
var visto := false             ## ya se ha dicho que anda por ahi
var hundido := 0.0             ## de 0 a 1

var _piezas := {}
var _escora := 0.0
var _bote := Vector2.ZERO      ## por donde va, en metros de la escena...
var _bote_va := Vector2.ZERO   ## ...y hacia donde
var _cabeceo := 0.0
var _reloj := randf() * 9.0


func _init(cual_es: String, mat: ShaderMaterial) -> void:
	cual = cual_es
	var f: Node3D = (load("res://mar/%s.glb" % cual) as PackedScene).instantiate()
	for q: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
		q.material_override = mat
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_piezas[String(q.name)] = q
	add_child(f)
	(_piezas["bote"] as Node3D).visible = false
	(_piezas["bote"] as Node3D).top_level = true
	pasa_a(Fase.VA)


## Con las velas dadas o, ya vencido, caidas
func pasa_a(f: Fase) -> void:
	fase = f
	lleva = 0.0
	(_piezas["velas"] as Node3D).visible = f != Fase.SE_HUNDE
	(_piezas["caidas"] as Node3D).visible = f == Fase.SE_HUNDE


## Los suyos se van remando hacia alla
func arria_el_bote(donde: Vector2, va: Vector2, agua: AguaMar) -> void:
	_bote = donde
	_bote_va = va
	(_piezas["bote"] as Node3D).visible = true
	_rema(agua, 0.0)
	(_piezas["bote"] as Node3D).reset_physics_interpolation()


func _rema(agua: AguaMar, dt: float) -> void:
	var tiron := sin(_reloj * 2.6)
	_bote += _bote_va * REMAN * (1.0 + 0.55 * tiron) * dt
	(_piezas["bote"] as Node3D).global_transform = Transform3D(Basis(Vector3.UP, atan2(_bote_va.x, _bote_va.y) + PI) * Basis(Vector3.RIGHT, 0.045 * tiron), Vector3(_bote.x, AguaMar.altura(_bote, agua.t, agua.zona) + 0.10, _bote.y))


## A cuantos metros anda ya su gente
func queda_su_gente(de: Vector2) -> float:
	return _bote.distance_to(de) if (_piezas["bote"] as Node3D).visible else INF


## El mar se ha corrido
func corre(d: Vector2) -> void:
	sitio -= d
	_bote -= d


## Por donde ha venido. a: la isla de la que venia, si se sabe
func da_la_vuelta(a := "") -> void:
	var p := viene_de
	viene_de = va_a
	va_a = p
	if a != "":
		hacia = a


func _punto_mas_cercano(p: Vector2) -> Vector2:
	var va := Vector2(sin(rumbo), cos(rumbo)) * (MEDIO - ANCHO * 0.5)
	return Geometry2D.get_closest_point_to_segment(p, sitio - va, sitio + va)


## A cuantos metros queda ese punto de su costado
func al_costado(p: Vector2) -> float:
	return p.distance_to(_punto_mas_cercano(p)) - ANCHO


## Y hacia donde hay que apartarlo
func hacia_fuera(p: Vector2) -> Vector2:
	var d := p - _punto_mas_cercano(p)
	return d.normalized() if d.length() > 0.01 else Vector2(cos(rumbo), -sin(rumbo))


## Lo pone en el agua: pesa mucho mas que el bote de quien juega, y se nota
func flota(agua: AguaMar, dt: float) -> void:
	_reloj += dt
	var corre := clampf(rapidez / Mar.TOPE, 0.0, 1.0)
	var va := Vector2(sin(rumbo), cos(rumbo))
	var h := func(q: Vector2) -> float: return AguaMar.altura(q, agua.t, agua.zona)
	var proa: float = h.call(sitio + va * ESLORA * 0.5)
	var popa: float = h.call(sitio - va * ESLORA * 0.5)
	var medio: float = h.call(sitio)
	var ajusta := 1.0 - exp(-2.2 * dt) if dt > 0.0 else 1.0
	_escora = lerpf(_escora, clampf(giro * (0.12 + 0.30 * corre), -0.13, 0.13) + 0.022 * sin(_reloj * 0.83), ajusta)
	_cabeceo = lerpf(_cabeceo, atan2(proa - popa, ESLORA) * 1.4 + 0.018 * sin(_reloj * 1.27) * (0.4 + corre), ajusta)
	position = Vector3(sitio.x, (proa + popa + medio) / 3.0 - HONDO * hundido * hundido, sitio.y)
	if (_piezas["bote"] as Node3D).visible:
		_rema(agua, dt)
	basis = Basis(Vector3.UP, rumbo + PI) * Basis(Vector3.RIGHT, _cabeceo - CLAVA * smoothstep(0.0, 0.5, hundido)) * Basis(Vector3.BACK, _escora + 0.16 * smoothstep(0.1, 0.8, hundido))
