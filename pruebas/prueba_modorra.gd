extends "res://pruebas/prueba_sereno.gd"
## Lo de Modorra que no mira ninguna otra: que lo que hay en la plaza tape la luz del farol, que el sereno sepa volver andando a su pista desde cualquier calle, y que el
## pueblo despierte al tumbarlo, con su vivo.gd de verdad. PARTES=tapan,toldos,vuelve,despierta

const TAPAN := {"el quiosco": 46.0, "el muro": 134.0, "la fuente seca": 184.0, "los colchones": 232.0, "el almiar": 316.0}      ## grados: 0 al sur, 90 a levante, como en su plano
const ENTRE: Array[float] = [0.0, 90.0, 160.0, 208.0, 274.0]      ## y donde no hay nada
const D := preload("res://islas/modorra/vivo_datos.gd")


func _corre() -> void:
	OS.set_environment("ISLA", "modorra")
	await super()


func _partes() -> Array:
	return [["tapan", _tapan], ["toldos", _toldos], ["vuelve", _vuelve], ["despierta", _despierta]]


func _al(grados: float) -> Vector3:
	return Vector3(sin(deg_to_rad(grados)), 0.0, cos(deg_to_rad(grados)))


## La luz, desde el centro de la plaza y de lleno hacia ahi: a quien se pone detras no le da, ni aunque asome un poco a cada lado
func _tapan() -> void:
	await _otra_visita()
	_a(6.0)
	await _espera(5)
	el = duelo.dueno
	var c := duelo.global_position
	var f := Farol.enciende(el, 1, 0.0)
	var mal := []
	for que: String in TAPAN:
		var h := _al(TAPAN[que])
		var r := 7.0
		while r < Farol.LARGO and not (juego.escenario.libre(c + h * r, 0.42) and juego.escenario.tapa(c + Vector3.UP, c + h * r + Vector3.UP)):
			r += 0.05
		for lado: float in [-0.4, 0.0, 0.4]:
			el.global_position = c
			j.global_position = c + h * r + h.cross(Vector3.UP) * lado
			f.rotation.y = deg_to_rad(TAPAN[que])
			if r >= Farol.LARGO or f.alumbra(j):
				mal.append("%s, a %.1f m y %.1f a un lado" % [que, r, lado])
	_comprueba("detras de cada cosa de la plaza no da la luz del farol (%d sitios) %s" % [TAPAN.size(), mal], mal.is_empty())
	var a_oscuras := []
	for g in ENTRE:
		el.global_position = c
		j.global_position = c + _al(g) * 9.0
		f.rotation.y = deg_to_rad(g)
		if not f.alumbra(j):
			a_oscuras.append(g)
	_comprueba("y entre una y otra, si %s" % [a_oscuras], a_oscuras.is_empty())
	f.queue_free()


## De espaldas a una fachada la camara se mete en la casa y no dibuja hasta la pared: tampoco el toldo caido, que cuelga justo ahi (VUELOS, en datos.gd)
func _toldos() -> void:
	await _otra_visita()
	j.intocable = true
	var vivo: Node = juego.get_node("Vivo")
	var mal := []
	for i in D.TOLDOS.size():
		var t := D.TOLDOS[i]
		var lona: Transform3D = vivo._e.global_transform * vivo._e.get_bone_global_pose(vivo._h["t0"] + i)
		for lejos: float in [0.9, 1.5, 2.2]:
			for cab: float in [0.0, 0.12, 0.30]:
				j.global_position = juego.escenario.sitio_libre(Vector3(t[0], 0.0, t[2]) + Vector3(sin(t[3]), 0.0, cos(t[3])) * lejos, 0.45)
				j.velocity = Vector3.ZERO
				j.reset_physics_interpolation()
				juego.camara.guinada = t[3] + PI
				juego.camara.cabeceo = cab
				juego.camara.coloca()
				var m: Transform3D = juego.camara.lente.global_transform
				var suyo := (m.origin - (j.global_position + Vector3.UP * 1.2)).dot(m.basis.z)
				for k: Vector3 in [Vector3(-0.4, -0.05, 1.15), Vector3(0.4, -0.05, 1.15), Vector3(0.0, -0.29, 1.17), Vector3(0.0, -0.03, 0.6)]:
					var hondo := (m.origin - lona * k).dot(m.basis.z)
					if hondo > juego.camara.lente.near and hondo < suyo:
						mal.append("%d a %.1f m (%.1f): se dibuja a %.2f, y corta en %.2f" % [i, lejos, cab, hondo, juego.camara.lente.near])
						break
	j.intocable = false
	_comprueba("de espaldas a una fachada, ningun toldo caido tapa a quien juega (%d de 45) %s" % [mal.size(), mal.slice(0, 3)], mal.is_empty())


