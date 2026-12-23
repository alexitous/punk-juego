extends SceneTree
## Torneo de frutas: duelos de bot contra bot de cada pareja, sin pantalla, para saber lo fuerte que es cada una (Frutas.PODER).
## Los ataques no chocan entre si durante el torneo: si no, el ranking se alimentaria a si mismo.
## godot --headless --path . --fixed-fps 60 -s pruebas/torneo.gd -- --escenario torneo <carpeta> [duelos por pareja] [parte] [de cuantas]
## Escribe <carpeta>/duelos_<parte>.jsonl. Se puede repartir entre varios procesos; con "resumen" en vez de los duelos, suma lo escrito.

const TOPE := 75.0            ## segundos de juego: despues gana el que conserve mas vida
const PARECIDO := 0.05        ## parte de la vida: con menos diferencia es un empate
const LEJOS := 7.0            ## metros entre los dos al empezar

var juego: Node
var _base: Array[Node] = []
var _dos: Array[Bot] = []


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var i := a.find("torneo")
	var carpeta: String = a[i + 1] if a.size() > i + 1 else "/tmp/torneo"
	DirAccess.make_dir_recursive_absolute(carpeta)
	if "resumen" in a:
		_resume(carpeta)
		quit()
		return
	var cuantos := int(a[i + 2]) if a.size() > i + 2 else 10
	var parte := int(a[i + 3]) if a.size() > i + 3 else 0
	var partes := int(a[i + 4]) if a.size() > i + 4 else 1
	_corre.call_deferred(carpeta, cuantos, parte, partes)


func _corre(carpeta: String, cuantos: int, parte: int, partes: int) -> void:
	juego = load("res://escenas/principal.tscn").instantiate()
	root.add_child(juego)
	current_scene = juego
	RenderingServer.render_loop_enabled = false
	for k in 10:
		await process_frame
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	Choque.activo = false
	var chocan := [0]
	juego.choque.chocan.connect(func(_p: Variant, _q: Variant, _g: Variant, _d: Variant) -> void: chocan[0] += 1)
	juego.jugador.global_position = Vector3(0, 0, 400)
	juego.jugador.oculto = true
	for k in 2:
		var b: Bot = juego._bot(Frutas.TODAS[k], Vector3(0, 0, -4 - 7 * k))
		b.humano = null
		b.pelea = false
		_dos.append(b)
	for k in 10:
		await process_frame
	_base.assign(juego.get_children())
	var f := FileAccess.open("%s/duelos_%d.jsonl" % [carpeta, parte], FileAccess.WRITE)
	var n := 0
	for k in cuantos:   # por rondas: si se corta a medias, todas las parejas llevan los mismos
		for x in Frutas.TODAS.size():
			for y in range(x + 1, Frutas.TODAS.size()):
				n += 1
				if n % partes != parte:
					continue
				seed(hash([x, y, k]))
				var d := await _duelo(Frutas.TODAS[x], Frutas.TODAS[y], k % 2 == 1)
				f.store_line(JSON.stringify(d))
				f.flush()
	f.close()
	if chocan[0] > 0:
		printerr("SCRIPT ERROR: %d choques durante el torneo: el ranking se estaria alimentando a si mismo" % chocan[0])
	quit()


## `vuelta`: cambian de lado y de turno
func _duelo(x: String, y: String, vuelta: bool) -> Dictionary:
	var a := _dos[1 if vuelta else 0]
	var b := _dos[0 if vuelta else 1]
	_prepara(a, x, Vector3(0, 0, LEJOS * 0.5))
	_prepara(b, y, Vector3(0, 0, -LEJOS * 0.5))
	await process_frame
	a.pelea = true
	b.pelea = true
	var t := 0
	while a.en_pie() and b.en_pie() and t < TOPE * 60.0:
		await process_frame
		t += 1
	var va := a.vida / a.vida_maxima
	var vb := b.vida / b.vida_maxima
	var gana := "" if absf(va - vb) < PARECIDO else (x if va > vb else y)
	var d := {"a": x, "b": y, "gana": gana, "s": snappedf(t / 60.0, 0.1), "va": snappedf(va, 0.01), "vb": snappedf(vb, 0.01), "ua": a.usadas.duplicate(), "ub": b.usadas.duplicate()}
	# lo que quede en el aire es de este duelo: fuera, y nadie vuelve con otra fruta
	for q in _dos:
		q.pelea = false
		q._suelta_boton()
		q._corta()
	for k in 3:
		await process_frame
	for n in juego.get_children():
		if not n in _base:
			n.queue_free()
	for k in 2:
		await process_frame
	return d


func _prepara(b: Bot, fruta: String, donde: Vector3) -> void:
	b._limpia()
	b.tempo = 1.0
	b.vida = b.vida_maxima
	b._caido_t = -1.0
	b.presa = null
	b._usa = null
	b._idea = null
	b._elige_en = 0.0
	b.usadas = {}
	b.global_position = donde
	b.rumbo = PI if donde.z > 0.0 else 0.0
	b.reset_physics_interpolation()
	b._estrena(fruta)


func _resume(carpeta: String) -> void:
	var gana := {}
	var juega := {}
	var cara := {}
	var dura := {}
	for id: String in Frutas.TODAS:
		gana[id] = 0.0
		juega[id] = 0
		dura[id] = 0.0
	for n in DirAccess.get_files_at(carpeta):
		if not n.begins_with("duelos_"):
			continue
		for l in FileAccess.get_file_as_string(carpeta + "/" + n).split("\n", false):
			var d: Dictionary = JSON.parse_string(l)
			for id: String in [d["a"], d["b"]]:
				juega[id] += 1
				dura[id] += d["s"]
				var p := 0.5 if d["gana"] == "" else float(d["gana"] == id)
				gana[id] += p
				var otra: String = d["b"] if id == d["a"] else d["a"]
				cara[[id, otra]] = cara.get([id, otra], 0.0) + p
				cara[[id, otra, "n"]] = cara.get([id, otra, "n"], 0) + 1
	var orden := Frutas.TODAS.duplicate()
	orden.sort_custom(func(p: String, q: String) -> bool: return gana[p] / maxf(1, juega[p]) > gana[q] / maxf(1, juega[q]))
	print("%-9s %6s %7s %7s   %s" % ["fruta", "gana", "duelos", "dura", "  ".join(orden.map(func(s: String) -> String: return "%7s" % s))])
	for id: String in orden:
		print("%-9s %5.0f%% %7d %6.0fs   %s" % [id, 100.0 * gana[id] / maxf(1, juega[id]), juega[id], dura[id] / maxf(1, juega[id]), "  ".join(orden.map(func(o: String) -> String: return "      ." if o == id else "%6.0f%%" % (100.0 * cara.get([id, o], 0.0) / maxf(1, cara.get([id, o, "n"], 0)))))])
