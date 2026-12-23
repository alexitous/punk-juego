class_name ZarzaBrote
extends Node3D
## Planta suelta que se ocupa de si misma: brota, aguanta, se marchita, se hunde y se borra.

var nace := 0.14
var dura := 0.4
var muere := 0.5
var hunde := 0.8                 ## metros que baja al marcharse
var planta: ZarzaPlanta

var _t := 0.0


## Se crea, se le da `position` y se cuelga del mundo
static func crea(malla: Mesh, nace_: float, dura_: float, muere_: float, hunde_ := 0.8) -> ZarzaBrote:
	var b := ZarzaBrote.new()
	b.nace = nace_
	b.dura = dura_
	b.muere = muere_
	b.hunde = hunde_
	b.planta = ZarzaPlanta.crea(malla, 0.0)
	b.add_child(b.planta)
	return b


func _process(dt: float) -> void:
	_t += dt
	var u := clampf((_t - nace - dura) / muere, 0.0, 1.0)
	planta.crece = clampf(_t / nace, 0.0, 1.0)
	planta.seca = smoothstep(0.0, 0.55, u)
	planta.position.y = -hunde * smoothstep(0.35, 1.0, u)
	if u >= 1.0:
		queue_free()
