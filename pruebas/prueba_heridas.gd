extends "res://pruebas/base_prueba.gd"
## Heridas del pueblo. Sin pantalla (pruebas/seco.sh heridas): crecen, respetan los topes, se curan y devuelven los materiales.
## Con pantalla (pruebas/corre.sh heridas <carpeta> 1600x720): ademas, capturas de cada caso y lo que cuesta dibujarlo.
## SOLO=lisa,torre elige capturas; NADA=1 se salta las comprobaciones

var casa: Escenario
var ojo := Camera3D.new()
var _solo := PackedStringArray()

## nombre: [desde donde se dispara, hacia donde, radio, ojo, a donde mira, campo]
const PAREDES := {
	"calle": [Vector3(-2.0, 1.6, -20.0), Vector3(-9.0, 1.9, -20.0), 1.0, Vector3(-1.2, 1.7, -17.0), Vector3(-5.5, 1.9, -20.0), 52.0],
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
		if not _solo.is_empty() and not n in _solo:
			continue
		var q: Array = PAREDES[n]
		casa.heridas.limpia()
		ojo.fov = q[5]
		ojo.look_at_from_position(q[3], q[4])
		var c := casa.corta(q[0], q[1], 0.1)
		print("GOLPE ", n, " ", c)
		var t := Time.get_ticks_usec()
		casa.heridas.pared(c["punto"], c["normal"], q[2], q[1] - q[0])
		print("COSTE pared %d us" % (Time.get_ticks_usec() - t))
		await _espera(80)
		await _foto(n)
		for h in casa.heridas.paredes:
			print("HERIDA ", h.punto, " ", h.normal, " tope ", h.tope, " hondo ", h.hondo, " trozos ", Array(h.trozos).map(func(i: int) -> String: return VillaVistas.TROZOS[i]))
	_comprueba("salen", true)
