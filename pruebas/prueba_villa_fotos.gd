extends "res://pruebas/base_prueba.gd"
## Camaras fijas por la villa, sin controles en pantalla, y lo que cuesta dibujarla desde ellas.
## SOLO=calle,plaza elige; REF=1 deja solo las dos que repiten el encuadre de las referencias

const VISTAS := {
	# nombre: [ojo, a donde mira, campo]
	"calle": [Vector3(0.9, 1.45, -13.2), Vector3(0.1, 2.75, -40.0), 40.0],
	"arboleda": [Vector3(1.2, 1.25, 22.6), Vector3(0.0, 3.1, 48.0), 42.0],
	"plaza_n": [Vector3(0.0, 1.9, 9.0), Vector3(0.0, 1.9, -10.0), 52.0],
	"plaza_e": [Vector3(-9.0, 1.9, 2.0), Vector3(10.0, 2.0, -2.0), 52.0],
	"plaza_o": [Vector3(9.0, 1.9, 2.0), Vector3(-10.0, 2.6, -1.0), 52.0],
	"plaza_s": [Vector3(0.0, 1.9, -9.0), Vector3(0.0, 1.9, 10.0), 52.0],
	"fondo": [Vector3(1.0, 1.7, -36.0), Vector3(-0.6, 2.4, -52.0), 52.0],
	"callejon": [Vector3(-12.6, 1.8, -18.0), Vector3(-12.4, 1.8, -40.0), 52.0],
	"acera": [Vector3(1.5, 1.7, -16.5), Vector3(-5.4, 1.7, -21.0), 60.0],
	"aerea": [Vector3(26.0, 38.0, 30.0), Vector3(-2.0, 0.0, -14.0), 55.0],
	"callejon_e": [Vector3(23.0, 1.8, 1.0), Vector3(23.0, 1.8, 20.0), 52.0],
	"arb_vuelta": [Vector3(0.0, 1.9, 46.0), Vector3(0.0, 2.6, 24.0), 52.0],
	"arb_lado": [Vector3(-9.0, 1.9, 30.0), Vector3(10.0, 2.6, 36.0), 52.0],
	"arb_arriba": [Vector3(0.0, 3.4, 27.0), Vector3(-2.0, 9.0, 50.0), 62.0],
}


func _corre() -> void:
	juego.pon_villa()
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	for n in juego.get_children():
		if n is CanvasLayer:
			n.visible = false
	var ojo := Camera3D.new()
	ojo.near = 0.08
	ojo.far = 260.0
	juego.add_child(ojo)
	ojo.current = true
	juego.jugador.global_position = Vector3(1.6, 0.0, -19.5)
	juego.jugador.reset_physics_interpolation()
	var solo := OS.get_environment("SOLO").split(",", false)
	for n: String in VISTAS:
		if OS.get_environment("REF") == "1" and not n in ["calle", "arboleda"] or not solo.is_empty() and not n in solo:
			continue
		var v: Array = VISTAS[n]
		juego.jugador.visible = n in ["acera", "plaza_n"]
		ojo.fov = v[2]
		ojo.look_at_from_position(v[0], v[1])
		await _espera(3)
		await _foto(n)
		print("VISTA %s: %d triangulos, %d dibujos" % [n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	_comprueba("las vistas salen", true)