## Desde la calle de detras de las casas, por los 16 lados, con quien juega aun mas lejos
func _vuelve() -> void:
	await _otra_visita()
	_a(6.0)
	await _espera(5)
	var d := duelo.dueno
	j.intocable = true
	await _hasta(func() -> bool: return d.repertorio.en_marcha() == null, 900)
	var mal := []
	var peor := 0.0
	for k in 16:
		var a := k * TAU / 16.0
		d.cabeza._pausa = 60.0      # sin atacar
		_a(24.4, a)
		d.global_position = juego.escenario.sitio_libre(duelo.global_position + Vector3(sin(a), 0.0, cos(a)) * 22.6, 0.5)
		d.reset_physics_interpolation()
		var n := 0
		while n < 900 and _del_centro(d).length() > Dueno.VUELVE.y + 0.5:
			await get_tree().physics_frame
			n += 1
		peor = maxf(peor, n / 60.0)
		if n >= 900 or duelo.fase != Duelo.Fase.PELEA:
			mal.append("%d grados: a %.1f m" % [roundi(rad_to_deg(a)), _del_centro(d).length()])
	_comprueba("vuelve andando a su pista desde los 16 lados, en %.1f s como mucho %s" % [peor, mal], mal.is_empty())
	j.intocable = false


## Cuantas persianas estan echadas y cuantas palomas volando
func _como_esta(vivo: Node) -> Array:
	var echadas := 0
	for i in D.PERSIANAS.size():
		echadas += int(vivo._e.get_bone_pose_scale(vivo._h["p0"] + i).y > D.PERSIANAS[i][5] * 0.5)
	var vuelan := 0
	for i in D.PALOMAS.size():
		vuelan += int(vivo._e.get_bone_pose_position(vivo._h["v0"] + i * 3).y > 9.0)
	return [echadas, vuelan]


func _despierta() -> void:
	await _otra_visita()
	var vivo: Node = juego.get_node("Vivo")
	var todas := D.PERSIANAS.size()
	var nodos := vivo.find_children("*", "", true, false).size()
	var antes := _como_esta(vivo)
	_comprueba("dormida: las %d persianas echadas y las palomas posadas %s" % [todas, antes], not vivo.despierto() and antes == [todas, 0])
	_a(6.0)
	await _espera(5)
	duelo.dueno.recibe(9999.0, Vector3.FORWARD, 0.0)
	await _espera(170)
	var medio := _como_esta(vivo)
	_comprueba("al tumbarlo despierta, y una casa detras de otra: a los 3 s quedan %d echadas" % medio[0], vivo.despierto() and medio[0] > 3 and medio[0] < todas - 3)
	await _espera(720)
	var luego := _como_esta(vivo)
	_comprueba("y al rato, ninguna, y las %d palomas arriba %s, sin un nodo mas" % [D.PALOMAS.size(), luego], luego == [0, D.PALOMAS.size()] and vivo.find_children("*", "", true, false).size() == nodos)
	await juego.quita_isla()
	juego.pon_isla("modorra")
	duelo = juego.duelo
	await _espera(8)
	vivo = juego.get_node("Vivo")
	_comprueba("si se vuelve otro dia ya esta despierta, sin verla cambiar %s" % [_como_esta(vivo)], vivo.despierto() and _como_esta(vivo)[0] == 0)
	await _otra_visita()
	var dice := []
	duelo.dueno.canta.connect(func(que: String, _c: Color, _s: float) -> void: dice.append(que))
	for i in 4:
		duelo.dueno.llama()
	_comprueba("y el sereno no dice que duermen %s" % [dice], dice.size() >= 4 and not dice.any(func(que: String) -> bool: return "duermen" in que))
