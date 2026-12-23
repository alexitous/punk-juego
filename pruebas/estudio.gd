extends Node
## Fotos de cerca del personaje dentro del motor. -- --estudio <carpeta>
var juego: Node


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var d: String = a[a.find("--estudio") + 1]
	DirAccess.make_dir_recursive_absolute(d)
	juego.entrada.get_parent().visible = false
	var cam: Camera3D = Camera3D.new()
	juego.add_child(cam)
	RenderingServer.render_loop_enabled = false
	var j: Jugador = juego.jugador
	j.set_physics_process(false)
	j.rotation.y = 0.0
	j.rumbo = 0.0
	juego.camara.set_process(false)
	# nombre, rapidez, azimut, altura del centro, alto encuadrado, segundos
	for v in [["frente", 0.0, 0, 0.95, 2.05, 1.0], ["tres", 0.0, 40, 0.95, 2.05, 1.0], ["lado", 0.0, 90, 0.95, 2.05, 1.0], ["espalda", 0.0, 180, 0.95, 2.05, 1.0], ["der", 0.0, -70, 0.95, 2.05, 1.0],
			["cara", 0.0, 12, 1.62, 0.55, 1.0], ["cadera", 0.0, 35, 0.98, 0.75, 1.0], ["nuca", 0.0, 150, 1.45, 0.75, 1.0], ["anda", 1.6, 50, 0.95, 2.05, 1.3], ["trota", 4.6, 60, 0.95, 2.05, 1.2], ["corre", 6.6, 140, 0.95, 2.05, 1.1], ["corre2", 6.6, -50, 0.95, 2.05, 1.4]]:
		j.rapidez = v[1]
		for k in int(v[5] * 60.0):
			j._anima(1.0 / 60.0)
			await get_tree().process_frame
		var az := deg_to_rad(v[2])
		cam.fov = 24.0
		var r: float = v[4] * 0.5 / tan(deg_to_rad(12.0))
		var c := Vector3(0, v[3], 0)
		cam.global_position = c + Vector3(sin(az) * r, r * 0.04, cos(az) * r)
		cam.look_at(c)
		cam.current = true
		RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [d, v[0]])
		RenderingServer.render_loop_enabled = false
	get_tree().quit()
