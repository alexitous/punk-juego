extends "res://pruebas/prueba_viaje.gd"
## No comprueba nada: la foto de la pantalla de carga (web/haz_portada.sh). Quien juega, de pie en una isla, sin nada de la interfaz.
## TOMAS: una por linea, «nombre isla x,z mira ojo_x,y,z mira_x,y,z campo [toma]»: donde esta y hacia donde (radianes), desde donde se le mira y que gesto hace.

func _corre() -> void:
	j = juego.jugador
	v = juego.viaje
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	for c: Node in juego.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	var ojo := Camera3D.new()
	ojo.near = 0.08
	ojo.far = j.camara.lente.far
	juego.add_child(ojo)
	for t: String in OS.get_environment("TOMAS").split("\n", false):
		var p := t.split(" ", false)
		v.donde = p[1]
		juego.pon_isla(p[1])
		await _espera(6)
		var d := p[2].split_floats(",")
		j.global_position = Vector3(d[0], 0.0, d[1])
		j.velocity = Vector3.ZERO
		j.rumbo = float(p[3])
		j.reset_physics_interpolation()
		var o := p[4].split_floats(",")
		var m := p[5].split_floats(",")
		ojo.position = Vector3(o[0], o[1], o[2])
		ojo.look_at(Vector3(m[0], m[1], m[2]))
		ojo.fov = float(p[6])
		ojo.current = true
		await _espera(40)
		_aparta()
		if p.size() > 7:
			j.gesto(p[7])
			await _espera(int(p[8]) if p.size() > 8 else 24)
		_aparta()
		await _foto(p[0])


## La gente que pasee por alli no sale: aparece cortada por el borde o detras de el
func _aparta() -> void:
	for n: Node in juego.find_children("*", "Node3D", true, false):
		if (n is Luchador or n is Vecino) and n != j:
			(n as Node3D).visible = (n as Node3D).global_position.distance_to(j.global_position) > 26.0
