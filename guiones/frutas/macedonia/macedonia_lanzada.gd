class_name MacedoniaLanzada
extends MoldeParabola
## Una fruta por el aire, y lo que hace cada una al llegar: la sandia salpica, el platano deja la cascara, el coco bota en la cabeza, el racimo se abre en
## cinco uvas y la pina se clava y revienta.

const SALPICA := 1.6           ## metros de la sandia
const ABRE := 0.42             ## parte del vuelo en que se abre el racimo
const COCO_ATURDE := 0.7       ## a un muneco cualquier golpe ya lo para 0,55 s
const DANOS := [4.0, 2.0, 5.0, 1.0, 1.0]
const JUGO := [MacedoniaPiezas.PULPA, MacedoniaPiezas.AMARILLO, MacedoniaPiezas.CREMA, MacedoniaPiezas.UVA, MacedoniaPiezas.DORADO]

var cual := 0
var tarda := 0.6               ## segundos que iba a tardar
var suelta := false            ## una uva ya separada del racimo


static func lanza(j: Jugador, cual_: int, de: Vector3, a: Vector3) -> MacedoniaLanzada:
	var x := MacedoniaLanzada.new()
	x.cual = cual_
	x.radio = MacedoniaPiezas.RADIO[cual_]
	x.dano = DANOS[cual_]
	x.empuje = [4.0, 1.5, 3.2, 1.0, 1.0][cual_]
	x.tarda = clampf(de.distance_to(a) / 12.5, 0.26, 0.85)
	x.tumba = [Vector3(5, 1, 0), Vector3(1, 0, 15), Vector3(9, 2, 0), Vector3(3, 5, 0), Vector3(12, 0, 0)][cual_]
	x.sale(j, "frutazo", de, tiro(de, a, x.tarda, x.gravedad))
	return x


func _forma() -> void:
	pieza = ComunMalla.pieza(MacedoniaPiezas.uva() if suelta else MacedoniaPiezas.fruta(cual), 0.0052)
	add_child(pieza)


func _vuela(_dt: float) -> void:
	if cual == MacedoniaPiezas.UVAS and not suelta and t > tarda * ABRE:
		_abre()


## El racimo se deshace en el aire: cinco uvas que siguen cada una por su lado
func _abre() -> void:
	for i in 5:
		var u := MacedoniaLanzada.new()
		u.cual = MacedoniaPiezas.UVAS
		u.suelta = true
		u.radio = 0.16
		u.dano = 1.0
		u.empuje = 0.8
		var lado := v.cross(Vector3.UP).normalized()
		var a := TAU * i / 5.0
		u.sale(quien, "frutazo", global_position, v + (lado * cos(a) + Vector3.UP * sin(a)) * (0.85 if i > 0 else 0.0))
	Efectos.chispas(get_parent(), global_position, v.normalized() + Vector3.UP, MacedoniaPiezas.HOJA, 5)
	parado = true
	ficha.vivo = false
	queue_free()


func _da(e: Luchador) -> void:
	match cual:
		MacedoniaPiezas.SANDIA:
			_salpica(e)
		MacedoniaPiezas.PLATANO:
			MacedoniaCascara.deja(quien, "frutazo", global_position, Comun.llano(e.global_position) - Comun.llano(v).normalized() * 0.75)
		MacedoniaPiezas.COCO:
			e.aturde(COCO_ATURDE)
			# sale rebotado de la cabeza hacia arriba
			ComunTrozos.lanza(get_parent(), "gota", [[e.global_position + Vector3.UP * e.alto, Comun.llano(-v).normalized() * 1.6 + Vector3.UP * 6.0, 0.52, MacedoniaPiezas.PARDO]], 1.3)
		MacedoniaPiezas.PINA:
			MacedoniaClavada.clava(quien, e, global_position)


func _cae(donde: Vector3) -> void:
	match cual:
		MacedoniaPiezas.SANDIA:
			_salpica(null)
		MacedoniaPiezas.PLATANO:
			MacedoniaCascara.deja(quien, "frutazo", global_position, donde)
		MacedoniaPiezas.PINA:
			MacedoniaClavada.clava(quien, null, donde)


func _salpica(ya: Luchador) -> void:
	for e in Comun.rivales(quien):
		var d := Comun.llano(e.global_position - global_position)
		if e == ya or d.length() > SALPICA + e.radio or e.global_position.y > 1.6 or Barrera.tapado(quien, global_position + Vector3.UP * 0.4, e.pecho()):
			continue
		Comun.hiere(quien, "frutazo", e, DANOS[MacedoniaPiezas.SANDIA], d, 3.0)
	Efectos.aro(get_parent(), Comun.llano(global_position) + Vector3.UP * 0.02, SALPICA, MacedoniaPiezas.PULPA, 0.4, 0.26)
	Comun.sacude(quien, global_position, 0.035, 0.22)


func _rompe() -> void:
	var p := global_position
	var m := get_parent()
	if m != null and is_inside_tree():
		match cual:
			MacedoniaPiezas.SANDIA:
				ComunTrozos.revienta(m, p, "cascara", [MacedoniaPiezas.VERDE, MacedoniaPiezas.PULPA, MacedoniaPiezas.PULPA, MacedoniaPiezas.VERDE_CLARO], 14, 0.26, 5.2)
				Efectos.humo(m, p, MacedoniaPiezas.PULPA, 7, 0.24, 3.6, 0.5, 0.3)
			MacedoniaPiezas.COCO:
				Efectos.chispas(m, p, Vector3.UP, MacedoniaPiezas.CREMA, 7)
				if v.y < 0.0 and p.y < 0.5:
					ComunTrozos.lanza(m, "gota", [[p + Vector3.UP * 0.1, Comun.llano(v) * 0.4 + Vector3.UP * 3.2, 0.52, MacedoniaPiezas.PARDO]], 1.2)
			MacedoniaPiezas.PINA, MacedoniaPiezas.PLATANO:
				Efectos.chispas(m, p, Vector3.UP, JUGO[cual], 6)
			_:
				ComunTrozos.revienta(m, p, "gota", [MacedoniaPiezas.UVA, MacedoniaPiezas.UVA.lightened(0.25)], 4 if suelta else 10, 0.11, 3.0, Vector3.ZERO, 0.1)
	queue_free()
