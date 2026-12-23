extends "res://pruebas/orbita_comun.gd"
## Ingravidez: se apunta y se suelta; los rivales de dentro suben metro y medio sin poder hacer nada, los disparos se paran y a los 2 s caen: 20.


func _zona() -> IngravidezOrbita:
	for n in juego.get_children():
		if n is IngravidezOrbita:
			return n
	return null


func _suelto(e: Luchador) -> bool:
	return not e.preso and absf(e.global_rotation.x) < 0.01 and absf(e.global_rotation.z) < 0.01 and e.global_position.y < 0.05


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _prepara()
	var t: Tecnica = j.repertorio.actuales()[3]
	var b: Botonera = juego.botonera
	_comprueba("la ingravidez esta abierta", t.lista and t.id == "ingravidez")
	await _pulsa(3, 1)
	await _espera(3)
	_comprueba("un toque rapido y sin nadie no rompe nada", j.repertorio.en_marcha() == null and _zona() != null and _hay(Apunte) == 0)
	await _espera(220)
	_comprueba("y se va sola", _zona() == null and _libre() and _hay(TrozosOrbita) == 0)
	t.recarga = 0.0
	# apuntar a uno que anda, con otro cerca y otro fuera
	var e := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(1.2, 0, -9))
	var dos := _saco(Vector3(-1.6, 0, -9.5))
	var fuera := _saco(Vector3(-7.5, 0, -9))
	_camara(0.0, 0.26)
	_toca(1, b.centro(3), true)
	await _espera(30)
	await _foto("1_apunta")
	_toca(2, b.centro(0), true)
	await _espera(2)
	_toca(2, b.centro(0), false)
	_comprueba("apuntando no se lanza otra", j.repertorio.en_marcha() == t)
	_toca(1, b.centro(3), false)
	await _espera(8)
	await _foto("2_se_abre")
	await _espera(10)
	var z := _zona()
	_comprueba("la zona cae sobre el", z != null and PiezasOrbita.llano(z.global_position - e.global_position).length() < 1.0)
	_comprueba("los de dentro quedan sin poder hacer nada y el de fuera no", e.preso and dos.preso and not fuera.preso)
	# un disparo que la cruza se queda quieto
	var p := Proyectil.new()
	p.de = fuera
	p.position = z.global_position + Vector3(-2.0, 1.5, 0.6)
	p.velocidad = Vector3(9.0, 1.0, 2.0)
	juego.add_child(p)
	await _espera(40)
	var donde := p.global_position
	await _foto("3_flotan")
	await _espera(20)
	_comprueba("suben metro y medio (%.2f y %.2f m)" % [e.global_position.y, dos.global_position.y], e.global_position.y > 1.0 and dos.global_position.y > 1.0 and e.global_position.y < 2.1)
	_comprueba("los disparos se quedan quietos en el aire", is_instance_valid(p) and p.global_position.distance_to(donde) < 0.01 and p.tempo == 0.0)
	_comprueba("sin dano mientras flotan", e.vida == 80.0 and dos.vida == 80.0)
	await _foto("4_flotan")
	var pasos := 0
	while is_instance_valid(z) and not z.hecho and pasos < 200:
		await _espera(1)
		pasos += 1
	await _espera(2)
	await _foto("5_caen")
	_comprueba("a los dos segundos caen: 20 a cada uno (%.0f y %.0f), nada al de fuera" % [80.0 - e.vida, 80.0 - dos.vida], is_equal_approx(80.0 - e.vida, 20.0) and is_equal_approx(80.0 - dos.vida, 20.0) and fuera.vida == 80.0)
	await _espera(10)
	await _foto("6_final")
	await _espera(60)
	_comprueba("quedan de pie en el suelo y el disparo ha caido", _suelto(e) and _suelto(dos) and not is_instance_valid(p))
	_comprueba("recarga 10 s y no queda ningun nodo", t.recarga > 5.0 and _hay(IngravidezOrbita) == 0 and _hay(TrozosOrbita) == 0 and _libre())
	# un domo ajeno lo protege
	t.recarga = 0.0
	e.despierto = false
	dos.global_position = Vector3(60, 0, 0)
	e.vida = 80.0
	e.global_position = j.global_position + Vector3(0, 0, -7)
	var d := _muro(0.0, e)
	await _espera(10)
	var y := IngravidezOrbita.new()
	y.quien = j
	y.position = e.global_position + Vector3(0, 0, 3.0)
	juego.add_child(y)
	await _espera(170)
	_comprueba("dentro de un domo ajeno no le llega", e.vida == 80.0 and _suelto(e))
	d.deshace()
	await _espera(40)
	# muere mientras flota y otro desaparece
	dos.vida = 80.0
	dos.global_position = j.global_position + Vector3(1.0, 0, -7)
	await _espera(5)
	await _pulsa(3)
	await _espera(60)
	_comprueba("flotan los dos", e.preso and dos.preso)
	juego.enemigos.erase(dos)
	dos.queue_free()
	e.recibe(200.0, Vector3.BACK)
	await _espera(120)
	_comprueba("si cae a medias o desaparece, se suelta igual", not e.preso and not e.en_pie() and e.global_position.y < 0.05 and _zona() == null)
	await _espera(200)
	# la zona desaparece antes de tiempo
	t.recarga = 0.0
	e.vida = 80.0
	e.global_position = j.global_position + Vector3(0, 0, -7)
	await _espera(60)
	await _pulsa(3)
	await _espera(60)
	_comprueba("flota otra vez", e.preso)
	_zona().queue_free()
	await _espera(30)
	_comprueba("si borran la zona, baja y queda libre", _suelto(e) and e.vida == 80.0)
	# cambiar de fruta con uno en el aire
	t.recarga = 0.0
	await _pulsa(3)
	await _espera(40)
	await _come("geoda")
	await _espera(150)
	_comprueba("con otra fruta la zona acaba igual y no deja nada", _suelto(e) and _zona() == null and _libre() and is_equal_approx(80.0 - e.vida, 20.0))
