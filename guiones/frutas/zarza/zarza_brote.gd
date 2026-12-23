class_name ZarzaBrote
extends Node3D
## Planta suelta que se ocupa de si misma: brota, aguanta, se marchita, se hunde y se borra.

var nace := 0.14
var dura := 0.4
var muere := 0.5
var hunde := 0.8                 ## metros que baja al marcharse
var hasta := 1.0                 ## cuanto llega a crecer (un reguero mas corto)
var planta: ZarzaPlanta
var suelo: ZarzaSuelo

var _t := 0.0


## Se crea, se le da `position` y se cuelga del mundo
static func crea(malla: Mesh, nace_: float, dura_: float, muere_: float, hunde_ := 0.8, sombra := false) -> ZarzaBrote:
	var b := ZarzaBrote.new()
	b.nace = nace_
	b.dura = dura_
	b.muere = muere_
	b.hunde = hunde_
	b.planta = ZarzaPlanta.crea(malla, 0.0, false, 0.0032, sombra)
	b.add_child(b.planta)
	return b


func con_suelo(s: ZarzaSuelo) -> ZarzaBrote:
	suelo = s
	suelo.abre = 0.0
	add_child(s)
	return self


## Empieza a marchitarse ya
func acaba() -> void:
	_t = maxf(_t, nace + dura)


func _process(dt: float) -> void:
	_t += dt
	planta.crece = hasta * clampf(_t / nace, 0.0, 1.0)
	var u := clampf((_t - nace - dura) / muere, 0.0, 1.0)
	planta.seca = smoothstep(0.0, 0.55, u)
	planta.position.y = -hunde * smoothstep(0.35, 1.0, u)
	if suelo:
		suelo.abre = smoothstep(0.0, 1.0, _t / nace)
		suelo.borra = smoothstep(0.5, 1.0, u)
	if u >= 1.0:
		queue_free()
