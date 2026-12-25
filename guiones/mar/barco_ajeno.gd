class_name BarcoAjeno
extends Node3D
## Un barco de los que salen al paso: su figura (mar/<cual>.glb, que escribe mar/haz_patrullera.py) y como se mueve de aspecto. A donde va lo decide Encuentro.
## Proa hacia -Z y origen en la linea de flotacion, como Barco. Dos dibujos: el casco y las velas, que son las de navegar o las caidas.

const ESLORA := 30.0           ## entre los dos puntos en que se apoya en el agua
const MEDIO := 19.6            ## del centro a cada punta, sin contar el baupres...
const ANCHO := 5.6             ## ...y del centro a cada banda: con esto se mide lo cerca que esta su costado

var _piezas := {}
var _escora := 0.0
var _cabeceo := 0.0
var _reloj := randf() * 9.0


func _init(cual: String, mat: ShaderMaterial) -> void:
	var f: Node3D = (load("res://mar/%s.glb" % cual) as PackedScene).instantiate()
	for q: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
		q.material_override = mat
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_piezas[String(q.name)] = q
	add_child(f)
	arria(false)


## Con las velas dadas o, ya vencido, caidas
func arria(si: bool) -> void:
	(_piezas["velas"] as Node3D).visible = not si
	(_piezas["caidas"] as Node3D).visible = si


## A cuantos metros queda ese punto de su costado. p y donde: x, z
static func al_casco(p: Vector2, donde: Vector2, rumbo: float) -> float:
	var va := Vector2(sin(rumbo), cos(rumbo)) * (MEDIO - ANCHO * 0.5)
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, donde - va, donde + va)) - ANCHO


## Lo pone en el agua: pesa mucho mas que el bote de quien juega, y se nota. giro: radianes por segundo; corre: de 0 a 1
func flota(p: Vector2, rumbo: float, giro: float, corre: float, agua: AguaMar, dt: float) -> void:
	_reloj += dt
	var va := Vector2(sin(rumbo), cos(rumbo))
	var h := func(q: Vector2) -> float: return AguaMar.altura(q, agua.t, agua.zona)
	var proa: float = h.call(p + va * ESLORA * 0.5)
	var popa: float = h.call(p - va * ESLORA * 0.5)
	var medio: float = h.call(p)
	var ajusta := 1.0 - exp(-2.2 * dt) if dt > 0.0 else 1.0
	_escora = lerpf(_escora, clampf(giro * (0.12 + 0.30 * corre), -0.13, 0.13) + 0.022 * sin(_reloj * 0.83), ajusta)
	_cabeceo = lerpf(_cabeceo, atan2(proa - popa, ESLORA) * 1.4 + 0.018 * sin(_reloj * 1.27) * (0.4 + corre), ajusta)
	position = Vector3(p.x, (proa + popa + medio) / 3.0, p.y)
	basis = Basis(Vector3.UP, rumbo + PI) * Basis(Vector3.RIGHT, _cabeceo) * Basis(Vector3.BACK, _escora)
