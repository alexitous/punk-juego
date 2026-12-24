extends "res://pruebas/base_prueba.gd"
## Heridas del pueblo. Sin pantalla (pruebas/seco.sh heridas): crecen, respetan los topes, se curan y devuelven los materiales.
## Con pantalla (pruebas/corre.sh heridas <carpeta> 1600x720): ademas, capturas de cada caso y lo que cuesta dibujarlo.
## SOLO=lisa,torre elige capturas; NADA=1 se salta las comprobaciones

var casa: Escenario
var ojo := Camera3D.new()
var _solo := PackedStringArray()

## nombre: [desde donde se dispara, hacia donde, radio, ojo, a donde mira, campo]
const PAREDES := {
	"calle_1": [Vector3(-2.0, 1.6, -20.0), Vector3(-9.0, 1.9, -20.0), 1.0, Vector3(-1.2, 1.7, -17.0), Vector3(-5.5, 1.9, -20.0), 52.0],
	"lisa_03": [Vector3(-12.6, 1.6, -22.6), Vector3(-9.0, 1.6, -22.6), 0.3, Vector3(-13.0, 1.7, -20.6), Vector3(-10.6, 1.5, -22.8), 55.0],
	"lisa_1": [Vector3(-12.6, 1.6, -22.6), Vector3(-9.0, 1.6, -22.6), 1.0, Vector3(-13.0, 1.7, -20.0), Vector3(-10.6, 1.5, -22.8), 60.0],
	"lado_1": [Vector3(-12.6, 1.6, -22.6), Vector3(-9.0, 1.6, -22.6), 1.0, Vector3(-11.2, 1.7, -20.4), Vector3(-10.6, 1.5, -22.8), 60.0],
	"ventanas_2": [Vector3(9.0, 4.6, -8.0), Vector3(9.0, 4.6, -20.0), 2.0, Vector3(6.0, 1.9, -6.0), Vector3(9.2, 4.0, -16.0), 52.0],
	"fachada_4": [Vector3(9.2, 5.0, -8.0), Vector3(9.2, 5.0, -20.0), 4.0, Vector3(5.0, 1.9, -3.0), Vector3(9.2, 4.6, -16.0), 56.0],
	"esquina_1": [Vector3(-6.1, 1.6, -12.0), Vector3(-6.1, 1.6, -20.0), 1.0, Vector3(-3.0, 1.8, -12.6), Vector3(-5.8, 1.7, -16.4), 56.0],
	"torre_1": [Vector3(13.0, 2.4, -9.0), Vector3(15.6, 2.4, -17.0), 1.2, Vector3(11.4, 1.9, -9.4), Vector3(14.8, 2.5, -14.4), 52.0],
}
## nombre: [sitio, radio, ojo, a donde mira, campo]
const SUELOS := {
	"adoquin_05": [Vector3(0.0, 0.0, 0.0), 0.5, Vector3(0.6, 1.9, 4.2), Vector3(0.0, 0.0, 0.0), 50.0],
	"adoquin_1": [Vector3(0.0, 0.0, 0.0), 1.0, Vector3(0.6, 1.9, 4.6), Vector3(0.0, 0.2, 0.0), 52.0],
	"adoquin_3": [Vector3(0.0, 0.0, -2.0), 3.0, Vector3(1.0, 2.6, 6.5), Vector3(0.0, 0.4, -2.0), 56.0],
	"adoquin_6": [Vector3(0.0, 0.0, -4.0), 6.0, Vector3(1.5, 3.4, 9.0), Vector3(0.0, 0.6, -4.0), 60.0],
	"hierba_1": [Vector3(-3.6, 0.0, 41.0), 1.0, Vector3(-1.4, 1.9, 45.0), Vector3(-3.6, 0.2, 41.0), 54.0],
	"hierba_3": [Vector3(-3.6, 0.0, 41.0), 3.0, Vector3(-0.4, 2.6, 48.6), Vector3(-3.6, 0.2, 41.0), 56.0],
}


func _corre() -> void:
	juego.pon_villa()
	casa = juego.escenario
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	for n in juego.get_children():
		if n is CanvasLayer:
			n.visible = false
	ojo.near = 0.08
	ojo.far = juego.jugador.camara.lente.far
	juego.add_child(ojo)
	ojo.current = true
	juego.jugador.visible = false
	_solo = OS.get_environment("SOLO").split(",", false)
	for n: String in PAREDES:
		if not _toca_esta(n):
			continue
		var q: Array = PAREDES[n]
		casa.heridas.limpia()
		ojo.fov = q[5]
		ojo.look_at_from_position(q[3], q[4])
		var c := casa.corta(q[0], q[1], 0.1)
		var t := Time.get_ticks_usec()
		casa.heridas.pared(c["punto"], c["normal"], q[2], q[1] - q[0])
		print("COSTE %s: pared() %d us" % [n, Time.get_ticks_usec() - t])
		await _espera(90)
		await _foto(n)
		for h in casa.heridas.paredes:
			print("HERIDA ", h.punto, " ", h.normal, " curva ", h.curva, " tope ", h.tope, " hondo ", h.hondo, " trozos ", Array(h.trozos).map(func(i: int) -> String: return VillaVistas.TROZOS[i]))
	for n: String in SUELOS:
		if not _toca_esta(n):
			continue
		var q: Array = SUELOS[n]
		casa.heridas.limpia()
		ojo.fov = q[4]
		ojo.look_at_from_position(q[2], q[3])
		casa.heridas.suelo(q[0], q[1])
		await _espera(90)
		await _foto(n)
	_comprueba("salen", true)


func _toca_esta(n: String) -> bool:
	if _solo.is_empty():
		return true
	for s in _solo:
		if n.begins_with(s):
			return true
	return false
